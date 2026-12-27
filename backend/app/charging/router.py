import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import require_admin
from app.charging import service
from app.charging.models import ChargingStation
from app.charging.schemas import (
    DriverStationResponse,
    StationDetails,
    StationResponse,
    StationVisibility,
)
from app.database import get_db
from app.drivers.dependencies import get_current_driver

Database = Annotated[Session, Depends(get_db)]

# Every route on this router is for admins only.
router = APIRouter(
    prefix="/charging-stations",
    tags=["charging"],
    dependencies=[Depends(require_admin)],
)
# Every route on this router is for drivers only.
driver_router = APIRouter(
    prefix="/driver/charging-stations",
    tags=["driver"],
    dependencies=[Depends(get_current_driver)],
)


def not_found() -> HTTPException:
    return HTTPException(status.HTTP_404_NOT_FOUND, detail="Station not found")


def already_exists() -> HTTPException:
    return HTTPException(
        status.HTTP_409_CONFLICT,
        detail="A station with that name and address already exists",
    )


@router.get("", response_model=list[StationResponse])
def list_stations(db: Database) -> Sequence[ChargingStation]:
    return service.list_stations(db)


@router.post("", response_model=StationResponse, status_code=status.HTTP_201_CREATED)
def create_station(body: StationDetails, db: Database) -> ChargingStation:
    try:
        return service.create_station(db, body)
    except service.StationAlreadyExists as error:
        raise already_exists() from error


@router.put("/{station_id}", response_model=StationResponse)
def update_station(
    station_id: uuid.UUID, body: StationDetails, db: Database
) -> ChargingStation:
    try:
        return service.update_station(db, station_id, body)
    except service.StationNotFound as error:
        raise not_found() from error
    except service.StationAlreadyExists as error:
        raise already_exists() from error


@router.put("/{station_id}/visibility", response_model=StationResponse)
def set_visible(
    station_id: uuid.UUID, body: StationVisibility, db: Database
) -> ChargingStation:
    try:
        return service.set_visible(db, station_id, body.is_active)
    except service.StationNotFound as error:
        raise not_found() from error


@driver_router.get("", response_model=list[DriverStationResponse])
def list_visible_stations(db: Database) -> Sequence[ChargingStation]:
    return service.list_stations(db, only_visible=True)
