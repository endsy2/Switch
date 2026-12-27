import uuid
from typing import Annotated

from pydantic import BaseModel, ConfigDict, StringConstraints

from app.drivers.schemas import Phone
from app.schemas import Name

# Only Google Maps, because drivers open this link from the app.
MapsUrl = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        max_length=2000,
        pattern=(
            r"^https://(maps\.app\.goo\.gl/|goo\.gl/maps/|maps\.google\.com/"
            r"|(www\.)?google\.com(\.kh)?/maps)[^\s\x00]*$"
        ),
    ),
]


class BranchCreate(BaseModel):
    bank_id: uuid.UUID
    name: Name
    address: Name
    phone: Phone
    maps_url: MapsUrl | None = None


class BranchUpdate(BaseModel):
    """Anything left out stays the same. Sending null empties the Google Maps link.

    The bank isn't here on purpose: a meeting must stay with the driver's bank.
    """

    name: Name | None = None
    address: Name | None = None
    phone: Phone | None = None
    maps_url: MapsUrl | None = None
    is_active: bool | None = None


class BranchDetails(BaseModel):
    """What drivers see too."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    address: str
    phone: str
    maps_url: str | None


class BranchResponse(BranchDetails):
    """What the portal sees."""

    bank_id: uuid.UUID
    is_active: bool
