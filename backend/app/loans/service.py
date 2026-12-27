import uuid
from collections.abc import Sequence
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, contains_eager, joinedload, selectinload

from app.auth.models import User
from app.branches.service import get_bookable_branch
from app.cars.service import get_visible_car
from app.documents.models import DriverDocument
from app.documents.service import DocumentNotFound, has_all, list_documents, lock
from app.drivers.models import Driver
from app.loan_products.models import LoanProduct
from app.loan_products.offers import monthly_payment, split_price
from app.loan_products.service import loans_that_fit
from app.loans.models import ApplicationStatus, LoanApplication
from app.loans.schemas import LoanApplicationCreate, MeetingRequest


class LoanNotAvailable(Exception):
    pass


class LoanChanged(Exception):
    pass


class DocumentsMissing(Exception):
    pass


class AlreadyApplied(Exception):
    pass


class ApplicationNotFound(Exception):
    pass


class AlreadyDecided(Exception):
    pass


class NotApproved(Exception):
    pass


class MeetingInThePast(Exception):
    pass


def apply(
    db: Session, driver: Driver, details: LoanApplicationCreate
) -> LoanApplication:
    """Works everything out again: only the driver's choices come from the app."""
    car = get_visible_car(db, details.car_id)
    product = db.scalar(
        loans_that_fit(details.deposit_percent, details.months).where(
            LoanProduct.id == details.loan_product_id
        )
    )
    if product is None:
        raise LoanNotAvailable

    deposit, loan = split_price(car.price, details.deposit_percent)
    payment = monthly_payment(
        loan, product.interest_rate, details.months, product.interest_type
    )
    if round(payment) != details.payment_per_month:
        raise LoanChanged

    # Locked until saved, so the photos can't change while this is being sent.
    lock(db, driver)
    documents = list_documents(db, driver)
    if not has_all(documents):
        raise DocumentsMissing

    application = LoanApplication(
        driver_id=driver.id,
        car_id=car.id,
        loan_product_id=product.id,
        price=car.price,
        deposit=deposit,
        loan_amount=loan,
        interest_rate=product.interest_rate,
        interest_type=product.interest_type,
        months=details.months,
        payment_per_month=payment.quantize(Decimal("0.01")),
        monthly_income=details.monthly_income,
        # The bank keeps these ones, even if the driver changes a photo later.
        documents=list(documents),
    )
    db.add(application)
    try:
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise AlreadyApplied from error
    return application


def list_for_driver(db: Session, driver: Driver) -> Sequence[LoanApplication]:
    """Only this driver's, newest first."""
    return db.scalars(
        select(LoanApplication)
        .where(LoanApplication.driver_id == driver.id)
        .options(
            joinedload(LoanApplication.car),
            joinedload(LoanApplication.loan_product).joinedload(LoanProduct.bank),
            joinedload(LoanApplication.branch),
        )
        .order_by(LoanApplication.created_at.desc(), LoanApplication.id.desc())
    ).all()


def mark_seen(
    db: Session, driver: Driver, application_ids: Sequence[uuid.UUID]
) -> None:
    """Skips other drivers' applications, and those the bank hasn't answered."""
    db.execute(
        update(LoanApplication)
        .where(
            LoanApplication.driver_id == driver.id,
            LoanApplication.id.in_(application_ids),
            LoanApplication.decided_at.is_not(None),
            LoanApplication.answer_seen_at.is_(None),
        )
        .values(answer_seen_at=datetime.now(UTC))
    )
    db.commit()


def list_for_bank(db: Session, user: User) -> Sequence[LoanApplication]:
    """Only this bank's. Waiting ones first, starting with the oldest."""
    return db.scalars(
        select(LoanApplication)
        .join(LoanApplication.loan_product)
        .where(LoanProduct.bank_id == user.bank_id)
        .options(
            contains_eager(LoanApplication.loan_product),
            joinedload(LoanApplication.driver),
            joinedload(LoanApplication.car),
            joinedload(LoanApplication.decided_by),
            joinedload(LoanApplication.closed_by),
            joinedload(LoanApplication.branch),
            selectinload(LoanApplication.documents),
        )
        .order_by(
            LoanApplication.decided_at.desc().nulls_first(),
            LoanApplication.created_at,
        )
    ).all()


