"""add has_ev to drivers, and what happened after the meeting"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "d84e1f6a20c5"
down_revision: str | None = "a5d27c94e813"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

TABLE = "loan_applications"


def change_rules(
    statuses: str, with_reason: str, without_meeting: str, old: str, new: str
) -> None:
    """Replaces the rules that depend on the status."""
    for name, rule in [
        ("status", f"status IN ({statuses})"),
        (
            "refusal_has_reason",
            f"(status IN ({with_reason})) = (refusal_reason IS NOT NULL)",
        ),
        (
            "meeting_only_if_approved",
            f"meeting_at IS NULL OR status NOT IN ({without_meeting})",
        ),
    ]:
        op.drop_constraint(op.f(f"ck_{TABLE}_{name}"), TABLE)
        op.create_check_constraint(op.f(f"ck_{TABLE}_{name}"), TABLE, rule)
    op.drop_index(old, table_name=TABLE)
    op.create_index(
        new,
        TABLE,
        ["driver_id", "loan_product_id"],
        unique=True,
        postgresql_where=sa.text(f"status NOT IN ({with_reason})"),
    )


def upgrade() -> None:
    op.add_column(
        "drivers",
        sa.Column(
            "has_ev", sa.Boolean(), server_default=sa.text("false"), nullable=False
        ),
    )
    op.add_column(TABLE, sa.Column("closed_by_id", sa.Uuid(), nullable=True))
    op.add_column(
        TABLE, sa.Column("closed_at", sa.DateTime(timezone=True), nullable=True)
    )
    op.create_foreign_key(
        op.f(f"fk_{TABLE}_closed_by_id_users"), TABLE, "users", ["closed_by_id"], ["id"]
    )
    change_rules(
        statuses="'waiting', 'approved', 'refused', 'started', 'cancelled'",
        with_reason="'refused', 'cancelled'",
        without_meeting="'waiting', 'refused'",
        old=f"uq_{TABLE}_one_not_refused",
        new=f"uq_{TABLE}_one_open",
    )
    op.create_check_constraint(
        op.f(f"ck_{TABLE}_closing_complete"),
        TABLE,
        "(status IN ('started', 'cancelled')) = (closed_at IS NOT NULL)"
        " AND (closed_at IS NULL) = (closed_by_id IS NULL)",
    )


def downgrade() -> None:
    op.drop_constraint(op.f(f"ck_{TABLE}_closing_complete"), TABLE)
    # The closest older answers. Refused ones never have a meeting.
    op.execute(f"UPDATE {TABLE} SET status = 'approved' WHERE status = 'started'")
    op.execute(
        f"UPDATE {TABLE} SET status = 'refused', branch_id = NULL, meeting_at = NULL"
        " WHERE status = 'cancelled'"
    )
    change_rules(
        statuses="'waiting', 'approved', 'refused'",
        with_reason="'refused'",
        without_meeting="'waiting', 'refused'",
        old=f"uq_{TABLE}_one_open",
        new=f"uq_{TABLE}_one_not_refused",
    )
    op.drop_column(TABLE, "closed_at")
    op.drop_column(TABLE, "closed_by_id")
    op.drop_column("drivers", "has_ev")
