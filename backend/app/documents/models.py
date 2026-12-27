import enum
import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, Index, String, Uuid, func, text
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base, text_enum


class DocumentKind(enum.StrEnum):
    """A driver needs all of these before they can apply for a loan."""

    # Two photos: the front and the back.
    ID_CARD = "id_card"
    GRAB_INCOME = "grab_income"
    DRIVING_LICENCE = "driving_licence"
    # A family book, or something else that shows where they live.
    ADDRESS_PROOF = "address_proof"


class DriverDocument(Base):
    """One photo of a driver's document. It is private, unlike a car's photo."""

    __tablename__ = "driver_documents"

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    driver_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("drivers.id"), index=True)
    kind: Mapped[DocumentKind] = mapped_column(text_enum(DocumentKind, "kind"))
    # Only the name. The folder is in the settings.
    file_name: Mapped[str] = mapped_column(String(50), unique=True)
    # Photos are sorted by this. A new photo gets the place of the one it replaces, so
    # the front of an ID card doesn't move below the back.
    place: Mapped[uuid.UUID] = mapped_column(Uuid, server_default=text("uuidv7()"))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    # Set when the driver removes or replaces a photo that a bank already has.
    # The driver no longer sees it. A photo that was never sent is really deleted.
    removed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


# One photo at a time for each document, except the two that can have more.
Index(
    "uq_driver_documents_one_photo",
    DriverDocument.driver_id,
    DriverDocument.kind,
    unique=True,
    postgresql_where=text(
        "removed_at IS NULL AND kind NOT IN ('id_card', 'address_proof')"
    ),
)
