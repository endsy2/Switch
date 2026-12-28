import uuid
from datetime import date
from decimal import Decimal
from typing import Annotated, Self

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.tasks.models import RewardType, TaskType

Goal = Annotated[int, Field(ge=1, le=100_000)]
Reward = Annotated[Decimal, Field(gt=0, le=100, decimal_places=2)]


class TaskDetails(BaseModel):
    """Everything the admin types. An edit sends all of it again."""

    type: TaskType
    goal: Goal
    reward_type: RewardType
    reward_amount: Reward
    reward_max: Reward | None = None
    starts_on: date
    ends_on: date

    @model_validator(mode="after")
    def check_together(self) -> Self:
        if self.ends_on < self.starts_on:
            raise ValueError("A task can't end before it starts")
        if self.reward_type == RewardType.PERCENT:
            if self.reward_amount % 1:
                raise ValueError("The percent must be a whole number")
            if self.reward_max is None:
                raise ValueError("A percent needs a maximum")
        elif self.reward_max is not None:
            raise ValueError("Only a percent has a maximum")
        return self


class TaskVisibility(BaseModel):
    is_visible: bool


class TaskResponse(BaseModel):
    """What admins see."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    type: TaskType
    goal: int
    reward_type: RewardType
    reward_amount: Decimal
    reward_max: Decimal | None
    starts_on: date
    ends_on: date
    is_visible: bool


class DriverTaskResponse(BaseModel):
    """What a driver sees: the task, and their own progress."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    type: TaskType
    goal: int
    # Can be more than the goal.
    progress: int
    reward_type: RewardType
    reward_amount: Decimal
    reward_max: Decimal | None
    ends_on: date
    has_ended: bool
    is_claimed: bool


class RewardResponse(BaseModel):
    """A reward the driver claimed, and what they did for it."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    task_type: TaskType
    goal: int
    reward_type: RewardType
    reward_amount: Decimal
    reward_max: Decimal | None
    use_by: date
    has_expired: bool
    # The day it paid for a charge, in Cambodia. Empty until then.
    used_on: date | None


class DayDetails(BaseModel):
    # More than this in one day is a typing mistake.
    trips: Annotated[int, Field(ge=0, le=200)]
    km: Annotated[int, Field(ge=0, le=2000)]


class EvDriverResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    full_name: str
    phone: str


class SaverResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    full_name: str


class DayResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    driver: EvDriverResponse
    day: date
    trips: int
    km: int
    saved_by: SaverResponse | None
