import uuid
from collections.abc import Sequence

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.charging.models import ChargingStation
from app.charging.schemas import StationDetails


class StationNotFound(Exception):
    pass


class StationAlreadyExists(Exception):
    pass


def list_stations(
    db: Session, *, only_visible: bool = False
) -> Sequence[ChargingStation]:
    query = select(ChargingStation).order_by(
        func.lower(ChargingStation.name), func.lower(ChargingStation.address)
    )
    if only_visible:
        query = query.where(ChargingStation.is_active)
    return db.scalars(query).all()


def get_station(db: Session, station_id: uuid.UUID) -> ChargingStation:
    station = db.get(ChargingStation, station_id)
    if station is None:
        raise StationNotFound
    return station


def save(db: Session, station: ChargingStation) -> ChargingStation:
    try:
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise StationAlreadyExists from error
    return station


def create_station(db: Session, details: StationDetails) -> ChargingStation:
    station = ChargingStation(**details.model_dump())
    db.add(station)
    return save(db, station)


def update_station(
    db: Session, station_id: uuid.UUID, details: StationDetails
) -> ChargingStation:
    station = get_station(db, station_id)
    for field, value in details.model_dump().items():
        setattr(station, field, value)
    return save(db, station)


def set_visible(db: Session, station_id: uuid.UUID, is_active: bool) -> ChargingStation:
    station = get_station(db, station_id)
    station.is_active = is_active
    return save(db, station)
