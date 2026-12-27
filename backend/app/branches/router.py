import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import CurrentUser, require_admin
from app.banks.service import BankNotFound
from app.branches import service
from app.branches.models import BankBranch
from app.branches.schemas import BranchCreate, BranchResponse, BranchUpdate
from app.database import get_db

# For the portal: admins and bank staff.
router = APIRouter(prefix="/branches", tags=["branches"])

Database = Annotated[Session, Depends(get_db)]
# Bank staff can look, but only admins can add or change branches.
AdminOnly = Depends(require_admin)


def name_used() -> HTTPException:
    return HTTPException(
        status.HTTP_409_CONFLICT, detail="This bank already has a branch with that name"
    )


@router.get("", response_model=list[BranchResponse])
def list_branches(user: CurrentUser, db: Database) -> Sequence[BankBranch]:
    return service.list_branches(db, user)


@router.post(
    "",
    response_model=BranchResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[AdminOnly],
)
def create_branch(body: BranchCreate, db: Database) -> BankBranch:
    try:
        return service.create_branch(db, body)
    except BankNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Bank not found"
        ) from error
    except service.BranchNameUsed as error:
        raise name_used() from error


@router.patch("/{branch_id}", response_model=BranchResponse, dependencies=[AdminOnly])
def update_branch(branch_id: uuid.UUID, body: BranchUpdate, db: Database) -> BankBranch:
    try:
        return service.update_branch(db, branch_id, body)
    except service.BranchNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Branch not found"
        ) from error
    except service.BranchNameUsed as error:
        raise name_used() from error
