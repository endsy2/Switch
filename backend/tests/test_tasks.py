from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.banks.models import Bank
from app.drivers import service as drivers
from app.tasks import service
from app.tasks.models import Task
from tests.conftest import PASSWORD
from tests.test_cars import admin_header  # noqa: F401
from tests.test_drivers import log_in
from tests.test_loan_products import login_as  # noqa: F401

NOBODY = "00000000-0000-0000-0000-000000000000"


def days_from_now(days):
    return service.today() + timedelta(days=days)


def details(**changes):
    return {
        "type": "distance",
        "goal": 500,
        "reward_type": "percent",
        "reward_amount": "20.00",
        "reward_max": "2.00",
        "starts_on": str(days_from_now(0)),
        "ends_on": str(days_from_now(30)),
    } | changes


@pytest.fixture
def ev_driver(db):
    return drivers.create_driver(db, "+85512345678", "Dara", PASSWORD, has_ev=True)


@pytest.fixture
def other_ev_driver(db):
    return drivers.create_driver(db, "+85511111111", "Sok", PASSWORD, has_ev=True)


def as_driver(client, driver):
    token = log_in(client, phone=driver.phone).json()["token"]
    return {"Authorization": f"Bearer {token}"}


def add_task(db, **changes):
    """Straight into the database, so it can already have started or ended."""
    task = Task(
        **{
            "type": "distance",
            "goal": 500,
            "reward_type": "percent",
            "reward_amount": Decimal(20),
            "reward_max": Decimal(2),
            "starts_on": days_from_now(-10),
            "ends_on": days_from_now(10),
        }
        | changes
    )
    db.add(task)
    db.commit()
    return task


def save_day(client, headers, driver, day, trips=12, km=140):
    return client.put(
        f"/driver-days/{driver.id}/{day}",
        json={"trips": trips, "km": km},
        headers=headers,
    )


def progress(client, driver):
    tasks = client.get("/driver/tasks", headers=as_driver(client, driver)).json()
    return [task["progress"] for task in tasks]


def test_the_admin_adds_a_task_and_the_driver_sees_it(client, admin_header, ev_driver):  # noqa: F811
    response = client.post("/tasks", json=details(), headers=admin_header)

    assert response.status_code == 201
    task = response.json()
    assert task == details() | {"id": task["id"], "is_visible": True}
    assert client.get("/tasks", headers=admin_header).json() == [task]
    seen = client.get("/driver/tasks", headers=as_driver(client, ev_driver))
    assert seen.status_code == 200
    assert seen.json() == [
        {
            "id": task["id"],
            "type": "distance",
            "goal": 500,
            "progress": 0,
            "reward_type": "percent",
            "reward_amount": "20.00",
            "reward_max": "2.00",
            "ends_on": details()["ends_on"],
            "has_ended": False,
            "is_claimed": False,
        }
    ]


def test_dollars_off_has_no_maximum(client, admin_header):  # noqa: F811
    dollars = details(type="trips", reward_type="dollars", reward_amount="1.50")
    assert client.post("/tasks", json=dollars, headers=admin_header).status_code == 422
    dollars["reward_max"] = None
    assert client.post("/tasks", json=dollars, headers=admin_header).status_code == 201


@pytest.mark.parametrize(
    "wrong",
    [
        {"type": "charging"},
        {"goal": 0},
        {"goal": 1.5},
        {"reward_type": "free"},
        {"reward_amount": "0"},
        {"reward_amount": "101"},
        {"reward_amount": "12.5"},
        {"reward_max": None},
        {"reward_max": "0"},
        {"ends_on": "2020-01-01"},
    ],
)
def test_wrong_details_are_refused(client, admin_header, wrong):  # noqa: F811
    added = client.post(
        "/tasks", json=details(starts_on=str(days_from_now(1))), headers=admin_header
    ).json()

    for method, path in [("POST", "/tasks"), ("PUT", f"/tasks/{added['id']}")]:
        response = client.request(
            method, path, json=details(**wrong), headers=admin_header
        )
        assert response.status_code == 422, method
    assert client.get("/tasks", headers=admin_header).json() == [added]


