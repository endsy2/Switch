# PRETEND: only for the demo. A real station has its own server for this.
import uuid
from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict


class ChargeStationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str


class ChargeResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    bill_number: int
    station: ChargeStationResponse
    kwh: Decimal
    total: Decimal
    # Both empty until someone scans the QR code.
    started_at: datetime | None
    seconds_charging: float | None
    payment_id: uuid.UUID | None
    paid_at: datetime | None
    created_at: datetime


class ChargeUpdate(BaseModel):
    """What the station learned from Switch. Only the fields it sends are changed."""

    payment_id: uuid.UUID | None = None
    paid_at: datetime | None = None
