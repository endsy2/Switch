from sqlalchemy import exists, func, select
from sqlalchemy.orm import Session, aliased

from app.drivers.models import Driver
from app.loans.models import ApplicationStatus, LoanApplication
from app.referrals.schemas import (
    InvitesResponse,
    PersonResponse,
    ReferralResponse,
    ReferralsResponse,
)

# US dollars for each friend who gets an EV loan. We give it by hand.
DOLLARS_PER_FRIEND = 50


class CodeNotFound(Exception):
    pass


class OwnCode(Exception):
    pass


class AlreadyInvited(Exception):
    pass


class AlreadyHasEv(Exception):
    pass


def add_code(db: Session, driver: Driver, code: str) -> Driver:
    """Remembers who invited this driver. It can never change after that."""
    # Two codes sent at the same moment wait for each other here.
    db.refresh(driver, with_for_update=True)
    if driver.has_ev:
        raise AlreadyHasEv
    if driver.invited_by_id:
        raise AlreadyInvited

    code = code.upper()
    if code == driver.invite_code:
        raise OwnCode
    # Only drivers with an EV can share a code.
    friend = db.scalar(
        select(Driver).where(
            Driver.invite_code == code, Driver.has_ev, Driver.is_active
        )
    )
    if friend is None:
        raise CodeNotFound
    driver.invited_by = friend
    db.commit()
    return driver


def invites(db: Session, driver: Driver) -> InvitesResponse:
    # A friend with 2 loans still counts once.
    has_loan = exists().where(
        LoanApplication.driver_id == Driver.id,
        LoanApplication.status == ApplicationStatus.STARTED,
    )
    used_code, got_loan = db.execute(
        select(func.count(), func.count().filter(has_loan)).where(
            Driver.invited_by_id == driver.id
        )
    ).one()
    return InvitesResponse(
        code=driver.invite_code,
        dollars_per_friend=DOLLARS_PER_FRIEND,
        used_code=used_code,
        got_loan=got_loan,
    )


def list_referrals(db: Session) -> ReferralsResponse:
    """Every invited friend with a loan, newest first."""
    friend = aliased(Driver)
    # A friend with 2 loans is still one row, with their first loan.
    started_at = func.min(LoanApplication.closed_at)
    rows = db.execute(
        select(Driver, friend, started_at)
        .join(friend, friend.invited_by_id == Driver.id)
        .join(LoanApplication, LoanApplication.driver_id == friend.id)
        .where(LoanApplication.status == ApplicationStatus.STARTED)
        .group_by(Driver.id, friend.id)
        .order_by(started_at.desc(), friend.id)
    )
    return ReferralsResponse(
        dollars_per_friend=DOLLARS_PER_FRIEND,
        referrals=[
            ReferralResponse(
                driver=PersonResponse.model_validate(driver),
                friend=PersonResponse.model_validate(invited),
                loan_started_at=started,
            )
            for driver, invited, started in rows
        ],
    )
