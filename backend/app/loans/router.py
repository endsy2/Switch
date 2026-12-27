import uuid
from collections.abc import Iterator, Sequence
from contextlib import contextmanager
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy.orm import Session

from app.auth.dependencies import require_bank_user
from app.auth.models import User
from app.branches.service import BranchNotFound
from app.cars.service import CarNotFound
from app.database import get_db
from app.documents.router import not_found, send_photo
from app.documents.service import DocumentNotFound
from app.drivers.dependencies import CurrentDriver
from app.loans import service
from app.loans.models import LoanApplication
from app.loans.schemas import (
    BankApplicationResponse,
    DriverApplicationResponse,
    LoanApplicationCreate,
    LoanApplicationResponse,
    MeetingRequest,
    ReasonRequest,
    SeenRequest,
)

Database = Annotated[Session, Depends(get_db)]
BankUser = Annotated[User, Depends(require_bank_user)]

# For the portal: bank staff.
router = APIRouter(prefix="/loan-applications", tags=["loan applications"])
driver_router = APIRouter(prefix="/driver/loan-applications", tags=["driver"])


@router.get("", response_model=list[BankApplicationResponse])
def list_applications(user: BankUser, db: Database) -> Sequence[LoanApplication]:
    return service.list_for_bank(db, user)


@router.get("/{application_id}/documents/{document_id}/photo", response_class=Response)
def show_document(
    application_id: uuid.UUID, document_id: uuid.UUID, user: BankUser, db: Database
) -> Response:
    try:
        document = service.get_sent_document(db, user, application_id, document_id)
    except DocumentNotFound as error:
        raise not_found() from error
    return send_photo(document)


@router.post("/{application_id}/approve", response_model=BankApplicationResponse)
def approve(
    application_id: uuid.UUID, body: MeetingRequest, user: BankUser, db: Database
) -> LoanApplication:
    with explained_errors():
        return service.approve(db, user, application_id, body)


@router.post("/{application_id}/refuse", response_model=BankApplicationResponse)
def refuse(
    application_id: uuid.UUID, body: ReasonRequest, user: BankUser, db: Database
) -> LoanApplication:
    with explained_errors():
        return service.refuse(db, user, application_id, body.reason)


@router.put("/{application_id}/meeting", response_model=BankApplicationResponse)
def change_meeting(
    application_id: uuid.UUID, body: MeetingRequest, user: BankUser, db: Database
) -> LoanApplication:
    with explained_errors():
        return service.change_meeting(db, user, application_id, body)


@router.post("/{application_id}/start", response_model=BankApplicationResponse)
def start(application_id: uuid.UUID, user: BankUser, db: Database) -> LoanApplication:
    with explained_errors():
        return service.start(db, user, application_id)


@router.post("/{application_id}/cancel", response_model=BankApplicationResponse)
def cancel(
    application_id: uuid.UUID, body: ReasonRequest, user: BankUser, db: Database
) -> LoanApplication:
    with explained_errors():
        return service.cancel(db, user, application_id, body.reason)


@contextmanager
def explained_errors() -> Iterator[None]:
    """What the bank is told when an answer or a meeting can't be saved."""
    try:
        yield
    except service.ApplicationNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Application not found"
        ) from error
    except service.AlreadyDecided as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            detail="This application was already approved or refused",
        ) from error
    except service.NotApproved as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="This only works for an approved loan"
        ) from error
    except BranchNotFound as error:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, detail="Choose another branch"
        ) from error
    except service.MeetingInThePast as error:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="The meeting must be in the future",
        ) from error


@driver_router.get("", response_model=list[DriverApplicationResponse])
def list_own_applications(
    driver: CurrentDriver, db: Database
) -> Sequence[LoanApplication]:
    return service.list_for_driver(db, driver)


@driver_router.post("/seen", status_code=status.HTTP_204_NO_CONTENT)
def mark_seen(body: SeenRequest, driver: CurrentDriver, db: Database) -> None:
    service.mark_seen(db, driver, body.application_ids)


@driver_router.post(
    "", response_model=LoanApplicationResponse, status_code=status.HTTP_201_CREATED
)
def apply(
    body: LoanApplicationCreate, driver: CurrentDriver, db: Database
) -> LoanApplication:
    try:
        return service.apply(db, driver, body)
    except (CarNotFound, service.LoanNotAvailable) as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="This loan is no longer available"
        ) from error
    except service.LoanChanged as error:
        raise HTTPException(
            status.HTTP_412_PRECONDITION_FAILED,
            detail="The payment has changed. Look at the loan again.",
        ) from error
    except service.DocumentsMissing as error:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, detail="Add all your documents first"
        ) from error
    except service.AlreadyApplied as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            detail="You already have a waiting or approved application for this loan",
        ) from error
