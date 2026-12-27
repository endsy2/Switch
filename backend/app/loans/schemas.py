import uuid
from datetime import datetime
from decimal import Decimal
from typing import Annotated, Literal

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field

from app.branches.schemas import BranchDetails
from app.documents.models import DocumentKind
from app.loan_products.models import InterestType
from app.loan_products.schemas import DepositPercent, Months
from app.loans.models import ApplicationStatus
from app.schemas import Name


class LoanApplicationCreate(BaseModel):
    """The driver isn't here on purpose: they always come from the token."""

    # Anything else, such as a status, is refused instead of ignored.
    model_config = ConfigDict(extra="forbid")

    car_id: uuid.UUID
    loan_product_id: uuid.UUID
    deposit_percent: DepositPercent
    months: Months
    # The payment on the driver's screen, so they never agree to a different one.
    payment_per_month: int
    monthly_income: Annotated[int, Field(ge=1, le=100_000)]
    # They must agree to share their details with the bank.
    agreed: Literal[True]


class ReasonRequest(BaseModel):
    """Why the bank refuses, or why the loan didn't go ahead."""

    # The driver sees this.
    reason: Name


class MeetingRequest(BaseModel):
    """Where and when the driver meets the bank."""

    branch_id: uuid.UUID
    # With its time zone, so 9:00 always means 9:00 in Cambodia.
    meeting_at: AwareDatetime


class ApplicantResponse(BaseModel):
    """What the driver agreed to share. Not their fuel and km answers."""

    model_config = ConfigDict(from_attributes=True)

    full_name: str
    phone: str


class AppliedCarResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    brand: str
    model: str
    year: int


class AppliedLoanResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    name: str


class DeciderResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    full_name: str


class SentDocumentResponse(BaseModel):
    """Only the name. The photo has its own address, which checks the bank again."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    kind: DocumentKind


class BankApplicationResponse(BaseModel):
    """What the bank sees."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    status: ApplicationStatus
    driver: ApplicantResponse
    car: AppliedCarResponse
    loan_product: AppliedLoanResponse
    price: Decimal
    deposit: Decimal
    loan_amount: Decimal
    interest_rate: Decimal
    interest_type: InterestType
    months: int
    payment_per_month: Decimal
    monthly_income: int
    documents: list[SentDocumentResponse]
    created_at: datetime
    decided_by: DeciderResponse | None
    decided_at: datetime | None
    closed_by: DeciderResponse | None
    closed_at: datetime | None
    refusal_reason: str | None
    branch: BranchDetails | None
    meeting_at: datetime | None


class LoanBankResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    name: str


class DriverLoanResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    bank: LoanBankResponse


class DriverCarPhotoResponse(AppliedCarResponse):
    photo: str | None


class DriverApplicationResponse(BaseModel):
    """What the driver sees. Not who at the bank answered."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    status: ApplicationStatus
    car: DriverCarPhotoResponse
    loan_product: DriverLoanResponse
    deposit: Decimal
    loan_amount: Decimal
    interest_rate: Decimal
    interest_type: InterestType
    months: int
    payment_per_month: Decimal
    created_at: datetime
    # When the bank said yes or no.
    decided_at: datetime | None
    # When the loan started, or when the bank said it didn't go ahead.
    closed_at: datetime | None
    refusal_reason: str | None
    branch: BranchDetails | None
    meeting_at: datetime | None
    has_new_answer: bool


class SeenRequest(BaseModel):
    """The applications on the driver's screen, so a newer answer isn't missed."""

    application_ids: Annotated[list[uuid.UUID], Field(min_length=1, max_length=1000)]


class LoanApplicationResponse(BaseModel):
    """What the driver gets back after applying."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    status: ApplicationStatus
    loan_amount: Decimal
    months: int
    payment_per_month: Decimal
    created_at: datetime
