import uuid
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field

from app.schemas import Name

Year = Annotated[int, Field(ge=2000, le=2100)]
Price = Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=2)]
RangeKm = Annotated[int, Field(ge=1, le=2000)]


class CarCreate(BaseModel):
    brand: Name
    model: Name
    year: Year
    price: Price
    range_km: RangeKm


class CarUpdate(BaseModel):
    """Anything left out stays the same."""

    brand: Name | None = None
    model: Name | None = None
    year: Year | None = None
    price: Price | None = None
    range_km: RangeKm | None = None
    is_active: bool | None = None


class CarResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    brand: str
    model: str
    year: int
    price: Decimal
    range_km: int
    photo: str | None
    is_active: bool
