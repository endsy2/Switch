"""one id card document, and no bank statement

The bank statements' files stay in the folder: a migration can't reach them.
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "a5d27c94e813"
down_revision: str | None = "91d6b2f0ac38"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def set_rules(kinds: str, several_photos: str) -> None:
    op.create_check_constraint(
        op.f("ck_driver_documents_kind"), "driver_documents", f"kind IN ({kinds})"
    )
    op.create_index(
        "uq_driver_documents_one_photo",
        "driver_documents",
        ["driver_id", "kind"],
        unique=True,
        postgresql_where=sa.text(
            f"removed_at IS NULL AND kind NOT IN ({several_photos})"
        ),
    )


def drop_rules() -> None:
    op.drop_index("uq_driver_documents_one_photo", table_name="driver_documents")
    op.drop_constraint(op.f("ck_driver_documents_kind"), "driver_documents")


def upgrade() -> None:
    drop_rules()
    op.execute(
        "DELETE FROM application_documents USING driver_documents"
        " WHERE driver_documents.id = document_id AND kind = 'bank_statement'"
    )
    op.execute("DELETE FROM driver_documents WHERE kind = 'bank_statement'")
    op.execute(
        "UPDATE driver_documents SET kind = 'id_card'"
        " WHERE kind IN ('id_front', 'id_back')"
    )
    set_rules(
        "'id_card', 'grab_income', 'driving_licence', 'address_proof'",
        "'id_card', 'address_proof'",
    )


def downgrade() -> None:
    """The deleted bank statements don't come back."""
    drop_rules()
    # The first photo becomes the front, and the second one the back.
    op.execute(
        "UPDATE driver_documents SET kind = CASE WHEN EXISTS ("
        "  SELECT FROM driver_documents AS first"
        "  WHERE first.driver_id = driver_documents.driver_id"
        "  AND first.kind = 'id_card' AND first.removed_at IS NULL"
        "  AND first.id < driver_documents.id"
        " ) THEN 'id_back' ELSE 'id_front' END"
        " WHERE kind = 'id_card'"
    )
    set_rules(
        "'id_front', 'id_back', 'grab_income', 'driving_licence',"
        " 'address_proof', 'bank_statement'",
        "'address_proof', 'bank_statement'",
    )
