"""create rewards"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "f3a95d17be42"
down_revision: str | None = "e7b2c90d4f16"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "rewards",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("driver_id", sa.Uuid(), nullable=False),
        sa.Column("task_id", sa.Uuid(), nullable=False),
        sa.Column("reward_type", sa.String(length=20), nullable=False),
        sa.Column("reward_amount", sa.Numeric(precision=5, scale=2), nullable=False),
        sa.Column("reward_max", sa.Numeric(precision=5, scale=2), nullable=True),
        sa.Column(
            "claimed_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("use_by", sa.Date(), nullable=False),
        sa.CheckConstraint(
            "reward_type IN ('percent', 'dollars')", name=op.f("ck_rewards_reward_type")
        ),
        sa.CheckConstraint(
            "reward_amount > 0", name=op.f("ck_rewards_reward_positive")
        ),
        sa.CheckConstraint(
            "(reward_type = 'percent') = (reward_max IS NOT NULL)",
            name=op.f("ck_rewards_percent_has_max"),
        ),
        sa.ForeignKeyConstraint(
            ["driver_id"], ["drivers.id"], name=op.f("fk_rewards_driver_id_drivers")
        ),
        sa.ForeignKeyConstraint(
            ["task_id"], ["tasks.id"], name=op.f("fk_rewards_task_id_tasks")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_rewards")),
        sa.UniqueConstraint(
            "driver_id", "task_id", name=op.f("uq_rewards_driver_id_task_id")
        ),
    )


def downgrade() -> None:
    op.drop_table("rewards")
