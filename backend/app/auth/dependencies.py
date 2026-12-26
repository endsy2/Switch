from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.auth import service
from app.auth.models import Role, User, UserSession
from app.database import get_db

bearer = HTTPBearer(auto_error=False)


def get_current_session(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    db: Annotated[Session, Depends(get_db)],
) -> UserSession:
    session = service.find_session(db, credentials.credentials) if credentials else None
    if session is None:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED,
            detail="Please log in",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return session


CurrentSession = Annotated[UserSession, Depends(get_current_session)]


def get_current_user(session: CurrentSession) -> User:
    return session.user


CurrentUser = Annotated[User, Depends(get_current_user)]


def require_admin(user: CurrentUser) -> User:
    if user.role != Role.ADMIN:
        raise HTTPException(status.HTTP_403_FORBIDDEN, detail="Admins only")
    return user


def require_bank_user(user: CurrentUser) -> User:
    """Bank managers and bank staff."""
    if user.role not in (Role.BANK_MANAGER, Role.BANK_STAFF):
        raise HTTPException(status.HTTP_403_FORBIDDEN, detail="Bank users only")
    return user


def require_bank_manager(user: CurrentUser) -> User:
    if user.role != Role.BANK_MANAGER:
        raise HTTPException(status.HTTP_403_FORBIDDEN, detail="Bank managers only")
    return user
