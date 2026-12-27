import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Numeric,
    SmallInteger,
    String,
    Uuid,
    false,
    func,
    text,
    true,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class Driver(Base):
    """Someone who logs in to the driver app. Portal users are stored separately."""

    __tablename__ = "drivers"
    __table_args__ = (
        # One way to write each number, so a driver can't have two accounts by accident.
        CheckConstraint(r"phone ~ '^\+855[1-9][0-9]{7,8}$'", name="phone_valid"),
        CheckConstraint("fuel_per_day > 0", name="fuel_positive"),
        CheckConstraint("km_per_day > 0", name="km_positive"),
        CheckConstraint(
            "invite_code ~ '^[A-HJKMNP-Z2-9]{5}$'", name="invite_code_valid"
        ),
        CheckConstraint("invited_by_id <> id", name="not_invited_by_themselves"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    phone: Mapped[str] = mapped_column(String(13), unique=True)
    full_name: Mapped[str] = mapped_column(String(200))
    password_hash: Mapped[str] = mapped_column(String(255))
    is_active: Mapped[bool] = mapped_column(server_default=true())
    # Opens the Tasks tab. Never changed by the driver: only when a bank starts their
    # loan, or when we create the account.
    has_ev: Mapped[bool] = mapped_column(server_default=false())
    # The driver's own answers, in US dollars and km. Empty until they answer.
    fuel_per_day: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    km_per_day: Mapped[int | None] = mapped_column(SmallInteger)
    # Their own code, like K7M4P, to share with friends.
    invite_code: Mapped[str] = mapped_column(String(5), unique=True)
    # The driver whose code they typed. Empty if nobody invited them.
    invited_by_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("drivers.id"), index=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

    invited_by: Mapped["Driver | None"] = relationship(remote_side=[id])


class DriverSession(Base):
    """One login on one phone. Deleting the row logs that phone out."""

    __tablename__ = "driver_sessions"

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id", ondelete="CASCADE"), index=True
    )
    # Only a hash is stored, so a leaked database can't be used to log in.
    token_hash: Mapped[str] = mapped_column(String(64), unique=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )

    driver: Mapped[Driver] = relationship(lazy="joined", innerjoin=True)
