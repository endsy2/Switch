import uuid
from collections.abc import Iterator, Sequence
from contextlib import contextmanager
from datetime import date
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.auth.dependencies import require_admin
from app.auth.models import User
from app.database import get_db
from app.drivers.dependencies import CurrentDriver
from app.drivers.models import Driver
from app.tasks import service
from app.tasks.models import DriverDay, Task
from app.tasks.schemas import (
    DayDetails,
    DayResponse,
    DriverTaskResponse,
    EvDriverResponse,
    RewardResponse,
    TaskDetails,
    TaskResponse,
    TaskVisibility,
)

Database = Annotated[Session, Depends(get_db)]
Admin = Annotated[User, Depends(require_admin)]

# Every route on these two routers is for admins only.
router = APIRouter(
    prefix="/tasks", tags=["tasks"], dependencies=[Depends(require_admin)]
)
days_router = APIRouter(
    prefix="/driver-days", tags=["tasks"], dependencies=[Depends(require_admin)]
)
driver_router = APIRouter(prefix="/driver/tasks", tags=["driver"])
rewards_router = APIRouter(prefix="/driver/rewards", tags=["driver"])


@contextmanager
def explained_errors() -> Iterator[None]:
    """What the admin or driver is told when something can't be saved."""
    try:
        yield
    except service.TaskNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="Task not found"
        ) from error
    except service.DriverNotFound as error:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND, detail="No EV driver with that id"
        ) from error
    except service.TaskStarted as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="This task has already started"
        ) from error
    except service.GoalNotReached as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT, detail="This task isn't finished yet"
        ) from error
    except service.StartsInThePast as error:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, detail="A task can't start in the past"
        ) from error
    except service.DayInTheFuture as error:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, detail="That day hasn't happened yet"
        ) from error


@router.get("", response_model=list[TaskResponse])
def list_tasks(db: Database) -> Sequence[Task]:
    return service.list_tasks(db)


@router.post("", response_model=TaskResponse, status_code=status.HTTP_201_CREATED)
def create_task(body: TaskDetails, db: Database) -> Task:
    with explained_errors():
        return service.create_task(db, body)


@router.put("/{task_id}", response_model=TaskResponse)
def update_task(task_id: uuid.UUID, body: TaskDetails, db: Database) -> Task:
    with explained_errors():
        return service.update_task(db, task_id, body)


@router.put("/{task_id}/visibility", response_model=TaskResponse)
def set_visible(task_id: uuid.UUID, body: TaskVisibility, db: Database) -> Task:
    with explained_errors():
        return service.set_visible(db, task_id, body.is_visible)


@days_router.get("", response_model=list[DayResponse])
def list_days(db: Database) -> Sequence[DriverDay]:
    return service.list_days(db)


@days_router.get("/drivers", response_model=list[EvDriverResponse])
def list_ev_drivers(db: Database) -> Sequence[Driver]:
    return service.list_ev_drivers(db)


@days_router.put("/{driver_id}/{day}", response_model=DayResponse)
def save_day(
    driver_id: uuid.UUID, day: date, body: DayDetails, user: Admin, db: Database
) -> DriverDay:
    with explained_errors():
        return service.save_day(db, user, driver_id, day, body)


def require_ev(driver: CurrentDriver) -> Driver:
    if not driver.has_ev:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN, detail="Tasks are for EV drivers"
        )
    return driver


EvDriver = Annotated[Driver, Depends(require_ev)]


# The driver comes from the token, so nobody can see or claim for someone else.
@driver_router.get("")
def list_my_tasks(driver: EvDriver, db: Database) -> list[DriverTaskResponse]:
    return service.list_for_driver(db, driver)


@driver_router.post("/{task_id}/claim")
def claim(task_id: uuid.UUID, driver: EvDriver, db: Database) -> RewardResponse:
    with explained_errors():
        return service.claim(db, driver, task_id)


@rewards_router.get("")
def list_my_rewards(driver: CurrentDriver, db: Database) -> list[RewardResponse]:
    return service.list_rewards(db, driver)
