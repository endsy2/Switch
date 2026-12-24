import uuid
from collections.abc import Sequence

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.models import Role, User
from app.banks.models import Bank
from app.loan_products.models import LoanProduct
from app.loan_products.schemas import LoanProductCreate, LoanProductUpdate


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
