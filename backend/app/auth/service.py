import hashlib
import secrets
from datetime import UTC, datetime, timedelta

from pwdlib import PasswordHash
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from app.auth.models import Invite, LoginAttempt, Role, User, UserSession

SESSION_LIFETIME = timedelta(hours=12)
INVITE_LIFETIME = timedelta(days=7)
MAX_FAILED_LOGINS = 5
LOCKOUT = timedelta(minutes=15)
MIN_PASSWORD_LENGTH = 12
MAX_PASSWORD_LENGTH = 128

password_hasher = PasswordHash.recommended()
# Checked when the email is unknown, so both cases take the same time.
DUMMY_HASH = password_hasher.hash(secrets.token_urlsafe())


class InvalidLogin(Exception):
    pass


class TooManyAttempts(Exception):
    pass


class EmailAlreadyUsed(Exception):
    pass


class WeakPassword(Exception):
    pass


class InvalidInvite(Exception):
    pass


def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def check_not_locked(db: Session, login_name: str) -> None:
    """Refuse a login after too many wrong passwords. Used for users and drivers."""
    # Handle one login per name at a time, so parallel guesses can't skip the limit.
    db.execute(select(func.pg_advisory_xact_lock(func.hashtextextended(login_name, 0))))
    oldest = datetime.now(UTC) - LOCKOUT
    db.execute(delete(LoginAttempt).where(LoginAttempt.attempted_at < oldest))
    failures = db.scalar(
        select(func.count())
        .select_from(LoginAttempt)
        .where(LoginAttempt.login_name == login_name)
    )
    if failures >= MAX_FAILED_LOGINS:
        db.commit()
        raise TooManyAttempts


def password_matches(password: str, stored_hash: str | None) -> bool:
    """Takes as long for an account that doesn't exist (None) as for one that does."""
    matches = password_hasher.verify(password, stored_hash or DUMMY_HASH)
    return matches and stored_hash is not None


def record_failed_login(db: Session, login_name: str) -> None:
    db.add(LoginAttempt(login_name=login_name, attempted_at=datetime.now(UTC)))
    db.commit()


def clear_failed_logins(db: Session, login_name: str) -> None:
    db.execute(delete(LoginAttempt).where(LoginAttempt.login_name == login_name))


def login(db: Session, email: str, password: str) -> tuple[str, datetime]:
    email = email.lower()
    check_not_locked(db, email)

    user = db.scalar(select(User).where(User.email == email))
    matches = password_matches(password, user.password_hash if user else None)
    if not (user and matches and user.has_access):
        record_failed_login(db, email)
        raise InvalidLogin
    clear_failed_logins(db, email)

    now = datetime.now(UTC)
    db.execute(delete(UserSession).where(UserSession.expires_at <= now))
    token = secrets.token_urlsafe(32)
    expires_at = now + SESSION_LIFETIME
    db.add(
        UserSession(
            user_id=user.id, token_hash=hash_token(token), expires_at=expires_at
        )
    )
    db.commit()
    return token, expires_at


def find_session(db: Session, token: str) -> UserSession | None:
    session = db.scalar(
        select(UserSession).where(
            UserSession.token_hash == hash_token(token),
            UserSession.expires_at > datetime.now(UTC),
        )
    )
    return session if session and session.user.has_access else None


def logout(db: Session, session: UserSession) -> None:
    db.delete(session)
    db.commit()


def create_admin(db: Session, email: str, full_name: str, password: str) -> User:
    if not MIN_PASSWORD_LENGTH <= len(password) <= MAX_PASSWORD_LENGTH:
        raise WeakPassword
    email = email.lower()
    if db.scalar(select(User.id).where(User.email == email)):
        raise EmailAlreadyUsed

    user = User(
        email=email,
        full_name=full_name,
        password_hash=password_hasher.hash(password),
        role=Role.ADMIN,
    )
    db.add(user)
    db.commit()
    return user


def issue_invite(db: Session, user: User) -> tuple[str, datetime]:
    """Create an invite link token. The caller saves it with db.commit()."""
    db.execute(delete(Invite).where(Invite.user_id == user.id))
    token = secrets.token_urlsafe(32)
    expires_at = datetime.now(UTC) + INVITE_LIFETIME
    db.add(Invite(user_id=user.id, token_hash=hash_token(token), expires_at=expires_at))
    return token, expires_at


def find_invite(db: Session, token: str) -> Invite:
    invite = db.scalar(
        select(Invite).where(
            Invite.token_hash == hash_token(token),
            Invite.expires_at > datetime.now(UTC),
        )
    )
    if invite is None or not invite.user.has_access:
        raise InvalidInvite
    return invite


def accept_invite(db: Session, token: str, password: str) -> None:
    invite = find_invite(db, token)
    # Only one request can delete the row, so a link can't be used twice at once.
    used = db.execute(delete(Invite).where(Invite.id == invite.id).returning(Invite.id))
    if used.scalar() is None:
        db.rollback()
        raise InvalidInvite
    invite.user.password_hash = password_hasher.hash(password)
    db.commit()
