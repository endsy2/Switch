import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Numeric,
    String,
    UniqueConstraint,
    Uuid,
    func,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.charging.models import ChargingStation
from app.database import Base
from app.drivers.models import Driver
from app.tasks.models import Reward


class Payment(Base):
    """A bill a station sent us, and who paid it."""

    __tablename__ = "payments"
    __table_args__ = (
        # Tapping Switch twice finds the same bill again.
        UniqueConstraint(
            "station_id", "bill_number", name="uq_payments_station_id_bill_number"
        ),
        CheckConstraint("kwh > 0 AND total > 0", name="positive"),
        CheckConstraint("discount BETWEEN 0 AND total", name="discount_valid"),
        # Paid means all three are filled in. Not paid means none of them.
        CheckConstraint(
            "num_nonnulls(driver_id, discount, paid_at) IN (0, 3)", name="paid_together"
        ),
        CheckConstraint(
            "reward_id IS NULL OR paid_at IS NOT NULL", name="reward_only_when_paid"
        ),
    )

    # In the link that opens the app. Long, so nobody can guess another bill.
    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    station_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("charging_stations.id"))
    # The station's own number. Text, because every company writes it differently.
    bill_number: Mapped[str] = mapped_column(String(50))
    kwh: Mapped[Decimal] = mapped_column(Numeric(6, 2))
    # US dollars, before the reward.
    total: Mapped[Decimal] = mapped_column(Numeric(8, 2))
    # Who paid. Empty until then.
    driver_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("drivers.id"))
    # Unique, so one reward can never pay for two charges.
    reward_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("rewards.id"), unique=True
    )
    # US dollars. 0 without a reward.
    discount: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    paid_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )

    station: Mapped[ChargingStation] = relationship()
    driver: Mapped[Driver | None] = relationship()
    reward: Mapped[Reward | None] = relationship()
