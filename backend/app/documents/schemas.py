import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict

from app.documents.models import DocumentKind


class DocumentResponse(BaseModel):
    """The file name and folder stay on the server."""

    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    kind: DocumentKind
    created_at: datetime