def test_a_task_can_change_only_before_it_starts(client, db, admin_header):  # noqa: F811
    tomorrow, yesterday = str(days_from_now(1)), str(days_from_now(-1))
    past = client.post(
        "/tasks", json=details(starts_on=yesterday), headers=admin_header
    )
    assert past.status_code == 400

    task = client.post(
        "/tasks", json=details(starts_on=tomorrow), headers=admin_header
    ).json()
    path = f"/tasks/{task['id']}"

    def change(**changes):
        return client.put(path, json=details(**changes), headers=admin_header)

    assert change(starts_on=yesterday).status_code == 400
    # The maximum too.
    changed = change(starts_on=tomorrow, goal=800, reward_max="3.00")
    assert changed.status_code == 200
    assert (changed.json()["goal"], changed.json()["reward_max"]) == (800, "3.00")

    # Now it starts today.
    assert change().status_code == 200
    assert change(goal=900).status_code == 409
    assert change(starts_on=tomorrow).status_code == 409
    # But it can still be hidden.
    hidden = client.put(
        f"{path}/visibility", json={"is_visible": False}, headers=admin_header
    )
    assert hidden.json()["is_visible"] is False


def test_progress_adds_up_the_days(
    client,
    db,
    admin_header,  # noqa: F811
    ev_driver,
    other_ev_driver,
):
    add_task(db, ends_on=days_from_now(1))
    add_task(db, type="trips", goal=100, ends_on=days_from_now(2))

    save_day(client, admin_header, ev_driver, days_from_now(-1), trips=12, km=140)
    save_day(client, admin_header, ev_driver, days_from_now(0), trips=15, km=180)
    save_day(client, admin_header, other_ev_driver, days_from_now(0), trips=4, km=90)

    # Everyone gets only their own numbers.
    assert progress(client, ev_driver) == [320, 27]
    assert progress(client, other_ev_driver) == [90, 4]
    # Asking for someone else's changes nothing.
    response = client.get(
        f"/driver/tasks?id={other_ev_driver.id}&driver_id={other_ev_driver.id}",
        headers=as_driver(client, ev_driver),
    )
    assert [task["progress"] for task in response.json()] == [320, 27]


def test_only_days_during_the_task_count(client, db, admin_header, ev_driver):  # noqa: F811
    add_task(db, starts_on=days_from_now(-5), ends_on=days_from_now(-2))

    for day, km in [(-6, 1), (-5, 10), (-2, 100), (-1, 1000)]:
        save_day(client, admin_header, ev_driver, days_from_now(day), km=km)

    assert progress(client, ev_driver) == [110]


def test_which_tasks_a_driver_sees(client, db, ev_driver):
    add_task(db, goal=1, ends_on=days_from_now(-7))
    add_task(db, goal=2)
    add_task(db, goal=3, starts_on=days_from_now(0), ends_on=days_from_now(0))
    # Hidden, not started, and ended too long ago.
    add_task(db, is_visible=False)
    add_task(db, starts_on=days_from_now(1))
    add_task(db, ends_on=days_from_now(-8))

    tasks = client.get("/driver/tasks", headers=as_driver(client, ev_driver)).json()

    # The ones that end soon come first, and the ended ones last.
    seen = [(task["goal"], task["has_ended"]) for task in tasks]
    assert seen == [(3, False), (2, False), (1, True)]


def test_a_mistake_can_be_corrected(client, db, admin_header, ev_driver):  # noqa: F811
    add_task(db)
    today = days_from_now(0)
    first = save_day(client, admin_header, ev_driver, today, km=800)
    assert first.status_code == 200
    assert progress(client, ev_driver) == [800]

    again = save_day(client, admin_header, ev_driver, today, trips=5, km=80)

    assert again.json() == {
        "driver": {
            "id": str(ev_driver.id),
            "full_name": "Dara",
            "phone": "+85512345678",
        },
        "day": str(today),
        "trips": 5,
        "km": 80,
        "saved_by": {"full_name": "Test Admin"},
    }
    # Replaced, not added.
    assert client.get("/driver-days", headers=admin_header).json() == [again.json()]
    assert progress(client, ev_driver) == [80]


