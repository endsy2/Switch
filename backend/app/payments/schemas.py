import uuid
from datetime import datetime
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field

from app.tasks.schemas import RewardResponse


class BillDetails(BaseModel):
    """What a station sends when a driver taps Switch."""

    station_id: uuid.UUID
    # The station's own number for this charge.
    bill_number: Annotated[str, Field(min_length=1, max_length=50)]
    kwh: Annotated[Decimal, Field(gt=0, le=1000, decimal_places=2)]
    # US dollars.
    total: Annotated[Decimal, Field(gt=0, le=10_000, decimal_places=2)]


class NewBillResponse(BaseModel):
    id: uuid.UUID
    # Opens this bill in the driver app.
    link: str


class BillStatusResponse(BaseModel):
    """What a station sees. Not who paid: it doesn't need to know."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    is_paid: bool
    paid_at: datetime | None


class UsableRewardResponse(RewardResponse):
    # US dollars this reward takes off this bill.
    discount: Decimal


class ReceiptResponse(BaseModel):
    discount: Decimal
    # What was taken from the wallet.
    paid: Decimal
    paid_at: datetime
    # What is in the wallet now.
    balance: Decimal


class PaymentResponse(BaseModel):
    """Everything the app needs to show one bill to a driver."""

    id: uuid.UUID
    station_name: str
    kwh: Decimal
    total: Decimal
    created_at: datetime
    is_paid: bool
    # Only for the driver who paid it.
    receipt: ReceiptResponse | None
    balance: Decimal
    # The ones this driver can use now, the biggest discount first.
    rewards: list[UsableRewardResponse]


class PayRequest(BaseModel):
    """Only the reward. The app never sends a price, so nobody can change it."""

    model_config = ConfigDict(extra="forbid")

    reward_id: uuid.UUID | None = None
