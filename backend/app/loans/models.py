import enum
import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Column,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    SmallInteger,
    Table,
    Text,
    Uuid,
    func,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.auth.models import User
from app.branches.models import BankBranch
from app.cars.models import Car
from app.database import Base, text_enum
from app.documents.models import DriverDocument
from app.drivers.models import Driver
from app.loan_products.models import InterestType, LoanProduct


class ApplicationStatus(enum.StrEnum):
    WAITING = "waiting"
    APPROVED = "approved"
    REFUSED = "refused"
    # After the meeting: the driver signed, or it didn't go ahead.
    STARTED = "started"
    CANCELLED = "cancelled"


# Which photos were sent with which application. A bank can only open these.
application_documents = Table(
    "application_documents",
    Base.metadata,
    Column(
        "application_id",
        ForeignKey("loan_applications.id", ondelete="CASCADE"),
        primary_key=True,
    ),
    # No cascade here: the database refuses to delete a photo that a bank has.
    Column(
        "document_id", ForeignKey("driver_documents.id"), primary_key=True, index=True
    ),
)


class LoanApplication(Base):
    """A driver asking one bank for one loan."""

    __tablename__ = "loan_applications"
    __table_args__ = (
        CheckConstraint("monthly_income > 0", name="income_positive"),
        CheckConstraint("loan_amount > 0", name="loan_amount_positive"),
        CheckConstraint(
            "(status = 'waiting') = (decided_at IS NULL)"
            " AND (decided_at IS NULL) = (decided_by_id IS NULL)",
            name="decision_complete",
        ),
        CheckConstraint(
            "(status IN ('refused', 'cancelled')) = (refusal_reason IS NOT NULL)",
            name="refusal_has_reason",
        ),
        CheckConstraint(
            "(status IN ('started', 'cancelled')) = (closed_at IS NOT NULL)"
            " AND (closed_at IS NULL) = (closed_by_id IS NULL)",
            name="closing_complete",
        ),
        CheckConstraint(
            "answer_seen_at IS NULL OR decided_at IS NOT NULL",
            name="seen_after_decision",
        ),
        CheckConstraint(
            "(branch_id IS NULL) = (meeting_at IS NULL)", name="meeting_complete"
        ),
        CheckConstraint(
            "meeting_at IS NULL OR status NOT IN ('waiting', 'refused')",
            name="meeting_only_if_approved",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    driver_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("drivers.id"), index=True)
    car_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("cars.id"))
    loan_product_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("loan_products.id"), index=True
    )
    status: Mapped[ApplicationStatus] = mapped_column(
        text_enum(ApplicationStatus, "status"),
        server_default=ApplicationStatus.WAITING.value,
    )

    # What the driver agreed to. Copied, so it stays the same if the car's price or
    # the bank's loan changes later. US dollars.
    price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    deposit: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    loan_amount: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    interest_rate: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    interest_type: Mapped[InterestType] = mapped_column(
        text_enum(InterestType, "interest_type")
    )
    months: Mapped[int] = mapped_column(SmallInteger)
    payment_per_month: Mapped[Decimal] = mapped_column(Numeric(10, 2))

    # What the driver typed. Nobody has checked it.
    monthly_income: Mapped[int] = mapped_column(Integer)

    # Empty until the bank approves or refuses.
    decided_by_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    decided_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    # The driver sees this. Why the bank refused, or why it didn't go ahead.
    refusal_reason: Mapped[str | None] = mapped_column(Text)
    # Who said after the meeting that the loan started or didn't go ahead, and when.
    closed_by_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    closed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    # Where and when the driver meets the bank. Booked when the bank approves. Empty
    # for loans that were approved before there were meetings.
    branch_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("bank_branches.id"))
    meeting_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    # When the driver opened the answer. Until then, their app shows a red number.
    # Emptied again when the meeting changes, and after the meeting.
    answer_seen_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    # Also when they agreed to share their details with the bank.
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

    driver: Mapped[Driver] = relationship()
    car: Mapped[Car] = relationship()
    loan_product: Mapped[LoanProduct] = relationship()
    decided_by: Mapped[User | None] = relationship(foreign_keys=decided_by_id)
    closed_by: Mapped[User | None] = relationship(foreign_keys=closed_by_id)
    branch: Mapped[BankBranch | None] = relationship()
    documents: Mapped[list[DriverDocument]] = relationship(
        secondary=application_documents, order_by=DriverDocument.id
    )

    @property
    def has_new_answer(self) -> bool:
        return self.decided_at is not None and self.answer_seen_at is None


# Only one open application for each loan, even if they tap Send twice. If the bank
# refused or it didn't go ahead, they can apply again.
Index(
    "uq_loan_applications_one_open",
    LoanApplication.driver_id,
    LoanApplication.loan_product_id,
    unique=True,
    postgresql_where=text("status NOT IN ('refused', 'cancelled')"),
)
