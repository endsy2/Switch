import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Index,
    Numeric,
    SmallInteger,
    String,
    Text,
    Uuid,
    func,
    text,
    true,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class Car(Base):
    """An EV drivers can choose. Hide it instead of deleting it, so old loans stay."""

    __tablename__ = "cars"
    __table_args__ = (
        CheckConstraint("price > 0", name="price_positive"),
        CheckConstraint("range_km > 0", name="range_positive"),
        CheckConstraint("battery_kwh > 0", name="battery_positive"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    brand: Mapped[str] = mapped_column(Text)
    model: Mapped[str] = mapped_column(Text)
    year: Mapped[int] = mapped_column(SmallInteger)
    # US dollars, stored exactly.
    price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    # The carmaker's official range on a full battery.
    range_km: Mapped[int] = mapped_column(SmallInteger)
    # How much electricity a full battery holds. Without it, no savings are shown.
    battery_kwh: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    # A file name in the media folder.
    photo: Mapped[str | None] = mapped_column(String(50))
    is_active: Mapped[bool] = mapped_column(server_default=true())
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )


# Stops the same car being added twice, ignoring capital letters.
Index(
    "uq_cars_brand_model_year",
    func.lower(Car.brand),
    func.lower(Car.model),
    Car.year,
    unique=True,
)
