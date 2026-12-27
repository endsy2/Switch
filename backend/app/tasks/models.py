import enum
import uuid
from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Integer,
    Numeric,
    UniqueConstraint,
    Uuid,
    func,
    text,
    true,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.auth.models import User
from app.database import Base, text_enum
from app.drivers.models import Driver


class TaskType(enum.StrEnum):
    TRIPS = "trips"
    # In km.
    DISTANCE = "distance"


class RewardType(enum.StrEnum):
    # 20 means 20% off one charge.
    PERCENT = "percent"
    # 1.50 means $1.50 off one charge.
    DOLLARS = "dollars"


class Task(Base):
    """A goal every EV driver can reach. Nobody's progress is stored here."""

    __tablename__ = "tasks"
    __table_args__ = (
        CheckConstraint("goal > 0", name="goal_positive"),
        CheckConstraint("reward_amount > 0", name="reward_positive"),
        CheckConstraint(
            "reward_type != 'percent' OR reward_amount <= 100", name="percent_valid"
        ),
        # Without a limit, nobody knows what a percent off can cost.
        CheckConstraint(
            "(reward_type = 'percent') = (reward_max IS NOT NULL)",
            name="percent_has_max",
        ),
        CheckConstraint("reward_max > 0", name="max_positive"),
        CheckConstraint("ends_on >= starts_on", name="dates_valid"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    type: Mapped[TaskType] = mapped_column(text_enum(TaskType, "type"))
    # How many trips or km.
    goal: Mapped[int] = mapped_column(Integer)
    reward_type: Mapped[RewardType] = mapped_column(
        text_enum(RewardType, "reward_type")
    )
    reward_amount: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    # The most dollars a percent can take off one charge.
    reward_max: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    # The first and last day that count, in Cambodia.
    starts_on: Mapped[date] = mapped_column(Date)
    ends_on: Mapped[date] = mapped_column(Date)
    is_visible: Mapped[bool] = mapped_column(server_default=true())
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )


class DriverDay(Base):
    """What one driver drove on one day. Every task's progress comes from these."""

    __tablename__ = "driver_days"
    __table_args__ = (CheckConstraint("trips >= 0 AND km >= 0", name="not_negative"),)

    # Together they are the key, so a day can't count twice.
    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id"), primary_key=True
    )
    day: Mapped[date] = mapped_column(Date, primary_key=True)
    trips: Mapped[int] = mapped_column(Integer)
    km: Mapped[int] = mapped_column(Integer)
    # Who typed it. Empty when it comes from Grab, later.
    saved_by_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )

    driver: Mapped[Driver] = relationship()
    saved_by: Mapped[User | None] = relationship()


class Reward(Base):
    """A discount a driver claimed. Expired ones stay, so the driver can see why."""

    __tablename__ = "rewards"
    __table_args__ = (
        # Even if they tap Claim twice.
        UniqueConstraint("driver_id", "task_id", name="uq_rewards_driver_id_task_id"),
        CheckConstraint("reward_amount > 0", name="reward_positive"),
        CheckConstraint(
            "(reward_type = 'percent') = (reward_max IS NOT NULL)",
            name="percent_has_max",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid, primary_key=True, server_default=text("uuidv7()")
    )
    driver_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("drivers.id"))
    task_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("tasks.id"))
    # Copied from the task, so what the driver earned can never change.
    reward_type: Mapped[RewardType] = mapped_column(
        text_enum(RewardType, "reward_type")
    )
    reward_amount: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    reward_max: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    claimed_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    # The last day it works, in Cambodia.
    use_by: Mapped[date] = mapped_column(Date)

    task: Mapped[Task] = relationship()
