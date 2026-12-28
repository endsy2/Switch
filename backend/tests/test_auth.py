from datetime import UTC, datetime, timedelta

import pytest
from alembic import command
from fastapi.routing import APIRoute
from sqlalchemy import select, update

from app.auth import service
from app.auth.models import LoginAttempt, UserSession
from app.main import app
from tests.conftest import PASSWORD

# Adding a route here makes it open to everyone. Do it only on purpose.
PUBLIC_ROUTES = {
    ("GET", "/health"),
    ("POST", "/auth/login"),
    ("POST", "/auth/invites/check"),
    ("POST", "/auth/invites/accept"),
    ("GET", "/car-photos/{name}"),
    ("POST", "/driver/login"),
    # The pretend station's bill, opened from the QR code. It has no driver in it.
    ("GET", "/demo-station/charges/{charge_id}"),
}


def log_in(client, email="admin@example.com", password=PASSWORD):
    return client.post("/auth/login", json={"email": email, "password": password})


def auth_header(client):
    return {"Authorization": f"Bearer {log_in(client).json()['token']}"}


def test_login_then_me(client, admin):
    response = client.get("/auth/me", headers=auth_header(client))

    assert response.status_code == 200
    assert response.json() == {
        "id": str(admin.id),
        "email": "admin@example.com",
        "full_name": "Test Admin",
        "role": "admin",
        "bank": None,
    }


def test_email_ignores_capital_letters(client, admin):
    assert log_in(client, email="Admin@Example.com").status_code == 200


def test_wrong_password_and_unknown_email_look_the_same(client, admin):
    wrong_password = log_in(client, password="not the password")
    unknown_email = log_in(client, email="nobody@example.com")

    assert wrong_password.status_code == unknown_email.status_code == 401
    assert wrong_password.json() == unknown_email.json()


def test_blocked_user_cannot_log_in(client, db, admin):
    admin.is_active = False
    db.commit()

    assert log_in(client).status_code == 401


def test_blocking_a_user_ends_their_current_login(client, db, admin):
    headers = auth_header(client)
    admin.is_active = False
    db.commit()

    assert client.get("/auth/me", headers=headers).status_code == 401


def test_invited_user_without_a_password_cannot_log_in(client, db, admin):
    admin.password_hash = None
    db.commit()

    assert log_in(client).status_code == 401


def test_expired_login_is_refused(client, db, admin):
    headers = auth_header(client)
    db.execute(update(UserSession).values(expires_at=datetime.now(UTC)))
    db.commit()

    assert client.get("/auth/me", headers=headers).status_code == 401


def test_logout_ends_only_this_login(client, admin):
    first, second = auth_header(client), auth_header(client)

    assert client.post("/auth/logout", headers=first).status_code == 204
    assert client.get("/auth/me", headers=first).status_code == 401
    assert client.get("/auth/me", headers=second).status_code == 200


def test_token_is_not_stored_in_the_database(client, db, admin):
    token = log_in(client).json()["token"]

    assert db.scalar(select(UserSession.token_hash)) == service.hash_token(token)
    assert service.hash_token(token) != token


@pytest.mark.parametrize("email", ["admin@example.com", "nobody@example.com"])
def test_too_many_attempts_are_blocked_then_allowed_again(client, db, admin, email):
    for _ in range(service.MAX_FAILED_LOGINS):
        assert log_in(client, email=email, password="wrong").status_code == 401

    # Even the right password is refused while blocked.
    assert log_in(client, email=email).status_code == 429

    long_ago = datetime.now(UTC) - service.LOCKOUT - timedelta(seconds=1)
    db.execute(update(LoginAttempt).values(attempted_at=long_ago))
    db.commit()
    expected = 200 if email == admin.email else 401
    assert log_in(client, email=email).status_code == expected


def test_successful_login_resets_the_attempt_count(client, admin):
    for _ in range(2):
        for _ in range(service.MAX_FAILED_LOGINS - 1):
            log_in(client, password="wrong")
        assert log_in(client).status_code == 200


def test_create_admin_rejects_weak_password_and_used_email(db, admin):
    with pytest.raises(service.WeakPassword):
        service.create_admin(db, "new@example.com", "New", "short")
    with pytest.raises(service.EmailAlreadyUsed):
        service.create_admin(db, "ADMIN@example.com", "Again", PASSWORD)


def test_every_route_needs_a_login_unless_listed_as_public(client):
    routes = {
        (method, path)
        for path, methods in app.openapi()["paths"].items()
        for method in (name.upper() for name in methods)
    }

    assert PUBLIC_ROUTES <= routes
    for method, path in routes - PUBLIC_ROUTES:
        assert client.request(method, path).status_code == 401, f"{method} {path}"


def test_no_route_is_hidden_from_the_check_above():
    assert all(r.include_in_schema for r in app.routes if isinstance(r, APIRoute))


def test_migrations_match_the_models(alembic_config):
    command.check(alembic_config)
