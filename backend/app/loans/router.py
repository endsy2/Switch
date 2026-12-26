import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.auth.dependencies import require_bank_user
from app.auth.models import User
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
    RefuseRequest,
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


@router.get(
    "/{application_id}/documents/{document_id}/photo", response_class=FileResponse
)
def show_document(
    application_id: uuid.UUID, document_id: uuid.UUID, user: BankUser, db: Database
) -> FileResponse:
    try:
        document = service.get_sent_document(db, user, application_id, document_id)
    except DocumentNotFound as error:
        raise not_found() from error
    return send_photo(document)


@router.post("/{application_id}/approve", response_model=BankApplicationResponse)
def approve(application_id: uuid.UUID, user: BankUser, db: Database) -> LoanApplication:
    return decide(db, user, application_id, refusal_reason=None)


@router.post("/{application_id}/refuse", response_model=BankApplicationResponse)
def refuse(
    application_id: uuid.UUID, body: RefuseRequest, user: BankUser, db: Database
) -> LoanApplication:
    return decide(db, user, application_id, refusal_reason=body.reason)


def decide(
    db: Session, user: User, application_id: uuid.UUID, refusal_reason: str | None
) -> LoanApplication:
    try:
        return service.decide(db, user, application_id, refusal_reason)
    except service.ApplicationNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Application not found"
        ) from error
    except service.AlreadyDecided as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            detail="This application was already approved or refused",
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
