# PRETEND: this is Grab's wallet, only for the demo. When Grab gives us their API,
# these two functions ask Grab, and the rest of the code stays the same.
from decimal import Decimal

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.drivers.models import Driver
from app.wallet.models import Wallet


class NotEnoughMoney(Exception):
    pass


def get_balance(db: Session, driver: Driver) -> Decimal:
    balance = db.scalar(select(Wallet.balance).where(Wallet.driver_id == driver.id))
    return Decimal(0) if balance is None else balance


def take_money(db: Session, driver: Driver, amount: Decimal) -> Decimal:
    """Returns what is left. The caller saves it, together with the payment."""
    if amount == 0:
        return get_balance(db, driver)
    # Checks and takes in one step, so two payments at once can't use the same money.
    left = db.scalar(
        update(Wallet)
        .where(Wallet.driver_id == driver.id, Wallet.balance >= amount)
        .values(balance=Wallet.balance - amount)
        .returning(Wallet.balance)
    )
    if left is None:
        raise NotEnoughMoney
    return left
