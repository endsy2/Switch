import pytest

from tests.test_cars import DOLPHIN, admin_header, car, picture, upload  # noqa: F401
from tests.test_drivers import driver, driver_header  # noqa: F401


@pytest.fixture
def as_driver(client, driver):  # noqa: F811
    return driver_header(client)


def names(client, headers):
    cars = client.get("/driver/cars", headers=headers).json()
    return [f"{item['brand']} {item['model']}" for item in cars]


def test_a_driver_sees_a_car_with_its_photo(client, admin_header, as_driver, car):  # noqa: F811
    photo = upload(client, admin_header, car, picture()).json()["photo"]
    response = client.get("/driver/cars", headers=as_driver)

    # No is_active: drivers don't need to know that hidden cars exist.
    assert response.status_code == 200
    expected = DOLPHIN | {"id": car["id"], "photo": photo, "savings": None}
    assert response.json() == [expected]
    assert client.get(f"/car-photos/{photo}").status_code == 200


def test_hidden_cars_are_not_shown(client, admin_header, as_driver, car):  # noqa: F811
    path = f"/cars/{car['id']}"

    client.patch(path, json={"is_active": False}, headers=admin_header)
    assert names(client, as_driver) == []

    client.patch(path, json={"is_active": True}, headers=admin_header)
    assert names(client, as_driver) == ["BYD Dolphin"]


def test_the_cheapest_car_comes_first(client, admin_header, as_driver, car):  # noqa: F811
    for model, price in [("Seagull", "9999.99"), ("Seal", "100000")]:
        new = DOLPHIN | {"model": model, "price": price}
        assert client.post("/cars", json=new, headers=admin_header).status_code == 201

    assert names(client, as_driver) == ["BYD Seagull", "BYD Dolphin", "BYD Seal"]


def test_each_side_only_has_its_own_list(client, admin_header, as_driver):  # noqa: F811
    assert client.get("/driver/cars", headers=admin_header).status_code == 401
    assert client.get("/cars", headers=as_driver).status_code == 401
    assert client.post("/cars", json=DOLPHIN, headers=as_driver).status_code == 401


def test_a_blocked_driver_cannot_see_cars(client, db, driver, as_driver):  # noqa: F811
    driver.is_active = False
    db.commit()

    assert client.get("/driver/cars", headers=as_driver).status_code == 401
