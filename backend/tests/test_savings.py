from decimal import Decimal

import pytest

from app.cars.models import Car
from app.cars.savings import monthly_savings
from app.config import settings
from app.drivers.models import Driver
from tests.test_cars import DOLPHIN, admin_header  # noqa: F401
from tests.test_drivers import driver, driver_header  # noqa: F401


@pytest.fixture(autouse=True)
def charging_price(monkeypatch):
    """The math is tested with one price, whatever is in .env."""
    monkeypatch.setattr(settings, "charging_price_per_kwh", Decimal("0.3375"))


def dara(fuel="12", km=120):
    return Driver(fuel_per_day=fuel and Decimal(fuel), km_per_day=km)


def seagull(battery="30"):
    return Car(range_km=305, battery_kwh=battery and Decimal(battery))


def test_the_worked_example():
    savings = monthly_savings(dara(), seagull())

    assert savings.model_dump() == {
        "fuel_per_month": 312,
        "charging_per_month": 129,
        "saved_per_month": 183,
        "full_charge_cost": 10,
        "full_charge_days": 2.0,
    }


def test_an_ev_that_costs_more_is_shown_honestly():
    savings = monthly_savings(dara(fuel="4"), seagull())

    assert savings.fuel_per_month == 104
    assert savings.saved_per_month == 104 - 129


@pytest.mark.parametrize(
    ("driver_answers", "battery"),
    [({"fuel": None}, "30"), ({"km": None}, "30"), ({}, None)],
)
def test_no_savings_when_a_number_is_missing(driver_answers, battery):
    assert monthly_savings(dara(**driver_answers), seagull(battery)) is None


def test_a_higher_charging_price_means_lower_savings(monkeypatch):
    monkeypatch.setattr(settings, "charging_price_per_kwh", Decimal("0.675"))

    assert monthly_savings(dara(), seagull()).charging_per_month == 259


def test_savings_appear_on_the_car_list_after_answering(
    client,
    admin_header,  # noqa: F811
    driver,  # noqa: F811
):
    for model, battery in [("Seagull", "30"), ("No Battery", None)]:
        new = DOLPHIN | {"model": model, "range_km": 305, "battery_kwh": battery}
        assert client.post("/cars", json=new, headers=admin_header).status_code == 201
    headers = driver_header(client)

    def savings():
        cars = client.get("/driver/cars", headers=headers).json()
        return {car["model"]: car["savings"] for car in cars}

    assert savings() == {"Seagull": None, "No Battery": None}

    answers = {"fuel_per_day": "12", "km_per_day": 120}
    client.patch("/driver/me", json=answers, headers=headers)
    assert savings()["Seagull"]["saved_per_month"] == 183
    assert savings()["No Battery"] is None
