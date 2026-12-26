import uuid
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field

from app.loan_products.models import InterestType
from app.schemas import Name

InterestRate = Annotated[Decimal, Field(ge=0, le=100, decimal_places=2)]
Months = Annotated[int, Field(ge=1, le=120)]
DepositPercent = Annotated[Decimal, Field(ge=0, lt=100, decimal_places=2)]


class LoanProductCreate(BaseModel):
    bank_id: uuid.UUID
    name: Name
    interest_rate: InterestRate
    interest_type: InterestType
    min_months: Months
    max_months: Months
    min_deposit_percent: DepositPercent


class LoanProductUpdate(BaseModel):
    """Anything left out stays the same.

    The bank isn't here on purpose: drivers agreed to share their details with it,
    so their applications must not move to another one.
    """

    name: Name | None = None
    interest_rate: InterestRate | None = None
    interest_type: InterestType | None = None
    min_months: Months | None = None
    max_months: Months | None = None
    min_deposit_percent: DepositPercent | None = None
    is_active: bool | None = None


class ProductBankResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str


class LoanProductResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    bank: ProductBankResponse
    name: str
    interest_rate: Decimal
    interest_type: InterestType
    min_months: int
    max_months: int
    min_deposit_percent: Decimal
    is_active: bool


class LoanOffer(BaseModel):
    """One bank's loan for one car. The dollars are rounded: it's an estimate."""

    loan_product_id: uuid.UUID
    bank: str
    name: str
    interest_rate: Decimal
    interest_type: InterestType
    payment_per_month: int
    total_interest: int


class LoanOffersResponse(BaseModel):
    """What a driver sees for one deposit and number of months."""

    price: Decimal
    deposit: Decimal
    loan_amount: Decimal
    offers: list[LoanOffer]
