from datetime import UTC, datetime

import pytest
from sqlalchemy import select, text, update
from sqlalchemy.exc import IntegrityError

from app.auth.models import Invite, Role, User
from app.auth.service import hash_token
from app.banks.models import Bank
from app.main import app
from tests.test_auth import auth_header, log_in

STAFF_EMAIL = "staff@example.com"
STAFF_PASSWORD = "a long staff password"


@pytest.fixture
def admin_header(client, admin):
    return auth_header(client)


@pytest.fixture
def bank(client, admin_header):
    return client.post("/banks", json={"name": "ABC Bank"}, headers=admin_header).json()


def invite(client, headers, bank, email=STAFF_EMAIL, **details):
    return client.post(
        f"/banks/{bank['id']}/invites",
        json={"email": email, "full_name": "Bank Person"} | details,
        headers=headers,
    )


def accept(client, token, password=STAFF_PASSWORD):
    return client.post(
        "/auth/invites/accept", json={"token": token, "password": password}
    )


@pytest.fixture
def staff_header(client, admin_header, bank):
    accept(client, invite(client, admin_header, bank).json()["token"])
    token = log_in(client, STAFF_EMAIL, STAFF_PASSWORD).json()["token"]
    return {"Authorization": f"Bearer {token}"}


def test_admin_adds_and_lists_banks(client, admin_header, bank):
    response = client.get("/banks", headers=admin_header)

    assert response.json() == [
        {"id": bank["id"], "name": "ABC Bank", "is_active": True, "users": []}
    ]


@pytest.mark.parametrize("name", ["ABC Bank", "  abc bank "])
def test_bank_name_can_only_be_used_once(client, admin_header, bank, name):
    response = client.post("/banks", json={"name": name}, headers=admin_header)

    assert response.status_code == 409


@pytest.mark.parametrize("name", ["", "   ", "x" * 201, "a\x00b"])
def test_bank_name_must_be_valid(client, admin_header, name):
    response = client.post("/banks", json={"name": name}, headers=admin_header)

    assert response.status_code == 422


def test_full_invite_flow(client, admin_header, bank):
    token = invite(client, admin_header, bank).json()["token"]
    [user] = client.get("/banks", headers=admin_header).json()[0]["users"]
    assert user["status"] == "invited"

    details = client.post("/auth/invites/check", json={"token": token})
    assert details.json() == {
        "email": STAFF_EMAIL,
        "full_name": "Bank Person",
        "bank_name": "ABC Bank",
    }

    assert accept(client, token).status_code == 204
    login = log_in(client, STAFF_EMAIL, STAFF_PASSWORD)
    me = client.get(
        "/auth/me", headers={"Authorization": f"Bearer {login.json()['token']}"}
    ).json()
    assert me["role"] == "bank_staff"
    assert me["bank"] == {"id": bank["id"], "name": "ABC Bank"}
    [user] = client.get("/banks", headers=admin_header).json()[0]["users"]
    assert user["status"] == "active"


def test_invite_works_only_once(client, admin_header, bank):
    token = invite(client, admin_header, bank).json()["token"]

    assert accept(client, token).status_code == 204
    assert accept(client, token, "someone else's password").status_code == 404
    assert client.post("/auth/invites/check", json={"token": token}).status_code == 404
    assert log_in(client, STAFF_EMAIL, STAFF_PASSWORD).status_code == 200


def test_expired_invite_is_refused(client, db, admin_header, bank):
    token = invite(client, admin_header, bank).json()["token"]
    db.execute(update(Invite).values(expires_at=datetime.now(UTC)))
    db.commit()

    assert accept(client, token).status_code == 404


def test_inviting_again_replaces_the_old_link(client, admin_header, bank):
    old = invite(client, admin_header, bank).json()["token"]
    new = invite(client, admin_header, bank, full_name="New Name").json()["token"]

    assert accept(client, old).status_code == 404
    assert accept(client, new).status_code == 204
    [user] = client.get("/banks", headers=admin_header).json()[0]["users"]
    assert user["full_name"] == "New Name"


def test_short_password_does_not_use_up_the_invite(client, admin_header, bank):
    token = invite(client, admin_header, bank).json()["token"]

    assert accept(client, token, "short").status_code == 422
    assert accept(client, token).status_code == 204


def test_invite_token_is_not_stored(client, db, admin_header, bank):
    token = invite(client, admin_header, bank).json()["token"]

    assert db.scalar(select(Invite.token_hash)) == hash_token(token)


def test_used_emails_cannot_be_invited(client, admin_header, bank, staff_header):
    other = client.post("/banks", json={"name": "Other"}, headers=admin_header).json()

    assert invite(client, admin_header, bank).status_code == 409
    assert invite(client, admin_header, other).status_code == 409
    assert invite(client, admin_header, bank, "Admin@example.com").status_code == 409


def test_pending_invite_cannot_be_moved_to_another_bank(client, admin_header, bank):
    other = client.post("/banks", json={"name": "Other"}, headers=admin_header).json()
    invite(client, admin_header, bank)

    assert invite(client, admin_header, other).status_code == 409


def test_everyone_invited_becomes_bank_staff(client, admin_header, bank):
    # Asking for another role changes nothing.
    invite(client, admin_header, bank, role="admin")

    [user] = client.get("/banks", headers=admin_header).json()[0]["users"]
    assert user["role"] == "bank_staff"


def test_unknown_bank(client, admin_header):
    missing = {"id": "00000000-0000-0000-0000-000000000000"}

    assert invite(client, admin_header, missing).status_code == 404


def test_the_database_has_no_managers(db, staff_header):
    change = "UPDATE users SET role = 'bank_manager' WHERE role = 'bank_staff'"
    with pytest.raises(IntegrityError, match="ck_users_role"):
        db.execute(text(change))


def test_bank_users_are_refused_on_every_bank_route(client, staff_header):
    routes = [
        (method, path)
        for path, methods in app.openapi()["paths"].items()
        for method in methods
        if path.startswith("/banks")
    ]

    assert len(routes) == 3
    for method, path in routes:
        response = client.request(method, path, headers=staff_header)
        assert response.status_code == 403, f"{method} {path}"


def test_turning_off_a_bank_locks_out_its_users(client, db, staff_header):
    db.execute(update(Bank).values(is_active=False))
    db.commit()
    db.expire_all()

    assert client.get("/auth/me", headers=staff_header).status_code == 401
    assert log_in(client, STAFF_EMAIL, STAFF_PASSWORD).status_code == 401


@pytest.mark.parametrize("role,has_bank", [("admin", True), ("bank_staff", False)])
def test_database_refuses_a_role_without_the_right_bank(db, role, has_bank):
    bank = Bank(name="ABC Bank")
    db.add(bank)
    db.flush()
    db.add(
        User(
            email="x@example.com",
            full_name="X",
            role=Role(role),
            bank_id=bank.id if has_bank else None,
        )
    )

    with pytest.raises(IntegrityError, match="bank_matches_role"):
        db.flush()
