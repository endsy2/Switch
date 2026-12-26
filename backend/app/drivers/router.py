from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.service import InvalidLogin, TooManyAttempts
from app.database import get_db
from app.drivers import service
from app.drivers.dependencies import CurrentDriver, CurrentDriverSession
from app.drivers.models import Driver
from app.drivers.schemas import (
    DriverLoginRequest,
    DriverLoginResponse,
    DriverResponse,
    DriverUpdate,
)

Database = Annotated[Session, Depends(get_db)]

router = APIRouter(prefix="/driver", tags=["driver"])


@router.post("/login")
def login(body: DriverLoginRequest, db: Database) -> DriverLoginResponse:
    """Public: this is how drivers get in."""
    try:
        token, expires_at = service.login(db, body.phone, body.password)
    except InvalidLogin as error:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, detail="Wrong phone number or password"
        ) from error
    except TooManyAttempts as error:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many attempts. Try again in 15 minutes.",
        ) from error
    return DriverLoginResponse(token=token, expires_at=expires_at)


@router.get("/me", response_model=DriverResponse)
def me(driver: CurrentDriver) -> Driver:
    return driver


@router.patch("/me", response_model=DriverResponse)
def update_me(body: DriverUpdate, driver: CurrentDriver, db: Database) -> Driver:
    """The driver comes from the token, so nobody can change someone else's."""
    return service.update_driver(db, driver, body)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(session: CurrentDriverSession, db: Database) -> None:
    service.logout(db, session)
