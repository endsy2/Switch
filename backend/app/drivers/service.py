import secrets
from datetime import UTC, datetime, timedelta

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.auth.service import (
    MAX_PASSWORD_LENGTH,
    MIN_PASSWORD_LENGTH,
    InvalidLogin,
    WeakPassword,
    check_not_locked,
    clear_failed_logins,
    hash_token,
    password_hasher,
    password_matches,
    record_failed_login,
)
from app.drivers.models import Driver, DriverSession
from app.drivers.schemas import DriverUpdate

# Longer than the portal's, because this is the driver's own phone.
SESSION_LIFETIME = timedelta(days=30)
# Without I, L, O, 0 and 1, which look alike.
INVITE_CODE_LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


class PhoneAlreadyUsed(Exception):
    pass


def login(db: Session, phone: str, password: str) -> tuple[str, datetime]:
    check_not_locked(db, phone)

    driver = db.scalar(select(Driver).where(Driver.phone == phone))
    matches = password_matches(password, driver.password_hash if driver else None)
    if not (driver and matches and driver.is_active):
        record_failed_login(db, phone)
        raise InvalidLogin
    clear_failed_logins(db, phone)

    now = datetime.now(UTC)
    db.execute(delete(DriverSession).where(DriverSession.expires_at <= now))
    token = secrets.token_urlsafe(32)
    expires_at = now + SESSION_LIFETIME
    db.add(
        DriverSession(
            driver_id=driver.id, token_hash=hash_token(token), expires_at=expires_at
        )
    )
    db.commit()
    return token, expires_at


def find_session(db: Session, token: str) -> DriverSession | None:
    session = db.scalar(
        select(DriverSession).where(
            DriverSession.token_hash == hash_token(token),
            DriverSession.expires_at > datetime.now(UTC),
        )
    )
    return session if session and session.driver.is_active else None


def logout(db: Session, session: DriverSession) -> None:
    db.delete(session)
    db.commit()


def update_driver(db: Session, driver: Driver, changes: DriverUpdate) -> Driver:
    driver.fuel_per_day = changes.fuel_per_day
    driver.km_per_day = changes.km_per_day
    db.commit()
    return driver


def new_invite_code(db: Session) -> str:
    """A random code, like K7M4P, that no other driver has."""
    while True:
        code = "".join(secrets.choice(INVITE_CODE_LETTERS) for _ in range(5))
        if not db.scalar(select(Driver.id).where(Driver.invite_code == code)):
            return code


def create_driver(
    db: Session, phone: str, full_name: str, password: str, *, has_ev: bool = False
) -> Driver:
    if not MIN_PASSWORD_LENGTH <= len(password) <= MAX_PASSWORD_LENGTH:
        raise WeakPassword
    if db.scalar(select(Driver.id).where(Driver.phone == phone)):
        raise PhoneAlreadyUsed

    driver = Driver(
        phone=phone,
        full_name=full_name,
        password_hash=password_hasher.hash(password),
        has_ev=has_ev,
        invite_code=new_invite_code(db),
    )
    db.add(driver)
    db.commit()
    return driver
