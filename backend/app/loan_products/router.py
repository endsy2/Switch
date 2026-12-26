import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import CurrentUser, require_admin
from app.banks.service import BankNotFound
from app.cars.service import CarNotFound
from app.database import get_db
from app.drivers.dependencies import get_current_driver
from app.loan_products import service
from app.loan_products.models import LoanProduct
from app.loan_products.schemas import (
    DepositPercent,
    LoanOffersResponse,
    LoanProductCreate,
    LoanProductResponse,
    LoanProductUpdate,
    Months,
)

# For the portal: admins and bank users.
router = APIRouter(prefix="/loan-products", tags=["loan products"])
# Every route on this router is for drivers only.
driver_router = APIRouter(
    prefix="/driver/loan-offers",
    tags=["driver"],
    dependencies=[Depends(get_current_driver)],
)

Database = Annotated[Session, Depends(get_db)]
# Everyone in the portal can look, but only admins can add or change loans.
AdminOnly = Depends(require_admin)


def name_used() -> HTTPException:
    return HTTPException(
        status.HTTP_409_CONFLICT, detail="This bank already has a loan with that name"
    )


def invalid_months() -> HTTPException:
    return HTTPException(
        status.HTTP_422_UNPROCESSABLE_CONTENT,
        detail="The shortest length can't be longer than the longest",
    )


@driver_router.get("")
def list_offers(
    car_id: uuid.UUID, deposit_percent: DepositPercent, months: Months, db: Database
) -> LoanOffersResponse:
    try:
        return service.list_offers(db, car_id, deposit_percent, months)
    except CarNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Car not found"
        ) from error


@router.get("", response_model=list[LoanProductResponse])
def list_products(user: CurrentUser, db: Database) -> Sequence[LoanProduct]:
    return service.list_products(db, user)


@router.post(
    "",
    response_model=LoanProductResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[AdminOnly],
)
def create_product(body: LoanProductCreate, db: Database) -> LoanProduct:
    try:
        return service.create_product(db, body)
    except BankNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Bank not found"
        ) from error
    except service.NameAlreadyUsed as error:
        raise name_used() from error
    except service.InvalidMonths as error:
        raise invalid_months() from error


@router.patch(
    "/{product_id}", response_model=LoanProductResponse, dependencies=[AdminOnly]
)
def update_product(
    product_id: uuid.UUID, body: LoanProductUpdate, db: Database
) -> LoanProduct:
    try:
        return service.update_product(db, product_id, body)
    except service.LoanProductNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Loan product not found"
        ) from error
    except service.NameAlreadyUsed as error:
        raise name_used() from error
    except service.InvalidMonths as error:
        raise invalid_months() from error
