from contextlib import nullcontext
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import select, text, update
from sqlalchemy.exc import IntegrityError

from app.auth.models import LoginAttempt
from app.auth.service import LOCKOUT, MAX_FAILED_LOGINS, WeakPassword, hash_token
from app.drivers import create_driver, service
from app.drivers.models import Driver, DriverSession
from app.drivers.schemas import normalize_phone
from tests.conftest import PASSWORD
from tests.test_auth import auth_header as portal_header

PHONE = "+85512345678"


@pytest.fixture
def driver(db):
    return service.create_driver(db, PHONE, "Dara Test", PASSWORD)


def log_in(client, phone="012 345 678", password=PASSWORD):
    return client.post("/driver/login", json={"phone": phone, "password": password})


def driver_header(client):
    return {"Authorization": f"Bearer {log_in(client).json()['token']}"}


def test_login_then_me(client, driver):
    response = client.get("/driver/me", headers=driver_header(client))

    assert response.status_code == 200
    assert response.json() == {
        "id": str(driver.id),
        "phone": PHONE,
        "full_name": "Dara Test",
        "has_ev": False,
        "fuel_per_day": None,
        "km_per_day": None,
        "invited_by": None,
    }


def test_a_driver_saves_and_changes_their_answers(client, driver):
    headers = driver_header(client)

    for fuel, km in [("12.00", 120), ("9.50", 80)]:
        answers = {"fuel_per_day": fuel, "km_per_day": km}
        response = client.patch("/driver/me", json=answers, headers=headers)
        assert response.status_code == 200
        me = client.get("/driver/me", headers=headers).json()
        assert me == response.json()
        assert (me["fuel_per_day"], me["km_per_day"]) == (fuel, km)


@pytest.mark.parametrize(
    "change",
    [
        {"fuel_per_day": "0"},
        {"fuel_per_day": "-5"},
        {"fuel_per_day": "200.01"},
        {"fuel_per_day": "1.234"},
        {"fuel_per_day": "NaN"},
        {"fuel_per_day": None},
        {"km_per_day": 0},
        {"km_per_day": 1001},
        {"km_per_day": 10.5},
        {"km_per_day": None},
        {"phone": "+85599999999"},
        {"is_active": False},
        # Drivers can't open Tasks themselves.
        {"has_ev": True},
    ],
)
def test_wrong_answers_are_refused(client, driver, change):
    answers = {"fuel_per_day": "12", "km_per_day": 120} | change
    headers = driver_header(client)

    response = client.patch("/driver/me", json=answers, headers=headers)
    assert response.status_code == 422
    assert client.get("/driver/me", headers=headers).json()["fuel_per_day"] is None


def test_answers_need_a_driver_login_and_change_only_that_driver(
    client, db, driver, admin
):
    other = service.create_driver(db, "+85511111111", "Other Test", PASSWORD)
    answers = {"fuel_per_day": "12", "km_per_day": 120}

    assert client.patch("/driver/me", json=answers).status_code == 401
    headers = portal_header(client)
    assert client.patch("/driver/me", json=answers, headers=headers).status_code == 401

    headers = driver_header(client)
    assert client.patch("/driver/me", json=answers, headers=headers).status_code == 200
    db.refresh(other)
    assert driver.km_per_day == 120
    assert other.km_per_day is None


@pytest.mark.parametrize(
    "typed", ["012345678", "012-345-678", "85512345678", "+855 12 345 678"]
)
def test_a_phone_number_can_be_typed_in_different_ways(client, driver, typed):
    assert log_in(client, phone=typed).status_code == 200


@pytest.mark.parametrize(
    "typed",
    ["", "12345678", "0123", "012345678901", "+66812345678", "០១២៣៤៥៦៧៨", "abc"],
)
def test_an_invalid_phone_number_is_refused(client, typed):
    assert log_in(client, phone=typed).status_code == 422


def test_a_ten_digit_phone_number_is_accepted():
    assert normalize_phone("097 123 4567") == "+855971234567"


