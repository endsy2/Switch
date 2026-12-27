import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Double,
    Index,
    Numeric,
    SmallInteger,
    Text,
    Uuid,
    func,
    text,
    true,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class ChargingStation(Base):
    """Where drivers can charge. Hide it instead of deleting it when it closes."""

    __tablename__ = "charging_stations"
    __table_args__ = (
        CheckConstraint(
            "latitude BETWEEN 9.5 AND 15 AND longitude BETWEEN 102 AND 108",
            name="in_cambodia",
        ),
        CheckConstraint("power_kw > 0", name="power_positive"),
        CheckConstraint("price_per_kwh > 0", name="price_positive"),
        CheckConstraint(
            "ccs2_ports >= 0 AND gbt_ports >= 0 AND type2_ports >= 0"
            " AND ccs2_ports + gbt_ports + type2_ports > 0",
            name="has_ports",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    name: Mapped[str] = mapped_column(Text)
    address: Mapped[str] = mapped_column(Text)
    # The pin on the map.
    latitude: Mapped[float] = mapped_column(Double)
    longitude: Mapped[float] = mapped_column(Double)
    # The fastest charger. More kW means less waiting.
    power_kw: Mapped[int] = mapped_column(SmallInteger)
    # How many cables of each shape. The cable has to fit the car.
    ccs2_ports: Mapped[int] = mapped_column(SmallInteger)
    gbt_ports: Mapped[int] = mapped_column(SmallInteger)
    type2_ports: Mapped[int] = mapped_column(SmallInteger)
    # US dollars. Empty when nobody knows it.
    price_per_kwh: Mapped[Decimal | None] = mapped_column(Numeric(6, 4))
    opening_hours: Mapped[str | None] = mapped_column(Text)
    is_active: Mapped[bool] = mapped_column(server_default=true())
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )


# Stops the same station being added twice. One company can use the same name for
# all its stations, so the address counts too.
Index(
    "uq_charging_stations_name_address",
    func.lower(ChargingStation.name),
    func.lower(ChargingStation.address),
    unique=True,
)
