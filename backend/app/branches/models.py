import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, Index, Text, Uuid, func, text, true
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class BankBranch(Base):
    """Where a bank meets drivers. Hide it instead of deleting it, so old meetings
    still show where they were."""

    __tablename__ = "bank_branches"

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    bank_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("banks.id"))
    name: Mapped[str] = mapped_column(Text)
    address: Mapped[str] = mapped_column(Text)
    # Drivers call this when they can't come.
    phone: Mapped[str] = mapped_column(Text)
    # A Google Maps link. Without it, the app searches for the name and address.
    maps_url: Mapped[str | None] = mapped_column(Text)
    is_active: Mapped[bool] = mapped_column(server_default=true())
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )


# A bank can't use the same name twice. Different banks can.
Index(
    "uq_bank_branches_bank_id_name",
    BankBranch.bank_id,
    func.lower(BankBranch.name),
    unique=True,
)
