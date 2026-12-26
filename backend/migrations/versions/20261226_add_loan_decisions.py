"""add loan decisions"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "8d2f4c61ae07"
down_revision: str | None = "1b7bdee73524"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "loan_applications", sa.Column("decided_by_id", sa.Uuid(), nullable=True)
    )
    op.add_column(
        "loan_applications",
        sa.Column("decided_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column(
        "loan_applications", sa.Column("refusal_reason", sa.Text(), nullable=True)
    )
    op.create_foreign_key(
        op.f("fk_loan_applications_decided_by_id_users"),
        "loan_applications",
        "users",
        ["decided_by_id"],
        ["id"],
    )
    op.create_check_constraint(
        op.f("ck_loan_applications_decision_complete"),
        "loan_applications",
        "(status = 'waiting') = (decided_at IS NULL)"
        " AND (decided_at IS NULL) = (decided_by_id IS NULL)",
    )
    op.create_check_constraint(
        op.f("ck_loan_applications_refusal_has_reason"),
        "loan_applications",
        "(status = 'refused') = (refusal_reason IS NOT NULL)",
    )


def downgrade() -> None:
    # Dropping a column also drops the checks and links that use it.
    op.drop_column("loan_applications", "refusal_reason")
    op.drop_column("loan_applications", "decided_at")
    op.drop_column("loan_applications", "decided_by_id")
