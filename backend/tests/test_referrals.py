from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import UUID

import pytest
from alembic import command
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.database import engine
from app.drivers import service as drivers
from app.loan_products.models import InterestType
from app.loans.models import LoanApplication
from tests.conftest import PASSWORD
from tests.test_cars import admin_header  # noqa: F401
from tests.test_drivers import driver  # noqa: F401
from tests.test_loan_applications import (
    add_branch,
    add_documents,
    approve,
    send,
    start,
)
from tests.test_loan_offers import add_loan, as_driver, seagull  # noqa: F401
from tests.test_loan_products import login_as  # noqa: F401
from tests.test_tasks import as_driver as log_in_as

NOW = datetime.now(UTC)


@pytest.fixture
def sok(db):
    """Has an EV, so he can invite friends."""
    return drivers.create_driver(db, "+85511111111", "Sok", PASSWORD, has_ev=True)


@pytest.fixture
def as_sok(client, sok):
    return log_in_as(client, sok)


@pytest.fixture
def loan(add_loan):  # noqa: F811
    return add_loan("Zebra Bank", "9.5", InterestType.DECLINING)


@pytest.fixture
def add_application(db, admin, seagull, loan):  # noqa: F811
    """Straight into the database, with any status and day."""

    def add(owner, status, closed_at=None, product=loan):
        db.add(
            LoanApplication(
                driver_id=owner.id,
                car_id=UUID(seagull["id"]),
                loan_product_id=product.id,
                status=status,
                price=Decimal(12500),
                deposit=Decimal(2500),
                loan_amount=Decimal(10000),
                interest_rate=Decimal("9.5"),
                interest_type=InterestType.DECLINING,
                months=48,
                payment_per_month=Decimal(251),
                monthly_income=600,
                decided_by_id=None if status == "waiting" else admin.id,
                decided_at=None if status == "waiting" else NOW,
                refusal_reason="No" if status in ("refused", "cancelled") else None,
                closed_by_id=closed_at and admin.id,
                closed_at=closed_at,
            )
        )
        db.commit()

    return add


def add_friend(db, number, name, invited_by):
    friend = drivers.create_driver(db, f"+8551000000{number}", name, PASSWORD)
    friend.invited_by = invited_by
    db.commit()
    return friend


def add_code(client, headers, code):
    return client.post("/driver/invite-code", json={"code": code}, headers=headers)


def my_invites(client, headers):
    return client.get("/driver/invites", headers=headers)


def referrals(client, headers):
    return client.get("/referrals", headers=headers)


def test_every_driver_gets_a_different_code(db):
    codes = {
        drivers.create_driver(db, f"+8551000000{number}", "Test", PASSWORD).invite_code
        for number in range(5)
    }
    assert len(codes) == 5
    for code in codes:
        assert len(code) == 5
        assert set(code) <= set(drivers.INVITE_CODE_LETTERS)


def test_a_code_that_is_taken_is_not_used_again(db, sok, monkeypatch):
    letters = iter(sok.invite_code + "ABCDE")
    monkeypatch.setattr(drivers.secrets, "choice", lambda _: next(letters))

    assert drivers.new_invite_code(db) == "ABCDE"


def test_from_a_code_to_a_started_loan(
    client,
    db,
    sok,
    as_sok,
    driver,  # noqa: F811
    as_driver,  # noqa: F811
    admin_header,  # noqa: F811
    login_as,  # noqa: F811
    seagull,  # noqa: F811
    loan,
):
    code = sok.invite_code
    empty = {"code": code, "dollars_per_friend": 50, "used_code": 0, "got_loan": 0}
    assert my_invites(client, as_sok).json() == empty

    # Small letters and spaces around it are fine.
    added = add_code(client, as_driver, f" {code.lower()} ")
    assert added.status_code == 200
    assert added.json()["invited_by"] == {"full_name": "Sok"}
    assert client.get("/driver/me", headers=as_driver).json() == added.json()
    assert my_invites(client, as_sok).json() == empty | {"used_code": 1}

    add_documents(db, driver)
    branch = add_branch(db, loan.bank)
    details = {
        "car_id": seagull["id"],
        "loan_product_id": str(loan.id),
        "deposit_percent": 20,
        "months": 48,
        "payment_per_month": 251,
        "monthly_income": 600,
        "agreed": True,
    }
    application_id = send(client, as_driver, details).json()["id"]
    bank = login_as(loan.bank)
    approve(client, bank, application_id, branch_id=str(branch.id))
    # Approved isn't enough.
    assert my_invites(client, as_sok).json()["got_loan"] == 0
    assert referrals(client, admin_header).json()["referrals"] == []

    started = start(client, bank, application_id).json()

    assert my_invites(client, as_sok).json() == empty | {"used_code": 1, "got_loan": 1}
    assert referrals(client, admin_header).json() == {
        "dollars_per_friend": 50,
        "referrals": [
            {
                "driver": {"id": str(sok.id), "full_name": "Sok"},
                "friend": {"id": str(driver.id), "full_name": "Dara Test"},
                "loan_started_at": started["closed_at"],
            }
        ],
    }


