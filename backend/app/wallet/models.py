# PRETEND: this is Grab's wallet, only for the demo. Grab keeps the real one.
import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Numeric, func
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class Wallet(Base):
    """How much money a driver has, in US dollars."""

    __tablename__ = "wallets"
    __table_args__ = (CheckConstraint("balance >= 0", name="not_negative"),)

    # One wallet for each driver.
    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id"), primary_key=True
    )
    balance: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )
