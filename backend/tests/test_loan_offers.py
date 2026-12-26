from decimal import Decimal

import pytest

from app.banks.models import Bank
from app.loan_products.models import InterestType, LoanProduct
from app.loan_products.offers import monthly_payment
from tests.test_cars import DOLPHIN, admin_header  # noqa: F401
from tests.test_drivers import driver, driver_header  # noqa: F401

SEAGULL = DOLPHIN | {"model": "Seagull", "price": "12500.00"}


@pytest.fixture
def as_driver(client, driver):  # noqa: F811
    return driver_header(client)


@pytest.fixture
def seagull(client, admin_header):  # noqa: F811
    return client.post("/cars", json=SEAGULL, headers=admin_header).json()


@pytest.fixture
def add_loan(db):
    def add(bank_name, rate, interest_type, **changes):
        details = {"min_months": 12, "max_months": 60, "min_deposit_percent": 20}
        product = LoanProduct(
            bank=Bank(name=bank_name),
            name="EV Loan",
            interest_rate=Decimal(rate),
            interest_type=interest_type,
            **(details | changes),
        )
        db.add(product)
        db.commit()
        return product

    return add


@pytest.fixture
def two_loans(add_loan):
    flat = add_loan("Another Bank", "6", InterestType.FLAT)
    declining = add_loan("Zebra Bank", "9.5", InterestType.DECLINING)
    return flat, declining


def ask(client, headers, car, deposit=20, months=48):
    params = {"car_id": car["id"], "deposit_percent": deposit, "months": months}
    return client.get("/driver/loan-offers", params=params, headers=headers)


def banks(client, headers, car, **choice):
    offers = ask(client, headers, car, **choice).json()["offers"]
    return [offer["bank"] for offer in offers]


def test_declining_payments_leave_nothing_owed_at_the_end():
    loan, months = Decimal(10000), 48
    payment = monthly_payment(loan, Decimal("9.5"), months, InterestType.DECLINING)

    owed = loan
    for _ in range(months):
        interest = owed * Decimal("9.5") / 100 / 12
        owed -= payment - interest
    assert abs(owed) < Decimal("0.0001")


@pytest.mark.parametrize("interest_type", list(InterestType))
def test_a_loan_without_interest_is_just_split_up(interest_type):
    payment = monthly_payment(Decimal(1200), Decimal(0), 12, interest_type)

    assert payment == 100


def test_the_worked_example(client, as_driver, seagull, two_loans):
    flat, declining = two_loans
    response = ask(client, as_driver, seagull)

    # 6% flat costs more than 9.5% declining, so it comes second.
    assert response.status_code == 200
    assert response.json() == {
        "price": "12500.00",
        "deposit": "2500.00",
        "loan_amount": "10000.00",
        "offers": [
            {
                "loan_product_id": str(declining.id),
                "bank": "Zebra Bank",
                "name": "EV Loan",
                "interest_rate": "9.50",
                "interest_type": "declining",
                "payment_per_month": 251,
                "total_interest": 2059,
            },
            {
                "loan_product_id": str(flat.id),
                "bank": "Another Bank",
                "name": "EV Loan",
                "interest_rate": "6.00",
                "interest_type": "flat",
                "payment_per_month": 258,
                "total_interest": 2400,
            },
        ],
    }


@pytest.mark.parametrize(
    ("deposit", "months", "payment", "interest"),
    [(40, 48, 188, 1544), (20, 60, 210, 2601)],
)
def test_the_choices_change_the_payment(
    client, as_driver, seagull, two_loans, deposit, months, payment, interest
):
    cheapest = ask(client, as_driver, seagull, deposit, months).json()["offers"][0]

    assert cheapest["payment_per_month"] == payment
    assert cheapest["total_interest"] == interest


def test_only_loans_that_allow_the_choice_are_shown(
    client, as_driver, seagull, add_loan
):
    add_loan("Short", "9", InterestType.DECLINING, max_months=36)
    add_loan("Long", "9", InterestType.DECLINING, min_months=48)
    add_loan("Big Deposit", "9", InterestType.DECLINING, min_deposit_percent=30)

    assert banks(client, as_driver, seagull, months=36) == ["Short"]
    assert banks(client, as_driver, seagull, months=48) == ["Long"]
    assert banks(client, as_driver, seagull, deposit=30, months=36) == [
        "Big Deposit",
        "Short",
    ]
    assert banks(client, as_driver, seagull, deposit=10) == []


def test_hidden_loans_and_closed_banks_are_not_shown(
    client, db, as_driver, seagull, two_loans
):
    flat, declining = two_loans
    flat.is_active = False
    declining.bank.is_active = False
    db.commit()

    assert banks(client, as_driver, seagull) == []


def test_a_hidden_or_unknown_car_is_not_found(
    client,
    admin_header,  # noqa: F811
    as_driver,
    seagull,
):
    client.patch(
        f"/cars/{seagull['id']}", json={"is_active": False}, headers=admin_header
    )
    unknown = {"id": "00000000-0000-0000-0000-000000000000"}

    assert ask(client, as_driver, seagull).status_code == 404
    assert ask(client, as_driver, unknown).status_code == 404


@pytest.mark.parametrize(
    "choice",
    [
        {"deposit": -1},
        {"deposit": 100},
        {"deposit": "NaN"},
        {"months": 0},
        {"months": 121},
        {"months": "abc"},
    ],
)
def test_wrong_choices_are_refused(client, as_driver, seagull, choice):
    assert ask(client, as_driver, seagull, **choice).status_code == 422


def test_only_drivers_can_see_offers(
    client,
    admin_header,  # noqa: F811
    seagull,
):
    assert ask(client, {}, seagull).status_code == 401
    assert ask(client, admin_header, seagull).status_code == 401
