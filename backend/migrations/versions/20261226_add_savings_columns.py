"""add savings columns"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "5c1e7a90b3d2"
down_revision: str | None = "99d0b6d7110e"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # All three can be empty, so the cars and drivers already saved stay valid.
    op.add_column("cars", sa.Column("battery_kwh", sa.Numeric(5, 2), nullable=True))
    op.add_column("drivers", sa.Column("fuel_per_day", sa.Numeric(5, 2), nullable=True))
    op.add_column("drivers", sa.Column("km_per_day", sa.SmallInteger(), nullable=True))
    op.create_check_constraint(
        op.f("ck_cars_battery_positive"), "cars", "battery_kwh > 0"
    )
    op.create_check_constraint(
        op.f("ck_drivers_fuel_positive"), "drivers", "fuel_per_day > 0"
    )
    op.create_check_constraint(
        op.f("ck_drivers_km_positive"), "drivers", "km_per_day > 0"
    )


def downgrade() -> None:
    # Dropping a column also drops its check.
    op.drop_column("drivers", "km_per_day")
    op.drop_column("drivers", "fuel_per_day")
    op.drop_column("cars", "battery_kwh")
