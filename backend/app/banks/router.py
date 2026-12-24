import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import require_admin
from app.auth.service import EmailAlreadyUsed
from app.banks import service
from app.banks.models import Bank
from app.banks.schemas import BankCreate, BankResponse, InviteCreate, InviteResponse
from app.database import get_db

# Every route in this file is for admins only.
router = APIRouter(
    prefix="/banks", tags=["banks"], dependencies=[Depends(require_admin)]
)


@router.get("", response_model=list[BankResponse])
def list_banks(db: Annotated[Session, Depends(get_db)]) -> Sequence[Bank]:
    return service.list_banks(db)


@router.post("", response_model=BankResponse, status_code=status.HTTP_201_CREATED)
def create_bank(body: BankCreate, db: Annotated[Session, Depends(get_db)]) -> Bank:
    try:
        return service.create_bank(db, body.name)
    except service.BankNameUsed as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="A bank with that name already exists"
        ) from error


@router.post("/{bank_id}/invites", status_code=status.HTTP_201_CREATED)
def invite_user(
    bank_id: uuid.UUID, body: InviteCreate, db: Annotated[Session, Depends(get_db)]
) -> InviteResponse:
    try:
        token, expires_at = service.invite_user(
            db, bank_id, body.email, body.full_name, body.role
        )
    except service.BankNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Bank not found"
        ) from error
    except EmailAlreadyUsed as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="That email already has an account"
        ) from error
    return InviteResponse(token=token, expires_at=expires_at)
