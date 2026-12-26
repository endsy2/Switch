from decimal import Decimal

from app.cars.models import Car
from app.cars.schemas import Savings
from app.config import settings
from app.drivers.models import Driver

WORK_DAYS_PER_MONTH = 26
# Traffic, heat and air conditioning use more than the carmaker's official test.
REAL_RANGE = Decimal("0.8")


def monthly_savings(driver: Driver, car: Car) -> Savings | None:
    """Fuel now compared with charging this car. None if a number is missing."""
    if (
        driver.fuel_per_day is None
        or driver.km_per_day is None
        or car.battery_kwh is None
    ):
        return None

    km_per_charge = car.range_km * REAL_RANGE
    full_charge = car.battery_kwh * settings.charging_price_per_kwh
    charges = driver.km_per_day * WORK_DAYS_PER_MONTH / km_per_charge

    # Whole dollars, because this is an estimate. Rounded before subtracting, so
    # the numbers on the screen add up.
    fuel = round(driver.fuel_per_day * WORK_DAYS_PER_MONTH)
    charging = round(charges * full_charge)
    return Savings(
        fuel_per_month=fuel,
        charging_per_month=charging,
        saved_per_month=fuel - charging,
        full_charge_cost=round(full_charge),
        full_charge_days=round(float(km_per_charge / driver.km_per_day), 1),
    )
