from io import BytesIO

import pytest
from PIL import Image

from app.auth.models import Role, User
from app.auth.service import password_hasher
from app.banks.models import Bank
from app.cars.photos import MAX_UPLOAD_BYTES
from app.main import app
from tests.conftest import PASSWORD
from tests.test_auth import auth_header, log_in

DOLPHIN = {
    "brand": "BYD",
    "model": "Dolphin",
    "year": 2026,
    "price": "24500.50",
    "range_km": 400,
}


@pytest.fixture
def admin_header(client, admin):
    return auth_header(client)


@pytest.fixture
def car(client, admin_header):
    return client.post("/cars", json=DOLPHIN, headers=admin_header).json()


def picture(kind="JPEG", size=(40, 30), color="red", **options):
    file = BytesIO()
    Image.new("RGB", size, color).save(file, kind, **options)
    return file.getvalue()


def upload(client, headers, car, content):
    return client.put(
        f"/cars/{car['id']}/photo",
        files={"photo": ("photo.jpg", content, "image/jpeg")},
        headers=headers,
    )


def test_admin_adds_and_lists_cars(client, admin_header, car):
    expected = DOLPHIN | {
        "id": car["id"],
        "photo": None,
        "battery_kwh": None,
        "is_active": True,
    }

    assert client.get("/cars", headers=admin_header).json() == [expected]


def test_battery_size_can_be_added_kept_and_emptied(client, admin_header, car):
    def change(details):
        url = f"/cars/{car['id']}"
        return client.patch(url, json=details, headers=admin_header).json()

    assert change({"battery_kwh": "44.9"})["battery_kwh"] == "44.90"
    # Hiding a car doesn't send the battery size, so it must stay.
    assert change({"is_active": False})["battery_kwh"] == "44.90"
    assert change({"battery_kwh": None})["battery_kwh"] is None


@pytest.mark.parametrize(
    "change",
    [
        {"price": "0"},
        {"price": "-1"},
        {"price": "10.999"},
        {"price": "100000000"},
        {"price": "NaN"},
        {"range_km": 0},
        {"range_km": 2001},
        {"battery_kwh": "0"},
        {"battery_kwh": "300.01"},
        {"battery_kwh": "30.123"},
        {"year": 1999},
        {"brand": "  "},
        {"model": None},
    ],
)
def test_wrong_details_are_refused(client, admin_header, change):
    response = client.post("/cars", json=DOLPHIN | change, headers=admin_header)

    assert response.status_code == 422


def test_same_car_cannot_be_added_twice(client, admin_header, car):
    same = DOLPHIN | {"brand": "byd", "model": " dolphin "}
    next_year = DOLPHIN | {"year": 2027}

    assert client.post("/cars", json=same, headers=admin_header).status_code == 409
    assert client.post("/cars", json=next_year, headers=admin_header).status_code == 201


def test_update_changes_only_what_is_sent(client, admin_header, car):
    url = f"/cars/{car['id']}"

    updated = client.patch(url, json={"price": "23000"}, headers=admin_header).json()
    assert updated == car | {"price": "23000.00"}
    hidden = client.patch(url, json={"is_active": False}, headers=admin_header).json()
    assert hidden == updated | {"is_active": False}
    assert (
        client.patch(url, json={"price": "0"}, headers=admin_header).status_code == 422
    )


def test_update_cannot_create_a_duplicate(client, admin_header, car):
    other = client.post(
        "/cars", json=DOLPHIN | {"year": 2025}, headers=admin_header
    ).json()

    response = client.patch(
        f"/cars/{other['id']}", json={"year": 2026}, headers=admin_header
    )
    assert response.status_code == 409


def test_unknown_car(client, admin_header):
    missing = {"id": "00000000-0000-0000-0000-000000000000"}

    url = f"/cars/{missing['id']}"
    assert client.patch(url, json={}, headers=admin_header).status_code == 404
    assert upload(client, admin_header, missing, picture()).status_code == 404


@pytest.mark.parametrize("kind", ["JPEG", "PNG", "WEBP"])
def test_photo_upload_and_view_without_login(client, admin_header, car, kind):
    name = upload(client, admin_header, car, picture(kind)).json()["photo"]

    response = client.get(f"/car-photos/{name}")
    assert response.status_code == 200
    assert response.headers["content-type"] == "image/webp"
    assert Image.open(BytesIO(response.content)).size == (40, 30)


def test_new_photo_replaces_the_old_file(client, admin_header, car, media_dir):
    old = upload(client, admin_header, car, picture()).json()["photo"]
    new = upload(client, admin_header, car, picture(color="blue")).json()["photo"]

    assert [file.name for file in (media_dir / "cars").iterdir()] == [new]
    assert client.get(f"/car-photos/{old}").status_code == 404


def test_large_photos_are_made_smaller_and_lose_hidden_details(
    client, admin_header, car
):
    exif = Image.Exif()
    exif[0x010F] = "Secret camera"
    content = picture(size=(3200, 1600), exif=exif)

    name = upload(client, admin_header, car, content).json()["photo"]
    saved = Image.open(BytesIO(client.get(f"/car-photos/{name}").content))
    assert saved.size == (1600, 800)
    assert not saved.getexif()


@pytest.mark.parametrize(
    "content",
    [b"", b"not a picture", b"<svg onload=alert(1)>", picture("GIF"), picture()[:200]],
)
def test_files_that_are_not_photos_are_refused(
    client, admin_header, car, content, media_dir
):
    assert upload(client, admin_header, car, content).status_code == 422
    assert not (media_dir / "cars").exists()


def test_photo_over_5_mb_is_refused(client, admin_header, car):
    content = picture() + b"0" * MAX_UPLOAD_BYTES

    assert upload(client, admin_header, car, content).status_code == 413


@pytest.mark.parametrize("name", ["..%2F..%2F.env", "x.webp", "0" * 32 + ".png"])
def test_photo_address_cannot_reach_other_files(client, name):
    assert client.get(f"/car-photos/{name}").status_code in (404, 422)


def test_bank_users_are_refused_on_every_car_route(client, db):
    db.add(
        User(
            email="manager@example.com",
            full_name="Manager",
            role=Role.BANK_MANAGER,
            password_hash=password_hasher.hash(PASSWORD),
            bank=Bank(name="ABC Bank"),
        )
    )
    db.commit()
    token = log_in(client, "manager@example.com").json()["token"]
    routes = [
        (method, path)
        for path, methods in app.openapi()["paths"].items()
        for method in methods
        if path.startswith("/cars")
    ]

    assert len(routes) == 4
    for method, path in routes:
        response = client.request(
            method, path, headers={"Authorization": f"Bearer {token}"}
        )
        assert response.status_code == 403, f"{method} {path}"
