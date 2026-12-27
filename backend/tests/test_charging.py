import pytest
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.banks.models import Bank
from tests.test_cars import admin_header  # noqa: F401
from tests.test_drivers import driver, driver_header  # noqa: F401
from tests.test_loan_products import login_as  # noqa: F401

URL = "/charging-stations"
STATION = {
    "name": "Fast EV",
    "address": "Street 271, Phnom Penh",
    "latitude": 11.562108,
    "longitude": 104.916012,
    "power_kw": 60,
    "ccs2_ports": 4,
    "gbt_ports": 1,
    "type2_ports": 0,
    "price_per_kwh": "0.3400",
    "opening_hours": "Open 24 hours",
}


@pytest.fixture
def as_driver(client, driver):  # noqa: F811
    return driver_header(client)


@pytest.fixture
def station(client, admin_header):  # noqa: F811
    return client.post(URL, json=STATION, headers=admin_header).json()


def listed(client, headers, url=URL):
    return client.get(url, headers=headers).json()


def test_the_admin_adds_a_station_and_drivers_see_it(
    client,
    admin_header,  # noqa: F811
    as_driver,
):
    response = client.post(URL, json=STATION, headers=admin_header)

    assert response.status_code == 201
    added = response.json()
    assert added == STATION | {"id": added["id"], "is_active": True}
    assert listed(client, admin_header) == [added]
    # No is_active: drivers don't need to know that hidden stations exist.
    seen = {name: value for name, value in added.items() if name != "is_active"}
    assert listed(client, as_driver, "/driver/charging-stations") == [seen]


def test_only_the_price_and_hours_are_optional(client, admin_header):  # noqa: F811
    for field in ("name", "address", "latitude", "longitude", "power_kw"):
        left = {name: value for name, value in STATION.items() if name != field}
        response = client.post(URL, json=left, headers=admin_header)
        assert response.status_code == 422, field

    left = STATION | {"price_per_kwh": None, "opening_hours": None}
    assert client.post(URL, json=left, headers=admin_header).status_code == 201


@pytest.mark.parametrize(
    "wrong",
    [
        {"name": "  "},
        # Swapped, and in Bangkok.
        {"latitude": 104.916012, "longitude": 11.562108},
        {"latitude": 13.7563, "longitude": 100.5018},
        {"power_kw": 0},
        {"power_kw": 1001},
        {"ccs2_ports": -1},
        {"ccs2_ports": 0, "gbt_ports": 0, "type2_ports": 0},
        {"price_per_kwh": "0"},
        # Riel instead of dollars.
        {"price_per_kwh": "1350"},
    ],
)
def test_wrong_details_are_refused(client, admin_header, station, wrong):  # noqa: F811
    details = STATION | {"name": "New"} | wrong
    path = f"{URL}/{station['id']}"

    assert client.post(URL, json=details, headers=admin_header).status_code == 422
    assert client.put(path, json=details, headers=admin_header).status_code == 422
    assert listed(client, admin_header) == [station]


def test_the_same_station_cannot_be_added_twice(client, admin_header, station):  # noqa: F811
    again = STATION | {"name": " fast ev "}
    assert client.post(URL, json=again, headers=admin_header).status_code == 409

    # The same company, somewhere else.
    second = STATION | {"address": "Street 2"}
    added = client.post(URL, json=second, headers=admin_header)
    assert added.status_code == 201
    path = f"{URL}/{added.json()['id']}"
    assert client.put(path, json=STATION, headers=admin_header).status_code == 409


def test_the_admin_changes_a_station(client, admin_header, station):  # noqa: F811
    details = STATION | {"power_kw": 120, "gbt_ports": 0, "price_per_kwh": None}
    path = f"{URL}/{station['id']}"
    response = client.put(path, json=details, headers=admin_header)

    assert response.status_code == 200
    assert response.json() == station | details


def test_hidden_stations_are_not_shown_to_drivers(
    client,
    admin_header,  # noqa: F811
    as_driver,
    station,
):
    path = f"{URL}/{station['id']}/visibility"
    drivers = "/driver/charging-stations"

    client.put(path, json={"is_active": False}, headers=admin_header)
    assert listed(client, as_driver, drivers) == []
    assert listed(client, admin_header) == [station | {"is_active": False}]

    # Changing its details doesn't show it again.
    client.put(f"{URL}/{station['id']}", json=STATION, headers=admin_header)
    assert listed(client, as_driver, drivers) == []

    client.put(path, json={"is_active": True}, headers=admin_header)
    assert len(listed(client, as_driver, drivers)) == 1


def test_unknown_stations(client, admin_header):  # noqa: F811
    path = f"{URL}/00000000-0000-0000-0000-000000000000"
    hide = {"is_active": False}

    assert client.put(path, json=STATION, headers=admin_header).status_code == 404
    response = client.put(f"{path}/visibility", json=hide, headers=admin_header)
    assert response.status_code == 404


def test_only_admins_manage_stations(client, db, login_as, as_driver, station):  # noqa: F811
    bank = Bank(name="ABC Bank")
    db.add(bank)
    db.commit()
    path = f"{URL}/{station['id']}"

    for headers, status in [(login_as(bank), 403), (as_driver, 401)]:
        for method, address, body in [
            ("GET", URL, None),
            ("POST", URL, STATION),
            ("PUT", path, STATION),
            ("PUT", f"{path}/visibility", {"is_active": False}),
        ]:
            response = client.request(method, address, json=body, headers=headers)
            assert response.status_code == status, f"{method} {address}"


def test_the_drivers_list_is_only_for_drivers(client, admin_header):  # noqa: F811
    response = client.get("/driver/charging-stations", headers=admin_header)
    assert response.status_code == 401


@pytest.mark.parametrize(
    "change,rule",
    [
        ("latitude = 0", "in_cambodia"),
        ("ccs2_ports = 0, gbt_ports = 0", "has_ports"),
        ("price_per_kwh = 0", "price_positive"),
    ],
)
def test_the_database_refuses_wrong_stations(db, station, change, rule):
    with pytest.raises(IntegrityError, match=rule):
        db.execute(text(f"UPDATE charging_stations SET {change}"))
