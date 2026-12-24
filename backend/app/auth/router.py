from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth import service
from app.auth.dependencies import CurrentSession, CurrentUser
from app.auth.models import User
from app.auth.schemas import (
    InviteAcceptRequest,
    InviteCheckRequest,
    InviteDetailsResponse,
    LoginRequest,
    LoginResponse,
    UserResponse,
)
from app.database import get_db

router = APIRouter(prefix="/auth", tags=["auth"])


def invalid_invite() -> HTTPException:
    return HTTPException(
        status.HTTP_404_NOT_FOUND,
        detail="This invite link has expired or was already used",
    )


@router.post("/login")
def login(body: LoginRequest, db: Annotated[Session, Depends(get_db)]) -> LoginResponse:
    """Public: this is how people get in."""
    try:
        token, expires_at = service.login(db, body.email, body.password)
    except service.InvalidLogin as error:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, detail="Wrong email or password"
        ) from error
    except service.TooManyAttempts as error:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many attempts. Try again in 15 minutes.",
        ) from error
    return LoginResponse(token=token, expires_at=expires_at)


@router.get("/me", response_model=UserResponse)
def me(user: CurrentUser) -> User:
    return user


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(session: CurrentSession, db: Annotated[Session, Depends(get_db)]) -> None:
    service.logout(db, session)


@router.post("/invites/check")
def check_invite(
    body: InviteCheckRequest, db: Annotated[Session, Depends(get_db)]
) -> InviteDetailsResponse:
    """Public: shows an invited person which account the link is for."""
    try:
        user = service.find_invite(db, body.token).user
    except service.InvalidInvite as error:
        raise invalid_invite() from error
    return InviteDetailsResponse(
        email=user.email, full_name=user.full_name, bank_name=user.bank.name
    )


@router.post("/invites/accept", status_code=status.HTTP_204_NO_CONTENT)
def accept_invite(
    body: InviteAcceptRequest, db: Annotated[Session, Depends(get_db)]
) -> None:
    """Public: the secret link is what proves who they are."""
    try:
        service.accept_invite(db, body.token, body.password)
    except service.InvalidInvite as error:
        raise invalid_invite() from error
