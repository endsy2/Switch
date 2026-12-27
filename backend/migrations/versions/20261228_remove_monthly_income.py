"""remove monthly income

Drivers don't type it anymore. The bank looks at the Grab income screenshot.
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "c81f4b7a29e6"
down_revision: str | None = "a6c40e82f5d1"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # Its rule, that it is more than 0, is deleted together with it.
    op.drop_column("loan_applications", "monthly_income")


def downgrade() -> None:
    """The deleted numbers don't come back: every old application gets 1."""
    op.add_column(
        "loan_applications",
        sa.Column("monthly_income", sa.Integer(), server_default="1", nullable=False),
    )
    op.alter_column("loan_applications", "monthly_income", server_default=None)
    op.create_check_constraint(
        op.f("ck_loan_applications_income_positive"),
        "loan_applications",
        "monthly_income > 0",
    )
