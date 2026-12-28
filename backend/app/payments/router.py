import uuid
from collections.abc import Iterator
from contextlib import contextmanager
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.charging.service import StationNotFound
from app.database import get_db
from app.drivers.dependencies import CurrentDriver
from app.payments import service
from app.payments.schemas import (
    BillDetails,
    BillStatusResponse,
    NewBillResponse,
    PaymentResponse,
    PayRequest,
    ReceiptResponse,
)
from app.station.dependencies import require_station
from app.wallet.service import NotEnoughMoney

Database = Annotated[Session, Depends(get_db)]

# Every route on this router is for a station's server, with the station key.
station_router = APIRouter(
    prefix="/station/bills", tags=["station"], dependencies=[Depends(require_station)]
)
driver_router = APIRouter(prefix="/driver/payments", tags=["driver"])


@contextmanager
def explained_errors() -> Iterator[None]:
    """What the station or driver is told when something can't be done."""
    try:
        yield
    except service.PaymentNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Bill not found"
        ) from error
    except StationNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Station not found"
        ) from error
    except service.BillChanged as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            detail="This bill number was already used for another charge",
        ) from error
    except service.AlreadyPaid as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="This bill is already paid"
        ) from error
    except service.RewardNotUsable as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="You can't use this reward"
        ) from error
    except NotEnoughMoney as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="Not enough money in the wallet"
        ) from error


@station_router.post("", status_code=status.HTTP_201_CREATED)
def make_bill(body: BillDetails, db: Database) -> NewBillResponse:
    with explained_errors():
        payment = service.make_bill(db, body)
    return NewBillResponse(id=payment.id, link=service.link_to(payment))


@station_router.get("/{payment_id}")
def is_it_paid(payment_id: uuid.UUID, db: Database) -> BillStatusResponse:
    with explained_errors():
        payment = service.get_payment(db, payment_id)
    return BillStatusResponse(
        id=payment.id, is_paid=payment.paid_at is not None, paid_at=payment.paid_at
    )


# The driver comes from the token, so nobody can pay with someone else's wallet.
@driver_router.get("/{payment_id}")
def show(payment_id: uuid.UUID, driver: CurrentDriver, db: Database) -> PaymentResponse:
    with explained_errors():
        return service.show(db, driver, payment_id)


@driver_router.post("/{payment_id}/pay")
def pay(
    payment_id: uuid.UUID, body: PayRequest, driver: CurrentDriver, db: Database
) -> ReceiptResponse:
    with explained_errors():
        return service.pay(db, driver, payment_id, body.reward_id)
