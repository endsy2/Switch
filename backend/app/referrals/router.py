from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import require_admin
from app.database import get_db
from app.drivers.dependencies import CurrentDriver, EvDriver
from app.drivers.models import Driver
from app.drivers.schemas import DriverResponse
from app.referrals import service
from app.referrals.schemas import InviteCode, InvitesResponse, ReferralsResponse

Database = Annotated[Session, Depends(get_db)]

# Admins only.
router = APIRouter(
    prefix="/referrals", tags=["referrals"], dependencies=[Depends(require_admin)]
)
driver_router = APIRouter(prefix="/driver", tags=["driver"])


@router.get("")
def list_referrals(db: Database) -> ReferralsResponse:
    return service.list_referrals(db)


# The driver comes from the token, so nobody can do this for someone else.
@driver_router.post("/invite-code", response_model=DriverResponse)
def add_invite_code(body: InviteCode, driver: CurrentDriver, db: Database) -> Driver:
    """A new driver types the code of the friend who invited them."""
    try:
        return service.add_code(db, driver, body.code)
    except service.CodeNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="No driver has this code"
        ) from error
    except service.OwnCode as error:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, detail="You can't use your own code"
        ) from error
    except service.AlreadyInvited as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="You already added a code"
        ) from error
    except service.AlreadyHasEv as error:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN, detail="Codes are for drivers without an EV"
        ) from error


@driver_router.get("/invites")
def my_invites(driver: EvDriver, db: Database) -> InvitesResponse:
    return service.invites(db, driver)
