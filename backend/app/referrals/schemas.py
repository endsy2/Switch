import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class InviteCode(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    code: str = Field(min_length=1, max_length=20)


class InvitesResponse(BaseModel):
    """For the driver who shares their code. Only numbers, no friends' names."""

    code: str
    # US dollars for each friend whose loan starts.
    dollars_per_friend: int
    used_code: int
    got_loan: int


class PersonResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    full_name: str


class ReferralResponse(BaseModel):
    """One friend whose loan started, so the driver gets the dollars."""

    driver: PersonResponse
    friend: PersonResponse
    loan_started_at: datetime


class ReferralsResponse(BaseModel):
    dollars_per_friend: int
    referrals: list[ReferralResponse]
