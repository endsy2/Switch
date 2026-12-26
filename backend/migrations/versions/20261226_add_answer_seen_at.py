"""add answer seen at"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "c3a95e1b7d42"
down_revision: str | None = "8d2f4c61ae07"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "loan_applications",
        sa.Column("answer_seen_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_check_constraint(
        op.f("ck_loan_applications_seen_after_decision"),
        "loan_applications",
        "answer_seen_at IS NULL OR decided_at IS NOT NULL",
    )
    # An approved loan now also stops a second application for the same loan.
    op.drop_index("uq_loan_applications_one_waiting", table_name="loan_applications")
    op.create_index(
        "uq_loan_applications_one_not_refused",
        "loan_applications",
        ["driver_id", "loan_product_id"],
        unique=True,
        postgresql_where=sa.text("status <> 'refused'"),
    )


def downgrade() -> None:
    op.drop_index(
        "uq_loan_applications_one_not_refused", table_name="loan_applications"
    )
    op.create_index(
        "uq_loan_applications_one_waiting",
        "loan_applications",
        ["driver_id", "loan_product_id"],
        unique=True,
        postgresql_where=sa.text("status = 'waiting'"),
    )
    # Dropping a column also drops the check that uses it.
    op.drop_column("loan_applications", "answer_seen_at")