def test_codes_that_do_not_work(client, db, sok, driver, as_driver):  # noqa: F811
    no_ev = drivers.create_driver(db, "+85510000000", "No EV", PASSWORD)
    blocked = drivers.create_driver(
        db, "+85510000001", "Blocked", PASSWORD, has_ev=True
    )
    blocked.is_active = False
    db.commit()

    assert add_code(client, as_driver, driver.invite_code).status_code == 400
    for code in ("00000", "K7M4PP", no_ev.invite_code, blocked.invite_code):
        assert add_code(client, as_driver, code).status_code == 404
    for code in ("", "   ", "A" * 21, None):
        assert add_code(client, as_driver, code).status_code == 422
    db.refresh(driver)
    assert driver.invited_by_id is None

    # After mistakes, the right one still works.
    assert add_code(client, as_driver, sok.invite_code).status_code == 200


def test_a_code_can_be_added_only_once(client, db, sok, driver, as_driver):  # noqa: F811
    other = drivers.create_driver(db, "+85510000000", "Other", PASSWORD, has_ev=True)
    add_code(client, as_driver, sok.invite_code)

    for code in (sok.invite_code, other.invite_code):
        assert add_code(client, as_driver, code).status_code == 409
    db.refresh(driver)
    assert driver.invited_by_id == sok.id


def test_a_driver_with_an_ev_cannot_add_a_code(client, db, sok, as_sok):
    other = drivers.create_driver(db, "+85510000000", "Other", PASSWORD, has_ev=True)

    assert add_code(client, as_sok, other.invite_code).status_code == 403
    db.refresh(sok)
    assert sok.invited_by_id is None


def test_only_started_loans_of_their_own_friends_count(
    client,
    db,
    sok,
    as_sok,
    admin_header,  # noqa: F811
    add_loan,  # noqa: F811
    add_application,
):
    other = drivers.create_driver(db, "+85522222222", "Maly", PASSWORD, has_ev=True)
    old, new, waiting, refused, cancelled, no_loan = [
        add_friend(db, number, name, sok)
        for number, name in enumerate(
            ["Old", "New", "Waiting", "Refused", "Cancelled", "No loan"]
        )
    ]
    maly_friend = add_friend(db, 6, "Maly's friend", other)
    nobody = add_friend(db, 7, "Not invited", None)

    second_loan = add_loan("Another Bank", "6", InterestType.FLAT)
    add_application(old, "started", NOW - timedelta(days=9))
    # Two loans are still one friend, with the day of the first one.
    add_application(old, "started", NOW, product=second_loan)
    add_application(new, "started", NOW - timedelta(days=2))
    add_application(waiting, "waiting")
    add_application(refused, "refused")
    add_application(cancelled, "cancelled", NOW)
    add_application(maly_friend, "started", NOW - timedelta(days=5))
    add_application(nobody, "started", NOW)
    # They bought an EV without a loan from us.
    no_loan.has_ev = True
    db.commit()

    mine = my_invites(client, as_sok).json()
    assert (mine["used_code"], mine["got_loan"]) == (6, 2)
    theirs = my_invites(client, log_in_as(client, other)).json()
    assert (theirs["used_code"], theirs["got_loan"]) == (1, 1)

    rows = referrals(client, admin_header).json()["referrals"]
    assert [
        (row["driver"]["full_name"], row["friend"]["full_name"]) for row in rows
    ] == [
        ("Sok", "New"),
        ("Maly", "Maly's friend"),
        ("Sok", "Old"),
    ]
    first_loan = datetime.fromisoformat(rows[-1]["loan_started_at"])
    assert first_loan == NOW - timedelta(days=9)


def test_who_can_see_what(client, sok, as_sok, as_driver, admin_header, login_as, loan):  # noqa: F811
    bank = login_as(loan.bank)

    # Without an EV there is nothing to share yet.
    assert my_invites(client, as_driver).status_code == 403
    for headers in (None, admin_header, bank):
        assert my_invites(client, headers).status_code == 401
        assert add_code(client, headers, sok.invite_code).status_code == 401

    assert referrals(client, admin_header).status_code == 200
    assert referrals(client, bank).status_code == 403
    for headers in (None, as_sok):
        assert referrals(client, headers).status_code == 401


@pytest.mark.parametrize(
    "change", ["invited_by_id = id", "invite_code = 'abcde'", "invite_code = 'K7M40'"]
)
def test_the_database_refuses_wrong_invites(db, driver, change):  # noqa: F811
    with pytest.raises(IntegrityError):
        db.execute(text(f"UPDATE drivers SET {change}"))


def test_the_migration_gives_everyone_a_code(alembic_config):
    """Drivers who joined before invites existed get a code too."""
    phones = [f"+8559900000{number}" for number in range(3)]
    command.downgrade(alembic_config, "f3a95d17be42")
    try:
        with engine.begin() as connection:
            for phone in phones:
                connection.execute(
                    text(
                        "INSERT INTO drivers (phone, full_name, password_hash)"
                        " VALUES (:phone, 'Old', 'x')"
                    ),
                    {"phone": phone},
                )
        command.upgrade(alembic_config, "head")
        with engine.connect() as connection:
            codes = connection.scalars(text("SELECT invite_code FROM drivers")).all()
        assert len(set(codes)) == 3
    finally:
        command.upgrade(alembic_config, "head")
        with engine.begin() as connection:
            connection.execute(text("DELETE FROM drivers"))
