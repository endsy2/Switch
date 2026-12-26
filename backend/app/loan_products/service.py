import uuid
from collections.abc import Sequence
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.models import Role, User
from app.banks.models import Bank
from app.cars.service import get_visible_car
from app.loan_products.models import LoanProduct
from app.loan_products.offers import monthly_payment
from app.loan_products.schemas import (
    LoanOffer,
    LoanOffersResponse,
    LoanProductCreate,
    LoanProductUpdate,
)


class LoanProductNotFound(Exception):
    pass


class NameAlreadyUsed(Exception):
    pass


class InvalidMonths(Exception):
    pass


def list_products(db: Session, user: User) -> Sequence[LoanProduct]:
    """Bank users get their own bank's loans. Admins get every bank's."""
    query = (
        select(LoanProduct)
        .join(Bank, LoanProduct.bank_id == Bank.id)
        .order_by(func.lower(Bank.name), func.lower(LoanProduct.name))
    )
    if user.role != Role.ADMIN:
        query = query.where(LoanProduct.bank_id == user.bank_id)
    return db.scalars(query).all()


def list_offers(
    db: Session, car_id: uuid.UUID, deposit_percent: Decimal, months: int
) -> LoanOffersResponse:
    """Every bank's loan that allows this deposit and length, cheapest first."""
    car = get_visible_car(db, car_id)
    deposit = (car.price * deposit_percent / 100).quantize(Decimal("0.01"))
    loan = car.price - deposit

    products = db.scalars(
        select(LoanProduct)
        .join(Bank, LoanProduct.bank_id == Bank.id)
        .where(
            LoanProduct.is_active,
            Bank.is_active,
            LoanProduct.min_months <= months,
            LoanProduct.max_months >= months,
            LoanProduct.min_deposit_percent <= deposit_percent,
        )
        .order_by(func.lower(Bank.name), func.lower(LoanProduct.name))
    )
    payments = [
        (
            monthly_payment(loan, product.interest_rate, months, product.interest_type),
            product,
        )
        for product in products
    ]
    # Sorted by the exact payment, before rounding. Equal ones stay in name order.
    payments.sort(key=lambda pair: pair[0])

    return LoanOffersResponse(
        deposit=deposit,
        loan_amount=loan,
        offers=[
            LoanOffer(
                bank=product.bank.name,
                name=product.name,
                interest_rate=product.interest_rate,
                interest_type=product.interest_type,
                payment_per_month=round(payment),
                total_interest=round(payment * months - loan),
            )
            for payment, product in payments
        ],
    )


def save(db: Session, product: LoanProduct) -> LoanProduct:
    if product.min_months > product.max_months:
        db.rollback()
        raise InvalidMonths
    try:
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise NameAlreadyUsed from error
    return product


def create_product(
    db: Session, manager: User, details: LoanProductCreate
) -> LoanProduct:
    product = LoanProduct(bank_id=manager.bank_id, **details.model_dump())
    db.add(product)
    return save(db, product)


def update_product(
    db: Session, manager: User, product_id: uuid.UUID, changes: LoanProductUpdate
) -> LoanProduct:
    # Another bank's loan is treated the same as one that doesn't exist.
    product = db.scalar(
        select(LoanProduct).where(
            LoanProduct.id == product_id, LoanProduct.bank_id == manager.bank_id
        )
    )
    if product is None:
        raise LoanProductNotFound
    for field, value in changes.model_dump(exclude_none=True).items():
        setattr(product, field, value)
    return save(db, product)