def test_wrong_password_and_unknown_phone_look_the_same(client, driver):
    wrong_password = log_in(client, password="not the password")
    unknown_phone = log_in(client, phone="099 999 999")

    assert wrong_password.status_code == unknown_phone.status_code == 401
    assert wrong_password.json() == unknown_phone.json()


def test_blocking_a_driver_ends_their_login_and_stops_new_ones(client, db, driver):
    headers = driver_header(client)
    driver.is_active = False
    db.commit()

    assert client.get("/driver/me", headers=headers).status_code == 401
    assert log_in(client).status_code == 401


def test_a_login_lasts_30_days(client, db, driver):
    headers = driver_header(client)
    expires_at = db.scalar(select(DriverSession.expires_at))
    left = expires_at - datetime.now(UTC)
    assert timedelta(days=29, hours=23) < left <= timedelta(days=30)

    db.execute(update(DriverSession).values(expires_at=datetime.now(UTC)))
    db.commit()
    assert client.get("/driver/me", headers=headers).status_code == 401


def test_logout_ends_only_this_login(client, driver):
    first, second = driver_header(client), driver_header(client)

    assert client.post("/driver/logout", headers=first).status_code == 204
    assert client.get("/driver/me", headers=first).status_code == 401
    assert client.get("/driver/me", headers=second).status_code == 200


def test_token_is_not_stored_in_the_database(client, db, driver):
    token = log_in(client).json()["token"]

    assert db.scalar(select(DriverSession.token_hash)) == hash_token(token) != token


@pytest.mark.parametrize("phone", [PHONE, "+85599999999"])
def test_too_many_attempts_are_blocked_then_allowed_again(client, db, driver, phone):
    for _ in range(MAX_FAILED_LOGINS):
        assert log_in(client, phone=phone, password="wrong").status_code == 401
    assert log_in(client, phone=phone).status_code == 429

    long_ago = datetime.now(UTC) - LOCKOUT - timedelta(seconds=1)
    db.execute(update(LoginAttempt).values(attempted_at=long_ago))
    db.commit()
    expected = 200 if phone == PHONE else 401
    assert log_in(client, phone=phone).status_code == expected


def test_typing_the_number_differently_does_not_give_more_attempts(client, driver):
    for typed in [
        "012345678",
        "85512345678",
        "+85512345678",
        "012 345 678",
        "012-345678",
    ]:
        assert log_in(client, phone=typed, password="wrong").status_code == 401

    assert log_in(client).status_code == 429


def test_a_driver_login_never_opens_the_portal(client, driver):
    headers = driver_header(client)

    for path in ["/auth/me", "/banks", "/cars", "/loan-products"]:
        assert client.get(path, headers=headers).status_code == 401, path


def test_a_portal_login_never_opens_the_driver_app(client, admin):
    assert client.get("/driver/me", headers=portal_header(client)).status_code == 401


def test_create_driver_rejects_weak_password_and_used_phone(db, driver):
    with pytest.raises(WeakPassword):
        service.create_driver(db, "+85511111111", "New", "short")
    with pytest.raises(service.PhoneAlreadyUsed):
        service.create_driver(db, PHONE, "Again", PASSWORD)


@pytest.mark.parametrize(("answer", "has_ev"), [("y", True), (" N ", False)])
def test_the_command_asks_if_the_driver_has_an_ev(db, monkeypatch, answer, has_ev):
    answers = iter(["012 345 678", "Dara Test", answer])
    monkeypatch.setattr("builtins.input", lambda _: next(answers))
    monkeypatch.setattr(create_driver, "getpass", lambda _: PASSWORD)
    monkeypatch.setattr(create_driver, "SessionLocal", lambda: nullcontext(db))

    create_driver.main()

    assert db.scalars(select(Driver)).one().has_ev is has_ev


def test_the_command_needs_y_or_n(monkeypatch):
    answers = iter(["012 345 678", "Dara Test", "maybe"])
    monkeypatch.setattr("builtins.input", lambda _: next(answers))

    with pytest.raises(SystemExit, match="Type y or n"):
        create_driver.main()


def test_the_database_refuses_a_badly_written_phone_number(db, driver):
    with pytest.raises(IntegrityError):
        db.execute(text("UPDATE drivers SET phone = '012345678'"))
