import uuid
from datetime import UTC, datetime
from decimal import ROUND_HALF_UP, Decimal

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session

from app.charging import service as charging
from app.config import settings
from app.drivers.models import Driver
from app.payments.models import Payment
from app.payments.schemas import (
    BillDetails,
    PaymentResponse,
    ReceiptResponse,
    UsableRewardResponse,
)
from app.tasks import service as tasks
from app.tasks.models import Reward, RewardType
from app.tasks.schemas import RewardResponse
from app.wallet import service as wallet


class PaymentNotFound(Exception):
    pass


class BillChanged(Exception):
    pass


class AlreadyPaid(Exception):
    pass


class RewardNotUsable(Exception):
    pass


def link_to(payment: Payment) -> str:
    return f"{settings.pay_link}{payment.id}"


def make_bill(db: Session, details: BillDetails) -> Payment:
    """Sending the same bill again finds the one we already have."""
    charging.get_station(db, details.station_id)
    db.execute(
        insert(Payment)
        .values(**details.model_dump())
        .on_conflict_do_nothing(
            index_elements=[Payment.station_id, Payment.bill_number]
        )
    )
    db.commit()
    payment = db.scalars(
        select(Payment).where(
            Payment.station_id == details.station_id,
            Payment.bill_number == details.bill_number,
        )
    ).one()
    # A driver may be looking at the old price.
    if (payment.kwh, payment.total) != (details.kwh, details.total):
        raise BillChanged
    return payment


def get_payment(db: Session, payment_id: uuid.UUID) -> Payment:
    payment = db.get(Payment, payment_id)
    if payment is None:
        raise PaymentNotFound
    return payment


def discount_for(total: Decimal, reward: Reward | RewardResponse) -> Decimal:
    """In dollars and whole cents. Never more than the bill."""
    if reward.reward_type == RewardType.PERCENT:
        off = (total * reward.reward_amount / 100).quantize(
            Decimal("0.01"), ROUND_HALF_UP
        )
        off = min(off, reward.reward_max)
    else:
        off = reward.reward_amount
    return min(off, total)


def show(db: Session, driver: Driver, payment_id: uuid.UUID) -> PaymentResponse:
    payment = get_payment(db, payment_id)
    is_paid = payment.paid_at is not None
    rewards = (
        []
        if is_paid
        else [
            UsableRewardResponse(
                **reward.model_dump(), discount=discount_for(payment.total, reward)
            )
            for reward in tasks.list_rewards(db, driver)
            if not reward.has_expired and reward.used_on is None
        ]
    )
    return PaymentResponse(
        id=payment.id,
        station_name=payment.station.name,
        kwh=payment.kwh,
        total=payment.total,
        created_at=payment.created_at,
        is_paid=is_paid,
        receipt=(
            receipt(db, driver, payment) if payment.driver_id == driver.id else None
        ),
        balance=wallet.get_balance(db, driver),
        rewards=sorted(rewards, key=lambda reward: reward.discount, reverse=True),
    )


def receipt(db: Session, driver: Driver, payment: Payment) -> ReceiptResponse:
    return ReceiptResponse(
        discount=payment.discount,
        paid=payment.total - payment.discount,
        paid_at=payment.paid_at,
        balance=wallet.get_balance(db, driver),
    )


def pay(
    db: Session, driver: Driver, payment_id: uuid.UUID, reward_id: uuid.UUID | None
) -> ReceiptResponse:
    """Takes the money and marks the bill as paid, both or neither. Tapping Pay twice
    gives the same receipt back and takes nothing more.
    """
    # Locked until the end, so the same bill can't be paid twice at the same moment.
    payment = db.scalar(
        select(Payment)
        .where(Payment.id == payment_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if payment is None:
        raise PaymentNotFound
    if payment.driver_id == driver.id:
        return receipt(db, driver, payment)
    if payment.paid_at is not None:
        raise AlreadyPaid

    reward = use_reward(db, driver, reward_id) if reward_id else None
    discount = discount_for(payment.total, reward) if reward else Decimal(0)
    wallet.take_money(db, driver, payment.total - discount)
    payment.driver_id = driver.id
    payment.reward_id = reward_id
    payment.discount = discount
    payment.paid_at = datetime.now(UTC)
    db.commit()
    return receipt(db, driver, payment)


def use_reward(db: Session, driver: Driver, reward_id: uuid.UUID) -> Reward:
    """This driver's own reward, if it still works and wasn't used yet."""
    # Locked too, so it can't pay for two bills at the same moment.
    reward = db.scalar(
        select(Reward)
        .where(
            Reward.id == reward_id,
            Reward.driver_id == driver.id,
            Reward.use_by >= tasks.today(),
        )
        .with_for_update()
    )
    if reward is None or db.scalar(
        select(Payment.id).where(Payment.reward_id == reward_id)
    ):
        raise RewardNotUsable
    return reward
