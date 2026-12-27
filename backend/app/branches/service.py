import uuid
from collections.abc import Sequence

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.models import Role, User
from app.banks.models import Bank
from app.banks.service import BankNotFound
from app.branches.models import BankBranch
from app.branches.schemas import BranchCreate, BranchUpdate


class BranchNotFound(Exception):
    pass


class BranchNameUsed(Exception):
    pass


def list_branches(db: Session, user: User) -> Sequence[BankBranch]:
    """Bank staff get the ones they can choose. Admins get every bank's."""
    query = select(BankBranch).order_by(func.lower(BankBranch.name))
    if user.role != Role.ADMIN:
        query = query.where(BankBranch.bank_id == user.bank_id, BankBranch.is_active)
    return db.scalars(query).all()


def get_bookable_branch(db: Session, user: User, branch_id: uuid.UUID) -> BankBranch:
    """Another bank's branch and a hidden one are treated as not existing."""
    branch = db.scalar(
        select(BankBranch).where(
            BankBranch.id == branch_id,
            BankBranch.bank_id == user.bank_id,
            BankBranch.is_active,
        )
    )
    if branch is None:
        raise BranchNotFound
    return branch


def save(db: Session, branch: BankBranch) -> BankBranch:
    try:
        db.commit()
    except IntegrityError as error:
        db.rollback()
        raise BranchNameUsed from error
    return branch


def create_branch(db: Session, details: BranchCreate) -> BankBranch:
    if db.get(Bank, details.bank_id) is None:
        raise BankNotFound
    branch = BankBranch(**details.model_dump())
    db.add(branch)
    return save(db, branch)


def update_branch(
    db: Session, branch_id: uuid.UUID, changes: BranchUpdate
) -> BankBranch:
    branch = db.get(BankBranch, branch_id)
    if branch is None:
        raise BranchNotFound
    for field, value in changes.model_dump(exclude_none=True).items():
        setattr(branch, field, value)
    # The only detail that may be emptied again.
    if "maps_url" in changes.model_fields_set:
        branch.maps_url = changes.maps_url
    return save(db, branch)
