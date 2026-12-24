import enum
import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Enum,
    ForeignKey,
    Index,
    Numeric,
    SmallInteger,
    Text,
    Uuid,
    func,
    text,
    true,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.banks.models import Bank
from app.database import Base


class InterestType(enum.StrEnum):
    # Interest on what is still owed.
    DECLINING = "declining"
    # Interest on the full amount for the whole loan.
    FLAT = "flat"


class LoanProduct(Base):
    """A loan a bank offers. Hide it instead of deleting it, so old loans stay."""

    __tablename__ = "loan_products"
    __table_args__ = (
        CheckConstraint("interest_rate BETWEEN 0 AND 100", name="interest_rate_valid"),
        CheckConstraint(
            "min_months >= 1 AND min_months <= max_months", name="months_valid"
        ),
        CheckConstraint(
            "min_deposit_percent >= 0 AND min_deposit_percent < 100",
            name="deposit_valid",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    bank_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("banks.id"))
    name: Mapped[str] = mapped_column(Text)
    # Percent per year: 12.50 means 12.5%.
    interest_rate: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    interest_type: Mapped[InterestType] = mapped_column(
        Enum(
            InterestType,
            name="interest_type",
            native_enum=False,
            create_constraint=True,
            length=20,
            values_callable=lambda types: [type_.value for type_ in types],
        )
    )
    min_months: Mapped[int] = mapped_column(SmallInteger)
    max_months: Mapped[int] = mapped_column(SmallInteger)
    min_deposit_percent: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    is_active: Mapped[bool] = mapped_column(server_default=true())
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

    bank: Mapped[Bank] = relationship(lazy="joined", innerjoin=True)


# A bank can't use the same name twice. Different banks can.
Index(
    "uq_loan_products_bank_id_name",
    LoanProduct.bank_id,
    func.lower(LoanProduct.name),
    unique=True,
)
