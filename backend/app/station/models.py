# PRETEND: a real charging station keeps this in its own database.
import uuid
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Identity,
    Integer,
    Numeric,
    Uuid,
    func,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.charging.models import ChargingStation
from app.database import Base


class StationCharge(Base):
    """One car at a charger. Our payment code never reads this table: it only knows what
    the station sends.
    """

    __tablename__ = "station_charges"
    __table_args__ = (CheckConstraint("kwh > 0 AND total > 0", name="positive"),)

    # In the QR code. Long, so nobody can guess another bill.
    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    # The short number people read: 1, 2, 3...
    bill_number: Mapped[int] = mapped_column(Integer, Identity(), unique=True)
    station_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("charging_stations.id"))
    kwh: Mapped[Decimal] = mapped_column(Numeric(6, 2))
    # US dollars.
    total: Mapped[Decimal] = mapped_column(Numeric(8, 2))
    # When someone scanned the QR code. The pages show the charging from this time.
    started_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    # The id Switch sent back. Empty until a driver taps Switch. Not linked to our
    # payments table, because a real station can't do that either.
    payment_id: Mapped[uuid.UUID | None] = mapped_column(Uuid)
    # Empty until the station hears that it is paid.
    paid_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )

    station: Mapped[ChargingStation] = relationship()

    @property
    def seconds_charging(self) -> float | None:
        """Counted here, because the clock on a phone can be wrong."""
        if self.started_at is None:
            return None
        return max((datetime.now(UTC) - self.started_at).total_seconds(), 0)
