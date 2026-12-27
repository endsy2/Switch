"""add invites"""

import secrets
from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "a6c40e82f5d1"
down_revision: str | None = "f3a95d17be42"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# Without I, L, O, 0 and 1, which look alike.
LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


def upgrade() -> None:
    op.add_column(
        "drivers", sa.Column("invite_code", sa.String(length=5), nullable=True)
    )
    op.add_column("drivers", sa.Column("invited_by_id", sa.Uuid(), nullable=True))

    # Drivers who are already here get a code too.
    connection = op.get_bind()
    ids = connection.scalars(sa.text("SELECT id FROM drivers")).all()
    codes: set[str] = set()
    while len(codes) < len(ids):
        codes.add("".join(secrets.choice(LETTERS) for _ in range(5)))
    for driver_id, code in zip(ids, codes, strict=True):
        connection.execute(
            sa.text("UPDATE drivers SET invite_code = :code WHERE id = :id"),
            {"code": code, "id": driver_id},
        )

    op.alter_column("drivers", "invite_code", nullable=False)
    op.create_unique_constraint(
        op.f("uq_drivers_invite_code"), "drivers", ["invite_code"]
    )
    op.create_check_constraint(
        op.f("ck_drivers_invite_code_valid"),
        "drivers",
        "invite_code ~ '^[A-HJKMNP-Z2-9]{5}$'",
    )
    op.create_check_constraint(
        op.f("ck_drivers_not_invited_by_themselves"), "drivers", "invited_by_id <> id"
    )
    op.create_foreign_key(
        op.f("fk_drivers_invited_by_id_drivers"),
        "drivers",
        "drivers",
        ["invited_by_id"],
        ["id"],
    )
    op.create_index(op.f("ix_drivers_invited_by_id"), "drivers", ["invited_by_id"])


def downgrade() -> None:
    # The index, constraints and link are deleted together with their columns.
    op.drop_column("drivers", "invited_by_id")
    op.drop_column("drivers", "invite_code")
