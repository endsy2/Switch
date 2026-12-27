from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.orm import Session

from app.auth.dependencies import bearer
from app.database import get_db
from app.drivers import service
from app.drivers.models import Driver, DriverSession


def get_current_driver_session(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    db: Annotated[Session, Depends(get_db)],
) -> DriverSession:
    session = service.find_session(db, credentials.credentials) if credentials else None
    if session is None:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED,
            detail="Please log in",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return session


CurrentDriverSession = Annotated[DriverSession, Depends(get_current_driver_session)]


def get_current_driver(session: CurrentDriverSession) -> Driver:
    return session.driver


CurrentDriver = Annotated[Driver, Depends(get_current_driver)]


def require_ev(driver: CurrentDriver) -> Driver:
    if not driver.has_ev:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN, detail="This is only for EV drivers"
        )
    return driver


EvDriver = Annotated[Driver, Depends(require_ev)]
