import pytest

from app.banks.models import Bank
from app.branches.models import BankBranch
from tests.test_cars import admin_header  # noqa: F401
from tests.test_loan_products import login_as  # noqa: F401

MAPS = "https://maps.app.goo.gl/abc123"


@pytest.fixture
def bank(db):
    bank = Bank(name="Zebra Bank")
    db.add(bank)
    db.commit()
    return bank


@pytest.fixture
def details(bank):
    return {
        "bank_id": str(bank.id),
        "name": "Toul Kork",
        "address": "Street 315, Phnom Penh",
        "phone": "023 123 456",
        "maps_url": MAPS,
    }


def add(client, headers, details):
    return client.post("/branches", json=details, headers=headers)


def change(client, headers, branch, **changes):
    return client.patch(f"/branches/{branch['id']}", json=changes, headers=headers)


def listed(client, headers):
    return client.get("/branches", headers=headers).json()


@pytest.fixture
def branch(client, admin_header, details):  # noqa: F811
    return add(client, admin_header, details).json()


def test_the_admin_adds_a_branch(client, admin_header, bank, details):  # noqa: F811
    response = add(client, admin_header, details)

    assert response.status_code == 201
    branch = response.json()
    assert branch.pop("id")
    assert branch == details | {"phone": "+85523123456", "is_active": True}


def test_only_the_maps_link_is_optional(client, admin_header, details):  # noqa: F811
    for field in ("bank_id", "name", "address", "phone"):
        left = {name: value for name, value in details.items() if name != field}
        assert add(client, admin_header, left).status_code == 422, field

    del details["maps_url"]
    assert add(client, admin_header, details).json()["maps_url"] is None


@pytest.mark.parametrize(
    "wrong",
    [
        {"name": "  "},
        {"address": ""},
        {"phone": "hello"},
        {"maps_url": ""},
        {"maps_url": "javascript:alert(1)"},
        {"maps_url": "http://maps.app.goo.gl/abc123"},
        {"maps_url": "https://example.com/maps"},
        {"maps_url": "https://google.com.example.com/maps"},
        {"maps_url": "https://maps.app.goo.gl@example.com/"},
        {"maps_url": "https://www.google.com/search?q=maps"},
    ],
)
def test_wrong_details_are_refused(client, admin_header, details, wrong):  # noqa: F811
    assert add(client, admin_header, details | wrong).status_code == 422


@pytest.mark.parametrize(
    "url",
    [
        "https://goo.gl/maps/abc",
        "https://maps.google.com/?q=11.5,104.9",
        "https://www.google.com/maps/place/ABA/@11.5,104.9,17z",
        "https://www.google.com.kh/maps/place/ABA",
    ],
)
def test_google_maps_links_are_allowed(client, admin_header, details, url):  # noqa: F811
    assert add(client, admin_header, details | {"maps_url": url}).status_code == 201


def test_a_name_is_used_once_for_each_bank(client, db, admin_header, branch, details):  # noqa: F811
    again = details | {"name": " toul kork "}
    assert add(client, admin_header, again).status_code == 409

    other = Bank(name="Other Bank")
    db.add(other)
    db.commit()
    elsewhere = details | {"bank_id": str(other.id)}
    assert add(client, admin_header, elsewhere).status_code == 201


def test_unknown_banks_and_branches(client, admin_header, details):  # noqa: F811
    missing = "00000000-0000-0000-0000-000000000000"

    wrong_bank = details | {"bank_id": missing}
    assert add(client, admin_header, wrong_bank).status_code == 404
    assert change(client, admin_header, {"id": missing}).status_code == 404


def test_the_admin_changes_and_hides_a_branch(client, admin_header, branch):  # noqa: F811
    response = change(client, admin_header, branch, address="Street 1", is_active=False)

    assert response.status_code == 200
    changed = branch | {"address": "Street 1", "is_active": False}
    assert response.json() == changed
    # The admin still sees it, to show it again.
    assert listed(client, admin_header) == [changed]


def test_the_maps_link_can_be_emptied(client, admin_header, branch):  # noqa: F811
    # Left out: it stays.
    assert change(client, admin_header, branch, name="A").json()["maps_url"] == MAPS
    emptied = change(client, admin_header, branch, maps_url=None)
    assert emptied.json()["maps_url"] is None


def test_a_branch_cannot_move_to_another_bank(client, db, admin_header, branch):  # noqa: F811
    other = Bank(name="Other Bank")
    db.add(other)
    db.commit()

    change(client, admin_header, branch, bank_id=str(other.id))
    assert listed(client, admin_header) == [branch]


def test_staff_only_see_their_own_visible_branches(
    client,
    db,
    admin_header,  # noqa: F811
    login_as,  # noqa: F811
    bank,
    branch,
    details,
):
    add(client, admin_header, details | {"name": "Hidden"})
    hidden = db.query(BankBranch).filter_by(name="Hidden").one()
    hidden.is_active = False
    other = Bank(name="Other Bank")
    db.add(other)
    db.commit()

    assert listed(client, login_as(bank)) == [branch]
    assert listed(client, login_as(other)) == []


def test_staff_cannot_add_or_change_branches(client, login_as, bank, branch, details):  # noqa: F811
    headers = login_as(bank)

    assert add(client, headers, details | {"name": "New"}).status_code == 403
    assert change(client, headers, branch, name="New").status_code == 403
    assert listed(client, headers) == [branch]
