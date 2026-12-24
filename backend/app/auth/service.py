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


def login(db: Session, email: str, password: str) -> tuple[str, datetime]:
    email = email.lower()
    now = datetime.now(UTC)

    # Handle one login per email at a time, so parallel guesses can't skip the limit.
    db.execute(select(func.pg_advisory_xact_lock(func.hashtextextended(email, 0))))
    db.execute(delete(LoginAttempt).where(LoginAttempt.attempted_at < now - LOCKOUT))
    failures = db.scalar(
        select(func.count())
        .select_from(LoginAttempt)
        .where(LoginAttempt.email == email)
    )
    if failures >= MAX_FAILED_LOGINS:
        db.commit()
        raise TooManyAttempts

    user = db.scalar(select(User).where(User.email == email))
    stored_hash = user.password_hash if user else None
    password_matches = password_hasher.verify(password, stored_hash or DUMMY_HASH)
    if not (user and stored_hash and password_matches and user.has_access):
        db.add(LoginAttempt(email=email, attempted_at=now))
        db.commit()
        raise InvalidLogin

    db.execute(delete(LoginAttempt).where(LoginAttempt.email == email))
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