def get_sent_document(
    db: Session, user: User, application_id: uuid.UUID, document_id: uuid.UUID
) -> DriverDocument:
    """A photo that was sent to this bank with this application.

    The bank keeps it, even if the driver has removed or replaced it since.
    """
    document = db.scalar(
        select(DriverDocument)
        .select_from(LoanApplication)
        .join(LoanApplication.documents)
        .join(LoanApplication.loan_product)
        .where(
            LoanApplication.id == application_id,
            DriverDocument.id == document_id,
            LoanProduct.bank_id == user.bank_id,
        )
    )
    if document is None:
        raise DocumentNotFound
    return document


def lock_for_bank(
    db: Session, user: User, application_id: uuid.UUID
) -> LoanApplication:
    """Locked until saved, so two people can't both change it.

    Another bank's application is treated the same as one that doesn't exist.
    """
    application = db.scalar(
        select(LoanApplication)
        .join(LoanApplication.loan_product)
        .where(
            LoanApplication.id == application_id,
            LoanProduct.bank_id == user.bank_id,
        )
        .with_for_update(of=LoanApplication)
    )
    if application is None:
        raise ApplicationNotFound
    return application


def lock_waiting(db: Session, user: User, application_id: uuid.UUID) -> LoanApplication:
    """An answer can't be changed later, so only waiting ones can get one."""
    application = lock_for_bank(db, user, application_id)
    if application.status != ApplicationStatus.WAITING:
        db.rollback()
        raise AlreadyDecided
    return application


def lock_approved(
    db: Session, user: User, application_id: uuid.UUID
) -> LoanApplication:
    application = lock_for_bank(db, user, application_id)
    if application.status != ApplicationStatus.APPROVED:
        db.rollback()
        raise NotApproved
    return application


def book(
    db: Session, user: User, application: LoanApplication, meeting: MeetingRequest
) -> None:
    """Only in the future, and only at a visible branch of this bank."""
    if meeting.meeting_at <= datetime.now(UTC):
        raise MeetingInThePast
    application.branch = get_bookable_branch(db, user, meeting.branch_id)
    application.meeting_at = meeting.meeting_at


def approve(
    db: Session, user: User, application_id: uuid.UUID, meeting: MeetingRequest
) -> LoanApplication:
    """Always with a meeting, so the driver knows where to go next."""
    application = lock_waiting(db, user, application_id)
    book(db, user, application, meeting)
    application.status = ApplicationStatus.APPROVED
    application.decided_by_id = user.id
    application.decided_at = datetime.now(UTC)
    db.commit()
    return application


def refuse(
    db: Session, user: User, application_id: uuid.UUID, reason: str
) -> LoanApplication:
    application = lock_waiting(db, user, application_id)
    application.status = ApplicationStatus.REFUSED
    application.refusal_reason = reason
    application.decided_by_id = user.id
    application.decided_at = datetime.now(UTC)
    db.commit()
    return application


def change_meeting(
    db: Session, user: User, application_id: uuid.UUID, meeting: MeetingRequest
) -> LoanApplication:
    """Also books one for a loan that was approved before there were meetings."""
    application = lock_approved(db, user, application_id)
    before = (application.branch_id, application.meeting_at)
    book(db, user, application, meeting)
    if (meeting.branch_id, meeting.meeting_at) != before:
        # The driver's app shows the red number again.
        application.answer_seen_at = None
    db.commit()
    return application


def start(db: Session, user: User, application_id: uuid.UUID) -> LoanApplication:
    """The driver signed, so they have an EV now. This opens their Tasks."""
    application = lock_approved(db, user, application_id)
    application.driver.has_ev = True
    return close(db, user, application, ApplicationStatus.STARTED)


def cancel(
    db: Session, user: User, application_id: uuid.UUID, reason: str
) -> LoanApplication:
    """It didn't go ahead after all. The driver can apply for this loan again."""
    application = lock_approved(db, user, application_id)
    application.refusal_reason = reason
    return close(db, user, application, ApplicationStatus.CANCELLED)


def close(
    db: Session, user: User, application: LoanApplication, status: ApplicationStatus
) -> LoanApplication:
    """Can't be changed later. Saves who did it, and shows the driver a red number."""
    application.status = status
    application.closed_by_id = user.id
    application.closed_at = datetime.now(UTC)
    application.answer_seen_at = None
    db.commit()
    return application
