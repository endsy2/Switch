# PRETEND: only for the demo. A real station has its own server for this.
import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import require_admin
from app.database import get_db
from app.station import service
from app.station.dependencies import require_station
from app.station.models import StationCharge
from app.station.schemas import ChargeResponse, ChargeUpdate

Database = Annotated[Session, Depends(get_db)]

router = APIRouter(prefix="/demo-station/charges", tags=["demo station"])


def not_found() -> HTTPException:
    return HTTPException(status.HTTP_404_NOT_FOUND, detail="Bill not found")


# Admins only, so strangers can't fill the database.
@router.post(
    "",
    response_model=ChargeResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(require_admin)],
)
def new_charge(db: Database) -> StationCharge:
    try:
        return service.new_charge(db)
    except service.NoStationWithPrice as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            detail="Add a charging station with a price first",
        ) from error


# Public on purpose: the driver opens it from the QR code, without a login.
@router.get("/{charge_id}", response_model=ChargeResponse)
def show_charge(charge_id: uuid.UUID, db: Database) -> StationCharge:
    try:
        return service.get_charge(db, charge_id)
    except service.ChargeNotFound as error:
        raise not_found() from error


@router.post(
    "/{charge_id}/start",
    response_model=ChargeResponse,
    dependencies=[Depends(require_station)],
)
def start_charge(charge_id: uuid.UUID, db: Database) -> StationCharge:
    try:
        return service.start_charge(db, charge_id)
    except service.ChargeNotFound as error:
        raise not_found() from error


@router.patch(
    "/{charge_id}",
    response_model=ChargeResponse,
    dependencies=[Depends(require_station)],
)
def update_charge(
    charge_id: uuid.UUID, body: ChargeUpdate, db: Database
) -> StationCharge:
    try:
        return service.update_charge(db, charge_id, body)
    except service.ChargeNotFound as error:
        raise not_found() from error
