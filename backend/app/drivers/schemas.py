import re
import uuid
from datetime import datetime
from decimal import Decimal
from typing import Annotated

from pydantic import AfterValidator, BaseModel, ConfigDict, Field

from app.auth.service import MAX_PASSWORD_LENGTH


def normalize_phone(value: str) -> str:
    """Turn 012 345 678, 85512345678 or +855 12 345 678 into +85512345678."""
    digits = re.sub(r"[\s().-]", "", value)
    match = re.fullmatch(r"(?:\+?855|0)([1-9][0-9]{7,8})", digits, re.ASCII)
    if match is None:
        raise ValueError("That is not a valid Cambodian phone number")
    return f"+855{match[1]}"


Phone = Annotated[str, Field(max_length=30), AfterValidator(normalize_phone)]


class DriverLoginRequest(BaseModel):
    phone: Phone
    password: str = Field(min_length=1, max_length=MAX_PASSWORD_LENGTH)


class DriverLoginResponse(BaseModel):
    token: str
    expires_at: datetime


class InvitedByResponse(BaseModel):
    """Only the name: nothing else about the other driver."""

    model_config = ConfigDict(from_attributes=True)

    full_name: str


class DriverResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    phone: str
    full_name: str
    has_ev: bool
    fuel_per_day: Decimal | None
    km_per_day: int | None
    invited_by: InvitedByResponse | None


class DriverUpdate(BaseModel):
    """The 2 questions about their driving. Always answered together."""

    # Anything else, such as a phone number, is refused instead of ignored.
    model_config = ConfigDict(extra="forbid")

    fuel_per_day: Decimal = Field(gt=0, le=200, decimal_places=2)
    km_per_day: int = Field(ge=1, le=1000)
