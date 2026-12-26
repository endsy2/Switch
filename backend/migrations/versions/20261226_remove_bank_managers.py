"""turn bank managers into bank staff and remove the manager role"""

from collections.abc import Sequence

from alembic import op

revision: str = "5f9c27d8ab13"
down_revision: str | None = "e47b0d92c6f1"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.execute("UPDATE users SET role = 'bank_staff' WHERE role = 'bank_manager'")
    op.drop_constraint(op.f("ck_users_role"), "users", type_="check")
    op.create_check_constraint(
        op.f("ck_users_role"), "users", "role IN ('admin', 'bank_staff')"
    )


def downgrade() -> None:
    # Allows managers again. Who was one before isn't remembered.
    op.drop_constraint(op.f("ck_users_role"), "users", type_="check")
    op.create_check_constraint(
        op.f("ck_users_role"),
        "users",
        "role IN ('admin', 'bank_manager', 'bank_staff')",
    )
