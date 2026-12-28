"""create payments, wallets and station charges"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "b58d1e6f03a7"
down_revision: str | None = "e27d90b5c3f8"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "wallets",
        sa.Column("driver_id", sa.Uuid(), nullable=False),
        sa.Column("balance", sa.Numeric(precision=10, scale=2), nullable=False),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint("balance >= 0", name=op.f("ck_wallets_not_negative")),
        sa.ForeignKeyConstraint(
            ["driver_id"], ["drivers.id"], name=op.f("fk_wallets_driver_id_drivers")
        ),
        sa.PrimaryKeyConstraint("driver_id", name=op.f("pk_wallets")),
    )
    op.create_table(
        "station_charges",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("bill_number", sa.Integer(), sa.Identity(), nullable=False),
        sa.Column("station_id", sa.Uuid(), nullable=False),
        sa.Column("kwh", sa.Numeric(precision=6, scale=2), nullable=False),
        sa.Column("total", sa.Numeric(precision=8, scale=2), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("payment_id", sa.Uuid(), nullable=True),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "kwh > 0 AND total > 0", name=op.f("ck_station_charges_positive")
        ),
        sa.ForeignKeyConstraint(
            ["station_id"],
            ["charging_stations.id"],
            name=op.f("fk_station_charges_station_id_charging_stations"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_station_charges")),
        sa.UniqueConstraint("bill_number", name=op.f("uq_station_charges_bill_number")),
    )
    op.create_table(
        "payments",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("station_id", sa.Uuid(), nullable=False),
        sa.Column("bill_number", sa.String(length=50), nullable=False),
        sa.Column("kwh", sa.Numeric(precision=6, scale=2), nullable=False),
        sa.Column("total", sa.Numeric(precision=8, scale=2), nullable=False),
        sa.Column("driver_id", sa.Uuid(), nullable=True),
        sa.Column("reward_id", sa.Uuid(), nullable=True),
        sa.Column("discount", sa.Numeric(precision=8, scale=2), nullable=True),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint("kwh > 0 AND total > 0", name=op.f("ck_payments_positive")),
        sa.CheckConstraint(
            "discount BETWEEN 0 AND total", name=op.f("ck_payments_discount_valid")
        ),
        sa.CheckConstraint(
            "num_nonnulls(driver_id, discount, paid_at) IN (0, 3)",
            name=op.f("ck_payments_paid_together"),
        ),
        sa.CheckConstraint(
            "reward_id IS NULL OR paid_at IS NOT NULL",
            name=op.f("ck_payments_reward_only_when_paid"),
        ),
        sa.ForeignKeyConstraint(
            ["station_id"],
            ["charging_stations.id"],
            name=op.f("fk_payments_station_id_charging_stations"),
        ),
        sa.ForeignKeyConstraint(
            ["driver_id"], ["drivers.id"], name=op.f("fk_payments_driver_id_drivers")
        ),
        sa.ForeignKeyConstraint(
            ["reward_id"], ["rewards.id"], name=op.f("fk_payments_reward_id_rewards")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_payments")),
        sa.UniqueConstraint("reward_id", name=op.f("uq_payments_reward_id")),
        sa.UniqueConstraint(
            "station_id", "bill_number", name=op.f("uq_payments_station_id_bill_number")
        ),
    )


def downgrade() -> None:
    op.drop_table("payments")
    op.drop_table("station_charges")
    op.drop_table("wallets")
