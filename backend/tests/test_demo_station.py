from decimal import Decimal

from app.banks.models import Bank
from tests.test_cars import admin_header  # noqa: F401
from tests.test_loan_products import login_as  # noqa: F401
from tests.test_payments import STATION_KEY, add_station
from tests.test_tasks import NOBODY

URL = "/demo-station/charges"


def new_charge(client, headers):
    return client.post(URL, headers=headers)


def test_a_new_charge(client, db, admin_header):  # noqa: F811
    # Not these two: nobody knows the first price, and the second is hidden.
    add_station(db, name="A", price_per_kwh=None)
    add_station(db, name="B", is_active=False)
    station = add_station(db)

    response = new_charge(client, admin_header)

    assert response.status_code == 201
    charge = response.json()
    assert charge["station"] == {"id": str(station.id), "name": "Test Station 1"}
    assert 10 <= Decimal(charge["kwh"]) <= 40
    assert Decimal(charge["total"]) == Decimal(charge["kwh"]) * Decimal("0.34")
    assert (charge["payment_id"], charge["paid_at"]) == (None, None)
    # The driver opens it from the QR code, without a login.
    assert client.get(f"{URL}/{charge['id']}").json() == charge
    assert (
        new_charge(client, admin_header).json()["bill_number"] > (charge["bill_number"])
    )


def test_without_a_station_that_has_a_price(client, db, admin_header):  # noqa: F811
    add_station(db, price_per_kwh=None)
    assert new_charge(client, admin_header).status_code == 409


def test_only_admins_make_charges(client, db, login_as):  # noqa: F811
    add_station(db)
    bank = Bank(name="Bank A")
    db.add(bank)
    db.commit()

    for headers in ({}, STATION_KEY):
        assert new_charge(client, headers).status_code == 401
    assert new_charge(client, login_as(bank)).status_code == 403


def test_only_the_first_scan_starts_it(client, db, admin_header):  # noqa: F811
    add_station(db)
    charge = new_charge(client, admin_header).json()
    assert (charge["started_at"], charge["seconds_charging"]) == (None, None)
    url = f"{URL}/{charge['id']}"

    for headers in ({}, admin_header):
        assert client.post(f"{url}/start", headers=headers).status_code == 401
    assert client.get(url).json() == charge

    first = client.post(f"{url}/start", headers=STATION_KEY).json()
    assert 0 <= first["seconds_charging"] < 5
    again = client.post(f"{url}/start", headers=STATION_KEY).json()
    assert again["started_at"] == first["started_at"]
    assert again["seconds_charging"] > first["seconds_charging"]
    # Nothing else changes.
    same = {"started_at": None, "seconds_charging": None}
    assert again | same == charge


def test_the_station_marks_its_own_charge(client, db, admin_header):  # noqa: F811
    add_station(db)
    charge = new_charge(client, admin_header).json()
    url = f"{URL}/{charge['id']}"

    linked = client.patch(url, json={"payment_id": NOBODY}, headers=STATION_KEY).json()
    assert linked == charge | {"payment_id": NOBODY}
    # Only what is sent changes.
    paid_at = "2026-12-28T07:05:00Z"
    paid = client.patch(url, json={"paid_at": paid_at}, headers=STATION_KEY).json()
    assert paid == linked | {"paid_at": paid_at}

    for headers in ({}, admin_header):
        response = client.patch(url, json={"paid_at": None}, headers=headers)
        assert response.status_code == 401
    assert client.get(url).json() == paid


def test_unknown_charges(client):
    assert client.get(f"{URL}/{NOBODY}").status_code == 404
    response = client.patch(f"{URL}/{NOBODY}", json={}, headers=STATION_KEY)
    assert response.status_code == 404
    response = client.post(f"{URL}/{NOBODY}/start", headers=STATION_KEY)
    assert response.status_code == 404
