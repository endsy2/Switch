import uuid
from collections.abc import Sequence
from datetime import datetime

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, selectinload

from app.auth.models import Role, User
from app.auth.service import EmailAlreadyUsed, issue_invite
from app.banks.models import Bank


class BankNameUsed(Exception):
    pass


class BankNotFound(Exception):
    pass


def create_bank(db: Session, name: str) -> Bank:
    bank = Bank(name=name)
    db.add(bank)
    try:
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise BankNameUsed from error
    return bank


def list_banks(db: Session) -> Sequence[Bank]:
    return db.scalars(
        select(Bank).options(selectinload(Bank.users)).order_by(Bank.name)
    ).all()


def invite_user(
    db: Session, bank_id: uuid.UUID, email: str, full_name: str
) -> tuple[str, datetime]:
    """Add someone to a bank's staff and return their invite token.

    Inviting someone again before they accept replaces their old link.
    """
    if db.get(Bank, bank_id) is None:
        raise BankNotFound

    email = email.lower()
    user = db.scalar(select(User).where(User.email == email))
    if user is None:
        user = User(email=email, bank_id=bank_id, role=Role.BANK_STAFF)
        db.add(user)
    elif user.bank_id != bank_id or user.password_hash is not None:
        raise EmailAlreadyUsed
    user.full_name = full_name

    try:
        db.flush()
        token, expires_at = issue_invite(db, user)
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise EmailAlreadyUsed from error
    return token, expires_at
