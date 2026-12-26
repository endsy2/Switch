"""create driver documents and application documents"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "e47b0d92c6f1"
down_revision: str | None = "c3a95e1b7d42"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "driver_documents",
        sa.Column("id", sa.Uuid(), server_default=sa.text("uuidv7()"), nullable=False),
        sa.Column("driver_id", sa.Uuid(), nullable=False),
        sa.Column("kind", sa.String(length=20), nullable=False),
        sa.Column("file_name", sa.String(length=50), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("removed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "kind IN ('id_front', 'id_back', 'grab_income', 'driving_licence',"
            " 'address_proof', 'bank_statement')",
            name=op.f("ck_driver_documents_kind"),
        ),
        sa.ForeignKeyConstraint(
            ["driver_id"],
            ["drivers.id"],
            name=op.f("fk_driver_documents_driver_id_drivers"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_driver_documents")),
        sa.UniqueConstraint("file_name", name=op.f("uq_driver_documents_file_name")),
    )
    op.create_index(
        op.f("ix_driver_documents_driver_id"), "driver_documents", ["driver_id"]
    )
    op.create_index(
        "uq_driver_documents_one_photo",
        "driver_documents",
        ["driver_id", "kind"],
        unique=True,
        postgresql_where=sa.text(
            "removed_at IS NULL AND kind NOT IN ('address_proof', 'bank_statement')"
        ),
    )
    op.create_table(
        "application_documents",
        sa.Column("application_id", sa.Uuid(), nullable=False),
        sa.Column("document_id", sa.Uuid(), nullable=False),
        sa.ForeignKeyConstraint(
            ["application_id"],
            ["loan_applications.id"],
            name=op.f("fk_application_documents_application_id_loan_applications"),
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["document_id"],
            ["driver_documents.id"],
            name=op.f("fk_application_documents_document_id_driver_documents"),
        ),
        sa.PrimaryKeyConstraint(
            "application_id", "document_id", name=op.f("pk_application_documents")
        ),
    )
    op.create_index(
        op.f("ix_application_documents_document_id"),
        "application_documents",
        ["document_id"],
    )


def downgrade() -> None:
    op.drop_table("application_documents")
    op.drop_table("driver_documents")
