import uuid
from decimal import Decimal
from typing import Annotated, Self

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.schemas import Name

# A box around Cambodia. It catches typing mistakes, such as swapped numbers.
Latitude = Annotated[float, Field(ge=9.5, le=15)]
Longitude = Annotated[float, Field(ge=102, le=108)]
PowerKw = Annotated[int, Field(ge=1, le=1000)]
Ports = Annotated[int, Field(ge=0, le=100)]
PricePerKwh = Annotated[Decimal, Field(gt=0, le=10, decimal_places=4)]


class StationDetails(BaseModel):
    """Everything the admin types. An edit sends all of it again."""

    name: Name
    address: Name
    latitude: Latitude
    longitude: Longitude
    power_kw: PowerKw
    ccs2_ports: Ports = 0
    gbt_ports: Ports = 0
    type2_ports: Ports = 0
    price_per_kwh: PricePerKwh | None = None
    opening_hours: Name | None = None

    @model_validator(mode="after")
    def has_a_port(self) -> Self:
        if self.ccs2_ports + self.gbt_ports + self.type2_ports == 0:
            raise ValueError("A station needs at least one port")
        return self


class StationVisibility(BaseModel):
    is_active: bool


class DriverStationResponse(BaseModel):
    """What drivers see."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    address: str
    latitude: float
    longitude: float
    power_kw: int
    ccs2_ports: int
    gbt_ports: int
    type2_ports: int
    price_per_kwh: Decimal | None
    opening_hours: str | None


class StationResponse(DriverStationResponse):
    """What admins see."""

    is_active: bool
