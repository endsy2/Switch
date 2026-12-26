import uuid
from collections.abc import Sequence

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.cars.models import Car
from app.cars.photos import delete_photo, save_photo
from app.cars.savings import monthly_savings
from app.cars.schemas import CarCreate, CarUpdate, DriverCarResponse
from app.drivers.models import Driver


class CarNotFound(Exception):
    pass


class CarAlreadyExists(Exception):
    pass


def list_cars(db: Session) -> Sequence[Car]:
    return db.scalars(
        select(Car).order_by(func.lower(Car.brand), func.lower(Car.model), Car.year)
    ).all()


def list_visible_cars(db: Session, driver: Driver) -> list[DriverCarResponse]:
    """What this driver can choose from, cheapest first, with their own savings."""
    cars = db.scalars(
        select(Car)
        .where(Car.is_active)
        .order_by(Car.price, func.lower(Car.brand), func.lower(Car.model), Car.year)
    )
    result = []
    for car in cars:
        details = DriverCarResponse.model_validate(car)
        details.savings = monthly_savings(driver, car)
        result.append(details)
    return result


def get_car(db: Session, car_id: uuid.UUID) -> Car:
    car = db.get(Car, car_id)
    if car is None:
        raise CarNotFound
    return car


def get_visible_car(db: Session, car_id: uuid.UUID) -> Car:
    """For drivers: a hidden car is treated the same as one that doesn't exist."""
    car = get_car(db, car_id)
    if not car.is_active:
        raise CarNotFound
    return car


def save(db: Session, car: Car) -> Car:
    try:
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise CarAlreadyExists from error
    return car


def create_car(db: Session, details: CarCreate) -> Car:
    car = Car(**details.model_dump())
    db.add(car)
    return save(db, car)


def update_car(db: Session, car_id: uuid.UUID, changes: CarUpdate) -> Car:
    car = get_car(db, car_id)
    for field, value in changes.model_dump(exclude_none=True).items():
        setattr(car, field, value)
    # The only detail that may be emptied again.
    if "battery_kwh" in changes.model_fields_set:
        car.battery_kwh = changes.battery_kwh
    return save(db, car)


def replace_photo(db: Session, car_id: uuid.UUID, content: bytes) -> Car:
    car = get_car(db, car_id)
    old = car.photo
    new = save_photo(content)
    car.photo = new
    try:
        db.commit()
    except Exception:
        db.rollback()
        delete_photo(new)
        raise
    if old:
        delete_photo(old)
    return car
