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
    """Logs in as someone who works at this bank."""

    def login(bank):
        email = f"staff-{bank.id}@example.com"
        db.add(
            User(
                email=email,
                full_name="Bank Person",
                role=Role.BANK_STAFF,
                bank_id=bank.id,
                password_hash=PASSWORD_HASH,
            )
        )
        db.commit()
        return {"Authorization": f"Bearer {log_in(client, email).json()['token']}"}

    return login


@pytest.fixture
def admin_header(client, admin):
    return auth_header(client)


@pytest.fixture
def add(client, admin_header):
    """Adds a loan as the admin."""

    def add_for(bank, **changes):
        body = EV_LOAN | {"bank_id": str(bank.id)} | changes
        return client.post("/loan-products", json=body, headers=admin_header)

    return add_for


@pytest.fixture
def product_a(add, bank_a):
    return add(bank_a).json()


def names(client, headers):
    products = client.get("/loan-products", headers=headers).json()
    return [(product["bank"]["name"], product["name"]) for product in products]


def test_admin_adds_and_lists_loans(client, admin_header, bank_a, product_a):
    expected = EV_LOAN | {
        "id": product_a["id"],
        "bank": {"id": str(bank_a.id), "name": "Bank A"},
        "is_active": True,
    }

    assert client.get("/loan-products", headers=admin_header).json() == [expected]


def test_staff_only_see_their_own_banks_loans(
    client, admin_header, login_as, add, product_a, bank_a, bank_b
):
    # Two banks can use the same name for a loan.
    assert add(bank_b).status_code == 201

    loan_a, loan_b = ("Bank A", "EV Driver Loan"), ("Bank B", "EV Driver Loan")
    assert names(client, admin_header) == [loan_a, loan_b]
    assert names(client, login_as(bank_a)) == [loan_a]
    assert names(client, login_as(bank_b)) == [loan_b]


def test_only_admins_can_add_and_change_loans(
    client, admin_header, login_as, bank_a, product_a
):
    url = f"/loan-products/{product_a['id']}"
    new = EV_LOAN | {"name": "Second", "bank_id": str(bank_a.id)}

    for headers, status in [({}, 401), (login_as(bank_a), 403)]:
        response = client.post("/loan-products", json=new, headers=headers)
        assert response.status_code == status
        response = client.patch(url, json={"interest_rate": "0"}, headers=headers)
        assert response.status_code == status
    assert client.get("/loan-products", headers=admin_header).json() == [product_a]


def test_a_loan_needs_a_real_bank(client, admin_header, add, bank_a):
    unknown = "00000000-0000-0000-0000-000000000000"

    assert add(bank_a, bank_id=unknown).status_code == 404
    assert add(bank_a, bank_id=None).status_code == 422
    assert names(client, admin_header) == []


def test_a_loan_never_moves_to_another_bank(client, admin_header, product_a, bank_b):
    response = client.patch(
        f"/loan-products/{product_a['id']}",
        json={"bank_id": str(bank_b.id)},
        headers=admin_header,
    )

    assert response.json() == product_a


def test_unknown_loan(client, admin_header):
    missing = "/loan-products/00000000-0000-0000-0000-000000000000"

    assert client.patch(missing, json={}, headers=admin_header).status_code == 404


def test_same_name_is_refused_within_a_bank(add, bank_a, product_a):
    assert add(bank_a, name=" ev driver LOAN ").status_code == 409


def test_update_changes_only_what_is_sent(client, admin_header, product_a):
    url = f"/loan-products/{product_a['id']}"

    updated = client.patch(
        url, json={"interest_type": "flat", "is_active": False}, headers=admin_header
    )
    assert updated.json() == product_a | {"interest_type": "flat", "is_active": False}


def test_months_must_be_in_order(client, admin_header, add, bank_a, product_a):
    url = f"/loan-products/{product_a['id']}"

    response = add(bank_a, name="Other", min_months=48, max_months=24)
    assert response.status_code == 422
    # Checked against the saved longest length of 60, too.
    response = client.patch(url, json={"min_months": 61}, headers=admin_header)
    assert response.status_code == 422
    assert client.get("/loan-products", headers=admin_header).json() == [product_a]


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
def test_wrong_details_are_refused(add, bank_a, change):
    assert add(bank_a, **change).status_code == 422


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
