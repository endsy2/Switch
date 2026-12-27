"""create charging stations"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "91d6b2f0ac38"
down_revision: str | None = "c3a81e5b7f42"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "charging_stations",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("name", sa.Text(), nullable=False),
        sa.Column("address", sa.Text(), nullable=False),
        sa.Column("latitude", sa.Double(), nullable=False),
        sa.Column("longitude", sa.Double(), nullable=False),
        sa.Column("power_kw", sa.SmallInteger(), nullable=False),
        sa.Column("ccs2_ports", sa.SmallInteger(), nullable=False),
        sa.Column("gbt_ports", sa.SmallInteger(), nullable=False),
        sa.Column("type2_ports", sa.SmallInteger(), nullable=False),
        sa.Column("price_per_kwh", sa.Numeric(precision=6, scale=4), nullable=True),
        sa.Column("opening_hours", sa.Text(), nullable=True),
        sa.Column(
            "is_active", sa.Boolean(), server_default=sa.text("true"), nullable=False
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "latitude BETWEEN 9.5 AND 15 AND longitude BETWEEN 102 AND 108",
            name=op.f("ck_charging_stations_in_cambodia"),
        ),
        sa.CheckConstraint(
            "power_kw > 0", name=op.f("ck_charging_stations_power_positive")
        ),
        sa.CheckConstraint(
            "price_per_kwh > 0", name=op.f("ck_charging_stations_price_positive")
        ),
        sa.CheckConstraint(
            "ccs2_ports >= 0 AND gbt_ports >= 0 AND type2_ports >= 0"
            " AND ccs2_ports + gbt_ports + type2_ports > 0",
            name=op.f("ck_charging_stations_has_ports"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_charging_stations")),
    )
    op.create_index(
        "uq_charging_stations_name_address",
        "charging_stations",
        [sa.literal_column("lower(name)"), sa.literal_column("lower(address)")],
        unique=True,
    )


def downgrade() -> None:
    op.drop_index("uq_charging_stations_name_address", table_name="charging_stations")
    op.drop_table("charging_stations")
