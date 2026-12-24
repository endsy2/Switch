import pytest
from sqlalchemy.exc import IntegrityError

from app.auth.models import Role, User
from app.auth.service import password_hasher
from app.banks.models import Bank
from app.loan_products.models import InterestType, LoanProduct
from tests.conftest import PASSWORD
from tests.test_auth import auth_header, log_in

EV_LOAN = {
    "name": "EV Driver Loan",
    "interest_rate": "12.50",
    "interest_type": "declining",
    "min_months": 12,
    "max_months": 60,
    "min_deposit_percent": "20.00",
}
PASSWORD_HASH = password_hasher.hash(PASSWORD)


@pytest.fixture
def bank_a(db):
    bank = Bank(name="Bank A")
    db.add(bank)
    db.commit()
    return bank


@pytest.fixture
def bank_b(db):
    bank = Bank(name="Bank B")
    db.add(bank)
    db.commit()
    return bank


@pytest.fixture
def login_as(client, db):
    def login(bank, role=Role.BANK_MANAGER):
        email = f"{role}-{bank.id}@example.com"
        db.add(
            User(
                email=email,
                full_name="Bank Person",
                role=role,
                bank_id=bank.id,
                password_hash=PASSWORD_HASH,
            )
        )
        db.commit()
        return {"Authorization": f"Bearer {log_in(client, email).json()['token']}"}

    return login


@pytest.fixture
def manager_a(login_as, bank_a):
    return login_as(bank_a)


@pytest.fixture
def manager_b(login_as, bank_b):
    return login_as(bank_b)


@pytest.fixture
def product_a(client, manager_a):
    return client.post("/loan-products", json=EV_LOAN, headers=manager_a).json()


def names(client, headers):
    products = client.get("/loan-products", headers=headers).json()
    return [(product["bank"]["name"], product["name"]) for product in products]


def test_manager_adds_and_lists_loans(client, manager_a, bank_a, product_a):
    expected = EV_LOAN | {
        "id": product_a["id"],
        "bank": {"id": str(bank_a.id), "name": "Bank A"},
        "is_active": True,
    }

    assert client.get("/loan-products", headers=manager_a).json() == [expected]


def test_a_bank_never_sees_another_banks_loans(client, product_a, manager_b):
    assert names(client, manager_b) == []


def test_a_bank_cannot_change_another_banks_loan(
    client, manager_a, product_a, manager_b
):
    url = f"/loan-products/{product_a['id']}"
    response = client.patch(url, json={"interest_rate": "0"}, headers=manager_b)

    # The same answer as for a loan that doesn't exist, so it reveals nothing.
    missing = "/loan-products/00000000-0000-0000-0000-000000000000"
    not_real = client.patch(missing, json={"interest_rate": "0"}, headers=manager_b)
    assert response.status_code == not_real.status_code == 404
    assert response.json() == not_real.json()
    assert client.get("/loan-products", headers=manager_a).json() == [product_a]


def test_a_manager_cannot_choose_the_bank(
    client, manager_a, bank_a, product_a, bank_b, manager_b
):
    other_bank = {"bank_id": str(bank_b.id), "bank": {"id": str(bank_b.id)}}
    created = client.post(
        "/loan-products",
        json=EV_LOAN | {"name": "Second"} | other_bank,
        headers=manager_a,
    )
    client.patch(
        f"/loan-products/{product_a['id']}", json=other_bank, headers=manager_a
    )

    assert created.json()["bank"]["id"] == str(bank_a.id)
    assert len(names(client, manager_a)) == 2
    assert names(client, manager_b) == []


def test_staff_can_only_view(client, login_as, bank_a, product_a):
    staff = login_as(bank_a, Role.BANK_STAFF)
    url = f"/loan-products/{product_a['id']}"

    assert names(client, staff) == [("Bank A", "EV Driver Loan")]
    assert client.post("/loan-products", json=EV_LOAN, headers=staff).status_code == 403
    assert client.patch(url, json={}, headers=staff).status_code == 403


def test_admin_views_every_bank_but_changes_nothing(
    client, admin, product_a, manager_b
):
    client.post("/loan-products", json=EV_LOAN, headers=manager_b)
    admin_header = auth_header(client)
    url = f"/loan-products/{product_a['id']}"

    assert names(client, admin_header) == [
        ("Bank A", "EV Driver Loan"),
        ("Bank B", "EV Driver Loan"),
    ]
    assert (
        client.post("/loan-products", json=EV_LOAN, headers=admin_header).status_code
        == 403
    )
    assert client.patch(url, json={}, headers=admin_header).status_code == 403


def test_same_name_is_refused_within_a_bank(client, manager_a, product_a):
    same = EV_LOAN | {"name": " ev driver LOAN "}

    response = client.post("/loan-products", json=same, headers=manager_a)
    assert response.status_code == 409


def test_update_changes_only_what_is_sent(client, manager_a, product_a):
    url = f"/loan-products/{product_a['id']}"

    updated = client.patch(
        url, json={"interest_type": "flat", "is_active": False}, headers=manager_a
    )
    assert updated.json() == product_a | {"interest_type": "flat", "is_active": False}


def test_months_must_be_in_order(client, manager_a, product_a):
    url = f"/loan-products/{product_a['id']}"
    backwards = EV_LOAN | {"name": "Other", "min_months": 48, "max_months": 24}

    response = client.post("/loan-products", json=backwards, headers=manager_a)
    assert response.status_code == 422
    # Checked against the saved longest length of 60, too.
    response = client.patch(url, json={"min_months": 61}, headers=manager_a)
    assert response.status_code == 422
    assert client.get("/loan-products", headers=manager_a).json() == [product_a]


@pytest.mark.parametrize(
    "change",
    [
        {"name": " "},
        {"interest_rate": "-0.01"},
        {"interest_rate": "100.01"},
        {"interest_rate": "1.234"},
        {"interest_rate": "NaN"},
        {"interest_type": "monthly"},
        {"min_months": 0},
        {"max_months": 121},
        {"min_deposit_percent": "-1"},
        {"min_deposit_percent": "100"},
    ],
)
def test_wrong_details_are_refused(client, manager_a, change):
    response = client.post("/loan-products", json=EV_LOAN | change, headers=manager_a)

    assert response.status_code == 422


@pytest.mark.parametrize(
    "change,rule",
    [
        ({"interest_rate": 101}, "interest_rate_valid"),
        ({"min_months": 61}, "months_valid"),
        ({"min_deposit_percent": 100}, "deposit_valid"),
    ],
)
def test_database_also_refuses_wrong_details(db, bank_a, change, rule):
    details = EV_LOAN | {"interest_type": InterestType.FLAT} | change
    db.add(LoanProduct(bank_id=bank_a.id, **details))

    with pytest.raises(IntegrityError, match=rule):
        db.flush()
