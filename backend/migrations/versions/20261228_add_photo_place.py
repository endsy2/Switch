"""add photo place"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "e27d90b5c3f8"
down_revision: str | None = "c81f4b7a29e6"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "driver_documents",
        sa.Column(
            "place", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False
        ),
    )
    # The photos that are already here stay in the same order.
    op.execute("UPDATE driver_documents SET place = id")


def downgrade() -> None:
    op.drop_column("driver_documents", "place")
