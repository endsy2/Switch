import uuid
from collections.abc import Sequence
from datetime import date, datetime, timedelta, timezone

from sqlalchemy import ColumnElement, Select, and_, case, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session, joinedload

from app.auth.models import User
from app.drivers.models import Driver
from app.payments.models import Payment
from app.tasks.models import DriverDay, Reward, Task, TaskType
from app.tasks.schemas import (
    DayDetails,
    DriverTaskResponse,
    RewardResponse,
    TaskDetails,
)

# Cambodia is always 7 hours ahead of UTC.
CAMBODIA = timezone(timedelta(hours=7))
# Drivers still see a task this long after its last day, and can claim its reward,
# because the numbers for that day can come late.
SHOWN_AFTER_END = timedelta(days=7)
# How long a reward works after it is claimed.
TIME_TO_USE = timedelta(days=30)
# How many typed days the admin sees.
LATEST_DAYS = 50


class TaskNotFound(Exception):
    pass


class TaskStarted(Exception):
    pass


class StartsInThePast(Exception):
    pass


class DriverNotFound(Exception):
    pass


class DayInTheFuture(Exception):
    pass


class GoalNotReached(Exception):
    pass


def today() -> date:
    return datetime.now(CAMBODIA).date()


def list_tasks(db: Session) -> Sequence[Task]:
    return db.scalars(
        select(Task).order_by(Task.starts_on.desc(), Task.id.desc())
    ).all()


def get_task(db: Session, task_id: uuid.UUID) -> Task:
    task = db.get(Task, task_id)
    if task is None:
        raise TaskNotFound
    return task


def create_task(db: Session, details: TaskDetails) -> Task:
    if details.starts_on < today():
        raise StartsInThePast
    task = Task(**details.model_dump())
    db.add(task)
    db.commit()
    return task


def update_task(db: Session, task_id: uuid.UUID, details: TaskDetails) -> Task:
    """Only before it starts: drivers are working for this goal and reward."""
    task = get_task(db, task_id)
    if task.starts_on <= today():
        raise TaskStarted
    if details.starts_on < today():
        raise StartsInThePast
    for field, value in details.model_dump().items():
        setattr(task, field, value)
    db.commit()
    return task


def set_visible(db: Session, task_id: uuid.UUID, is_visible: bool) -> Task:
    task = get_task(db, task_id)
    task.is_visible = is_visible
    db.commit()
    return task


def list_ev_drivers(db: Session) -> Sequence[Driver]:
    return db.scalars(
        select(Driver)
        .where(Driver.has_ev, Driver.is_active)
        .order_by(func.lower(Driver.full_name), Driver.phone)
    ).all()


def list_days(db: Session) -> Sequence[DriverDay]:
    return db.scalars(
        select(DriverDay)
        .options(joinedload(DriverDay.driver), joinedload(DriverDay.saved_by))
        .order_by(DriverDay.day.desc(), DriverDay.updated_at.desc())
        .limit(LATEST_DAYS)
    ).all()


def save_day(
    db: Session, user: User, driver_id: uuid.UUID, day: date, details: DayDetails
) -> DriverDay:
    """Adds the day, or replaces it if it was already typed."""
    if day > today():
        raise DayInTheFuture
    driver = db.get(Driver, driver_id)
    if driver is None or not driver.has_ev:
        raise DriverNotFound
    values = {**details.model_dump(), "saved_by_id": user.id, "updated_at": func.now()}
    saved = db.scalars(
        insert(DriverDay)
        .values(driver_id=driver_id, day=day, **values)
        .on_conflict_do_update(
            index_elements=[DriverDay.driver_id, DriverDay.day], set_=values
        )
        .returning(DriverDay),
        execution_options={"populate_existing": True},
    ).one()
    db.commit()
    return saved


def tasks_with_progress(driver: Driver, now: date) -> Select[tuple[Task, int]]:
    """The tasks a driver sees and can claim. Their days are added up every time."""
    amount = case((Task.type == TaskType.TRIPS, DriverDay.trips), else_=DriverDay.km)
    return (
        select(Task, func.coalesce(func.sum(amount), 0))
        .outerjoin(
            DriverDay,
            and_(
                DriverDay.driver_id == driver.id,
                DriverDay.day.between(Task.starts_on, Task.ends_on),
            ),
        )
        .where(
            Task.is_visible,
            Task.starts_on <= now,
            Task.ends_on >= now - SHOWN_AFTER_END,
        )
        .group_by(Task.id)
        .order_by(Task.ends_on < now, Task.ends_on, Task.id)
    )


def list_for_driver(db: Session, driver: Driver) -> list[DriverTaskResponse]:
    now = today()
    rows = db.execute(tasks_with_progress(driver, now)).all()
    claimed = set(
        db.scalars(select(Reward.task_id).where(Reward.driver_id == driver.id))
    )
    return [
        DriverTaskResponse(
            id=task.id,
            type=task.type,
            goal=task.goal,
            progress=progress,
            reward_type=task.reward_type,
            reward_amount=task.reward_amount,
            reward_max=task.reward_max,
            ends_on=task.ends_on,
            has_ended=task.ends_on < now,
            is_claimed=task.id in claimed,
        )
        for task, progress in rows
    ]


def claim(db: Session, driver: Driver, task_id: uuid.UUID) -> RewardResponse:
    """Checks the goal again, because the app can't be trusted. Claiming twice gives
    the same reward back.
    """
    now = today()
    row = db.execute(
        tasks_with_progress(driver, now).where(Task.id == task_id)
    ).one_or_none()
    if row is None:
        raise TaskNotFound
    task, progress = row
    mine = (Reward.driver_id == driver.id, Reward.task_id == task.id)
    if progress < task.goal and not db.scalar(select(Reward.id).where(*mine)):
        raise GoalNotReached
    db.execute(
        insert(Reward)
        .values(
            driver_id=driver.id,
            task_id=task.id,
            reward_type=task.reward_type,
            reward_amount=task.reward_amount,
            reward_max=task.reward_max,
            use_by=now + TIME_TO_USE,
        )
        .on_conflict_do_nothing(index_elements=[Reward.driver_id, Reward.task_id])
    )
    db.commit()
    return next(
        reward for reward in list_rewards(db, driver, Reward.task_id == task.id)
    )


def list_rewards(
    db: Session, driver: Driver, *only: ColumnElement[bool]
) -> list[RewardResponse]:
    """This driver's own rewards: the ones that still work first, then the newest."""
    now = today()
    rows = db.execute(
        select(Reward, Payment.paid_at)
        .outerjoin(Payment, Payment.reward_id == Reward.id)
        .where(Reward.driver_id == driver.id, *only)
        .options(joinedload(Reward.task))
        .order_by(or_(Reward.use_by < now, Payment.id.is_not(None)), Reward.id.desc())
    )
    return [describe(reward, paid_at, now) for reward, paid_at in rows]


def describe(reward: Reward, paid_at: datetime | None, now: date) -> RewardResponse:
    return RewardResponse(
        id=reward.id,
        task_type=reward.task.type,
        goal=reward.task.goal,
        reward_type=reward.reward_type,
        reward_amount=reward.reward_amount,
        reward_max=reward.reward_max,
        use_by=reward.use_by,
        has_expired=reward.use_by < now,
        used_on=paid_at.astimezone(CAMBODIA).date() if paid_at else None,
    )
