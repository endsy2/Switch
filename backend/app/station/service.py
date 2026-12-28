# PRETEND: only for the demo. A real station has its own server for this.
import random
import uuid
from decimal import ROUND_HALF_UP, Decimal

from sqlalchemy import func, update
from sqlalchemy.orm import Session

from app.charging import service as charging
from app.station.models import StationCharge
from app.station.schemas import ChargeUpdate


class ChargeNotFound(Exception):
    pass


class NoStationWithPrice(Exception):
    pass


def new_charge(db: Session) -> StationCharge:
    """As if a car was just plugged in at the first station that has a price."""
    station = next(
        (
            station
            for station in charging.list_stations(db, only_visible=True)
            if station.price_per_kwh
        ),
        None,
    )
    if station is None:
        raise NoStationWithPrice
    kwh = Decimal(random.randint(10, 40))
    charge = StationCharge(
        station_id=station.id,
        kwh=kwh,
        total=(kwh * station.price_per_kwh).quantize(Decimal("0.01"), ROUND_HALF_UP),
    )
    db.add(charge)
    db.commit()
    return charge


def get_charge(db: Session, charge_id: uuid.UUID) -> StationCharge:
    charge = db.get(StationCharge, charge_id)
    if charge is None:
        raise ChargeNotFound
    return charge


def start_charge(db: Session, charge_id: uuid.UUID) -> StationCharge:
    """Only the first scan starts it. Later ones, also at the same moment, change
    nothing.
    """
    db.execute(
        update(StationCharge)
        .where(StationCharge.id == charge_id, StationCharge.started_at.is_(None))
        .values(started_at=func.now())
    )
    db.commit()
    return get_charge(db, charge_id)


def update_charge(
    db: Session, charge_id: uuid.UUID, changes: ChargeUpdate
) -> StationCharge:
    charge = get_charge(db, charge_id)
    for field, value in changes.model_dump(exclude_unset=True).items():
        setattr(charge, field, value)
    db.commit()
    return charge
