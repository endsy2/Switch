from datetime import timedelta
from decimal import Decimal

import pytest
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.drivers import service as drivers
from app.tasks import service
from app.tasks.models import DriverDay
from tests.conftest import PASSWORD
from tests.test_cars import admin_header  # noqa: F401
from tests.test_tasks import (
    NOBODY,
    add_task,
    as_driver,
    days_from_now,
    ev_driver,  # noqa: F401
    other_ev_driver,  # noqa: F401
)


@pytest.fixture
def headers(client, ev_driver):  # noqa: F811
    return as_driver(client, ev_driver)


def drive(db, driver, km, day=0):
    """Replaces what they drove on that day."""
    db.merge(DriverDay(driver_id=driver.id, day=days_from_now(day), trips=1, km=km))
    db.commit()


def claim(client, headers, task):
    return client.post(f"/driver/tasks/{task.id}/claim", headers=headers)


def rewards(client, headers):
    return client.get("/driver/rewards", headers=headers).json()


def is_claimed(client, headers):
    tasks = client.get("/driver/tasks", headers=headers).json()
    return [task["is_claimed"] for task in tasks]


def test_a_finished_task_gives_a_reward(client, db, ev_driver, headers):  # noqa: F811
    task = add_task(db)
    drive(db, ev_driver, 500)
    assert is_claimed(client, headers) == [False]

    response = claim(client, headers, task)

    assert response.status_code == 200
    reward = response.json()
    assert reward == {
        "id": reward["id"],
        "task_type": "distance",
        "goal": 500,
        "reward_type": "percent",
        "reward_amount": "20.00",
        "reward_max": "2.00",
        "use_by": str(days_from_now(30)),
        "has_expired": False,
        "used_on": None,
    }
    assert rewards(client, headers) == [reward]
    assert is_claimed(client, headers) == [True]


def test_almost_finished_is_not_enough(client, db, ev_driver, headers):  # noqa: F811
    task = add_task(db)
    drive(db, ev_driver, 499)

    assert claim(client, headers, task).status_code == 409
    assert rewards(client, headers) == []


def test_claiming_twice_gives_one_reward(client, db, ev_driver, headers):  # noqa: F811
    task = add_task(
        db, reward_type="dollars", reward_amount=Decimal(1), reward_max=None
    )
    drive(db, ev_driver, 600)

    first, second = (claim(client, headers, task) for _ in range(2))

    assert second.status_code == 200
    assert first.json() == second.json()
    assert rewards(client, headers) == [first.json()]


def test_a_claimed_reward_stays(client, db, ev_driver, headers):  # noqa: F811
    task = add_task(db)
    drive(db, ev_driver, 500)
    reward = claim(client, headers, task).json()

    # The admin corrects the km, and then hides the task.
    drive(db, ev_driver, 50)
    assert is_claimed(client, headers) == [True]
    assert claim(client, headers, task).json() == reward
    service.set_visible(db, task.id, False)

    assert rewards(client, headers) == [reward]


@pytest.mark.parametrize(("ended", "status"), [(7, 200), (8, 404)])
def test_there_are_7_days_to_claim(client, db, ev_driver, headers, ended, status):  # noqa: F811
    task = add_task(db, ends_on=days_from_now(-ended))
    drive(db, ev_driver, 500, day=-ended)

    assert claim(client, headers, task).status_code == status


def test_which_tasks_cannot_be_claimed(client, db, ev_driver, headers):  # noqa: F811
    drive(db, ev_driver, 500)
    hidden = add_task(db, is_visible=False)
    tomorrow = add_task(db, starts_on=days_from_now(1))

    assert claim(client, headers, hidden).status_code == 404
    assert claim(client, headers, tomorrow).status_code == 404
    unknown = client.post(f"/driver/tasks/{NOBODY}/claim", headers=headers)
    assert unknown.status_code == 404


def test_a_reward_works_for_30_days(client, db, ev_driver, headers, monkeypatch):  # noqa: F811
    drive(db, ev_driver, 500)
    old = claim(client, headers, add_task(db)).json()
    real_today = service.today()

    monkeypatch.setattr(service, "today", lambda: real_today + timedelta(days=30))
    assert rewards(client, headers) == [old]

    monkeypatch.setattr(service, "today", lambda: real_today + timedelta(days=31))
    new_task = add_task(db, starts_on=real_today, ends_on=real_today + timedelta(40))
    new = claim(client, headers, new_task).json()
    # Expired ones stay, but at the end.
    assert rewards(client, headers) == [new, old | {"has_expired": True}]


def test_rewards_belong_to_one_driver(
    client,
    db,
    ev_driver,  # noqa: F811
    other_ev_driver,  # noqa: F811
    headers,
):
    task = add_task(db)
    drive(db, ev_driver, 500)
    claim(client, headers, task)
    other = as_driver(client, other_ev_driver)

    # Dara's km don't help Sok.
    assert claim(client, other, task).status_code == 409
    assert rewards(client, other) == []
    assert is_claimed(client, other) == [False]


def test_who_can_claim(client, db, admin_header):  # noqa: F811
    task = add_task(db)
    petrol = drivers.create_driver(db, "+85510000000", "Petrol", PASSWORD)
    drive(db, petrol, 500)

    assert claim(client, as_driver(client, petrol), task).status_code == 403
    for nobody in ({}, admin_header):
        assert claim(client, nobody, task).status_code == 401
        assert client.get("/driver/rewards", headers=nobody).status_code == 401


def test_the_database_allows_one_reward_for_each_task(client, db, ev_driver, headers):  # noqa: F811
    drive(db, ev_driver, 500)
    claim(client, headers, add_task(db))

    copy = "driver_id, task_id, reward_type, reward_amount, reward_max, use_by"
    with pytest.raises(IntegrityError, match="uq_rewards_driver_id_task_id"):
        db.execute(text(f"INSERT INTO rewards ({copy}) SELECT {copy} FROM rewards"))