def test_which_days_are_refused(client, db, admin_header, ev_driver):  # noqa: F811
    petrol = drivers.create_driver(db, "+85510000000", "Petrol", PASSWORD)
    today, tomorrow = days_from_now(0), days_from_now(1)

    def save(driver, day, **numbers):
        return save_day(client, admin_header, driver, day, **numbers).status_code

    assert save(ev_driver, tomorrow) == 400
    assert save(petrol, today) == 404
    for wrong in ({"km": -1}, {"trips": -1}, {"km": 2001}, {"trips": 201}):
        assert save(ev_driver, today, **wrong) == 422
    assert client.get("/driver-days", headers=admin_header).json() == []
    # Drivers without an EV aren't in the list to choose from either.
    listed = client.get("/driver-days/drivers", headers=admin_header).json()
    assert [driver["full_name"] for driver in listed] == ["Dara"]


def test_today_is_the_day_in_cambodia(monkeypatch):
    class Clock(datetime):
        @classmethod
        def now(cls, tz=None):
            # 18:00 in London is already 1:00 the next day in Phnom Penh.
            return datetime(2027, 1, 31, 18, tzinfo=UTC).astimezone(tz)

    monkeypatch.setattr(service, "datetime", Clock)
    assert str(service.today()) == "2027-02-01"


def test_unknown_tasks_and_drivers(client, admin_header):  # noqa: F811
    day = {"trips": 1, "km": 1}
    for path, body in [
        (f"/tasks/{NOBODY}", details()),
        (f"/tasks/{NOBODY}/visibility", {"is_visible": False}),
        (f"/driver-days/{NOBODY}/{days_from_now(0)}", day),
    ]:
        response = client.put(path, json=body, headers=admin_header)
        assert response.status_code == 404, path


def test_tasks_are_locked_without_an_ev(client, db):
    add_task(db)
    petrol = drivers.create_driver(db, "+85510000000", "Petrol", PASSWORD)

    response = client.get("/driver/tasks", headers=as_driver(client, petrol))
    assert response.status_code == 403
    assert client.get("/driver/tasks").status_code == 401


def test_only_admins_manage_tasks(client, db, login_as, ev_driver):  # noqa: F811
    task = add_task(db)
    bank = Bank(name="ABC Bank")
    db.add(bank)
    db.commit()
    day = f"/driver-days/{ev_driver.id}/{days_from_now(0)}"

    # A driver can't type their own km.
    for headers, status in [
        (login_as(bank), 403),
        (as_driver(client, ev_driver), 401),
        ({}, 401),
    ]:
        for method, path, body in [
            ("GET", "/tasks", None),
            ("POST", "/tasks", details()),
            ("PUT", f"/tasks/{task.id}", details()),
            ("PUT", f"/tasks/{task.id}/visibility", {"is_visible": False}),
            ("GET", "/driver-days", None),
            ("GET", "/driver-days/drivers", None),
            ("PUT", day, {"trips": 100, "km": 1000}),
        ]:
            response = client.request(method, path, json=body, headers=headers)
            assert response.status_code == status, f"{method} {path}"
    assert progress(client, ev_driver) == [0]


def test_portal_users_have_no_driver_tasks(client, admin_header):  # noqa: F811
    assert client.get("/driver/tasks", headers=admin_header).status_code == 401


@pytest.mark.parametrize(
    "change,rule",
    [
        ("goal = 0", "goal_positive"),
        ("reward_amount = 0", "reward_positive"),
        ("reward_amount = 101", "percent_valid"),
        ("reward_max = NULL", "percent_has_max"),
        ("reward_type = 'dollars'", "percent_has_max"),
        ("reward_max = 0", "max_positive"),
        ("ends_on = starts_on - 1", "dates_valid"),
        ("type = 'charging'", "ck_tasks_type"),
    ],
)
def test_the_database_refuses_wrong_tasks(db, change, rule):
    add_task(db)
    with pytest.raises(IntegrityError, match=rule):
        db.execute(text(f"UPDATE tasks SET {change}"))


@pytest.mark.parametrize(
    "values,rule",
    [
        ("current_date, 5, -1", "not_negative"),
        ("current_date, 5, 5), (:id, current_date, 5, 5", "pk_driver_days"),
    ],
)
def test_the_database_refuses_wrong_days(db, ev_driver, values, rule):
    sql = f"INSERT INTO driver_days (driver_id, day, trips, km) VALUES (:id, {values})"
    with pytest.raises(IntegrityError, match=rule):
        db.execute(text(sql), {"id": ev_driver.id})
