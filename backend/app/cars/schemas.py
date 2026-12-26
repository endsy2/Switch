import uuid
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field

from app.schemas import Name

Year = Annotated[int, Field(ge=2000, le=2100)]
Price = Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=2)]
RangeKm = Annotated[int, Field(ge=1, le=2000)]
BatteryKwh = Annotated[Decimal, Field(ge=1, le=300, decimal_places=2)]


class CarCreate(BaseModel):
    brand: Name
    model: Name
    year: Year
    price: Price
    range_km: RangeKm
    battery_kwh: BatteryKwh | None = None


class CarUpdate(BaseModel):
    """Anything left out stays the same. Sending null empties the battery size."""

    brand: Name | None = None
    model: Name | None = None
    year: Year | None = None
    price: Price | None = None
    range_km: RangeKm | None = None
    battery_kwh: BatteryKwh | None = None
    is_active: bool | None = None


class Savings(BaseModel):
    """An estimate for one driver with one car, in whole US dollars."""

    fuel_per_month: int
    charging_per_month: int
    # Below zero when the EV would cost more than fuel.
    saved_per_month: int
    full_charge_cost: int
    full_charge_days: float


class CarDetails(BaseModel):
    """What both drivers and admins see."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    brand: str
    model: str
    year: int
    price: Decimal
    range_km: int
    photo: str | None


class DriverCarResponse(CarDetails):
    """What drivers see."""

    # Null until the driver answers the 2 questions and the car has a battery size.
    savings: Savings | None = None


class CarResponse(CarDetails):
    """What admins see."""

    battery_kwh: Decimal | None
    is_active: bool
