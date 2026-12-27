import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import (
    APIRouter,
    Depends,
    Form,
    HTTPException,
    Response,
    UploadFile,
    status,
)
from sqlalchemy.orm import Session

from app.database import get_db
from app.documents import photos, service
from app.documents.models import DocumentKind, DriverDocument
from app.documents.schemas import DocumentResponse
from app.drivers.dependencies import CurrentDriver
from app.photos import InvalidPhoto

Database = Annotated[Session, Depends(get_db)]

# A driver's own documents. The driver always comes from the login.
driver_router = APIRouter(prefix="/driver/documents", tags=["driver"])


def not_found() -> HTTPException:
    return HTTPException(status.HTTP_404_NOT_FOUND, detail="Photo not found")


def send_photo(document: DriverDocument) -> Response:
    """Only call this after checking that this person may see it."""
    try:
        photo = photos.open_photo(document.file_name)
    except FileNotFoundError as error:
        raise not_found() from error
    return Response(
        photo,
        media_type="image/webp",
        # Browsers and other servers must not keep a copy.
        headers={"Cache-Control": "private, no-store"},
    )


@driver_router.get("", response_model=list[DocumentResponse])
def list_documents(driver: CurrentDriver, db: Database) -> Sequence[DriverDocument]:
    return service.list_documents(db, driver)


@driver_router.post(
    "", response_model=DocumentResponse, status_code=status.HTTP_201_CREATED
)
def add_document(
    kind: Annotated[DocumentKind, Form()],
    photo: UploadFile,
    driver: CurrentDriver,
    db: Database,
    # The photo that goes away when this one is saved.
    replaces: Annotated[uuid.UUID | None, Form()] = None,
) -> DriverDocument:
    content = photo.file.read(photos.MAX_UPLOAD_BYTES + 1)
    if len(content) > photos.MAX_UPLOAD_BYTES:
        raise HTTPException(
            status.HTTP_413_CONTENT_TOO_LARGE, detail="The photo is larger than 10 MB"
        )
    try:
        return service.add_document(db, driver, kind, content, replaces)
    except service.DocumentNotFound as error:
        raise not_found() from error
    except service.TooManyPhotos as error:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            detail=f"This document can have {service.MAX_PHOTOS[kind]} photos at most",
        ) from error
    except InvalidPhoto as error:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="The photo must be a JPEG, PNG or WebP picture",
        ) from error


@driver_router.get("/{document_id}/photo", response_class=Response)
def show_photo(document_id: uuid.UUID, driver: CurrentDriver, db: Database) -> Response:
    try:
        return send_photo(service.get_document(db, driver, document_id))
    except service.DocumentNotFound as error:
        raise not_found() from error


@driver_router.delete("/{document_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_document(
    document_id: uuid.UUID, driver: CurrentDriver, db: Database
) -> None:
    try:
        service.remove_document(db, driver, document_id)
    except service.DocumentNotFound as error:
        raise not_found() from error
