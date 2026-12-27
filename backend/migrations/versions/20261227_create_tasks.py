"""create tasks and driver days"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "e7b2c90d4f16"
down_revision: str | None = "d84e1f6a20c5"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "tasks",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("type", sa.String(length=20), nullable=False),
        sa.Column("goal", sa.Integer(), nullable=False),
        sa.Column("reward_type", sa.String(length=20), nullable=False),
        sa.Column("reward_amount", sa.Numeric(precision=5, scale=2), nullable=False),
        sa.Column("reward_max", sa.Numeric(precision=5, scale=2), nullable=True),
        sa.Column("starts_on", sa.Date(), nullable=False),
        sa.Column("ends_on", sa.Date(), nullable=False),
        sa.Column(
            "is_visible", sa.Boolean(), server_default=sa.text("true"), nullable=False
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint("type IN ('trips', 'distance')", name=op.f("ck_tasks_type")),
        sa.CheckConstraint(
            "reward_type IN ('percent', 'dollars')", name=op.f("ck_tasks_reward_type")
        ),
        sa.CheckConstraint("goal > 0", name=op.f("ck_tasks_goal_positive")),
        sa.CheckConstraint("reward_amount > 0", name=op.f("ck_tasks_reward_positive")),
        sa.CheckConstraint(
            "reward_type != 'percent' OR reward_amount <= 100",
            name=op.f("ck_tasks_percent_valid"),
        ),
        sa.CheckConstraint(
            "(reward_type = 'percent') = (reward_max IS NOT NULL)",
            name=op.f("ck_tasks_percent_has_max"),
        ),
        sa.CheckConstraint("reward_max > 0", name=op.f("ck_tasks_max_positive")),
        sa.CheckConstraint("ends_on >= starts_on", name=op.f("ck_tasks_dates_valid")),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_tasks")),
    )
    op.create_table(
        "driver_days",
        sa.Column("driver_id", sa.Uuid(), nullable=False),
        sa.Column("day", sa.Date(), nullable=False),
        sa.Column("trips", sa.Integer(), nullable=False),
        sa.Column("km", sa.Integer(), nullable=False),
        sa.Column("saved_by_id", sa.Uuid(), nullable=True),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "trips >= 0 AND km >= 0", name=op.f("ck_driver_days_not_negative")
        ),
        sa.ForeignKeyConstraint(
            ["driver_id"], ["drivers.id"], name=op.f("fk_driver_days_driver_id_drivers")
        ),
        sa.ForeignKeyConstraint(
            ["saved_by_id"], ["users.id"], name=op.f("fk_driver_days_saved_by_id_users")
        ),
        sa.PrimaryKeyConstraint("driver_id", "day", name=op.f("pk_driver_days")),
    )


def downgrade() -> None:
    op.drop_table("driver_days")
    op.drop_table("tasks")
