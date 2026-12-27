"""add bank branches and meetings"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "c3a81e5b7f42"
down_revision: str | None = "5f9c27d8ab13"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "bank_branches",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("bank_id", sa.Uuid(), nullable=False),
        sa.Column("name", sa.Text(), nullable=False),
        sa.Column("address", sa.Text(), nullable=False),
        sa.Column("phone", sa.Text(), nullable=False),
        sa.Column("maps_url", sa.Text(), nullable=True),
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
        sa.ForeignKeyConstraint(
            ["bank_id"], ["banks.id"], name=op.f("fk_bank_branches_bank_id_banks")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_bank_branches")),
    )
    op.create_index(
        "uq_bank_branches_bank_id_name",
        "bank_branches",
        ["bank_id", sa.literal_column("lower(name)")],
        unique=True,
    )

    op.add_column("loan_applications", sa.Column("branch_id", sa.Uuid(), nullable=True))
    op.add_column(
        "loan_applications",
        sa.Column("meeting_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_foreign_key(
        op.f("fk_loan_applications_branch_id_bank_branches"),
        "loan_applications",
        "bank_branches",
        ["branch_id"],
        ["id"],
    )
    op.create_check_constraint(
        op.f("ck_loan_applications_meeting_complete"),
        "loan_applications",
        "(branch_id IS NULL) = (meeting_at IS NULL)",
    )
    op.create_check_constraint(
        op.f("ck_loan_applications_meeting_only_if_approved"),
        "loan_applications",
        "meeting_at IS NULL OR status = 'approved'",
    )


def downgrade() -> None:
    # Dropping a column also drops the checks and links that use it.
    op.drop_column("loan_applications", "meeting_at")
    op.drop_column("loan_applications", "branch_id")
    op.drop_index("uq_bank_branches_bank_id_name", table_name="bank_branches")
    op.drop_table("bank_branches")
