import uuid
from datetime import datetime
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, EmailStr, StringConstraints

from app.auth.models import Role

Name = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True, min_length=1, max_length=200, pattern=r"^[^\x00]+$"
    ),
]


class BankCreate(BaseModel):
    name: Name


class BankUserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    email: str
    full_name: str
    role: Role
    status: Literal["invited", "active", "blocked"]


class BankResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    is_active: bool
    users: list[BankUserResponse]


class InviteCreate(BaseModel):
    email: EmailStr
    full_name: Name
    # Admins can't be made here, only bank users.
    role: Literal[Role.BANK_MANAGER, Role.BANK_STAFF]


class InviteResponse(BaseModel):
    token: str
    expires_at: datetime
