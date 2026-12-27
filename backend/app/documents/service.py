import uuid
from collections import Counter
from collections.abc import Sequence
from datetime import UTC, datetime

from sqlalchemy import exists, select
from sqlalchemy.orm import Session

from app.documents.models import DocumentKind, DriverDocument
from app.documents.photos import delete_photo, save_photo
from app.drivers.models import Driver
from app.loans.models import application_documents

# The others have one photo, which is replaced by a new one.
MAX_PHOTOS = {DocumentKind.ID_CARD: 2, DocumentKind.ADDRESS_PROOF: 5}


class DocumentNotFound(Exception):
    pass


class TooManyPhotos(Exception):
    pass


def list_documents(db: Session, driver: Driver) -> Sequence[DriverDocument]:
    """What this driver has now, without the photos they removed."""
    return db.scalars(
        select(DriverDocument)
        .where(
            DriverDocument.driver_id == driver.id, DriverDocument.removed_at.is_(None)
        )
        .order_by(DriverDocument.place)
    ).all()


def has_all(documents: Sequence[DriverDocument]) -> bool:
    """An ID card needs both sides. For the others, one photo is enough."""
    photos = Counter(document.kind for document in documents)
    return photos[DocumentKind.ID_CARD] == 2 and set(photos) == set(DocumentKind)


def get_document(db: Session, driver: Driver, document_id: uuid.UUID) -> DriverDocument:
    """Someone else's photo is treated the same as one that doesn't exist."""
    document = db.scalar(
        select(DriverDocument).where(
            DriverDocument.id == document_id,
            DriverDocument.driver_id == driver.id,
            DriverDocument.removed_at.is_(None),
        )
    )
    if document is None:
        raise DocumentNotFound
    return document


def add_document(
    db: Session,
    driver: Driver,
    kind: DocumentKind,
    content: bytes,
    replaces: uuid.UUID | None = None,
) -> DriverDocument:
    """Adds a photo, or puts it in place of the photo that it replaces.

    For documents with one photo, it always replaces the old one.
    """
    lock(db, driver)
    old = [item for item in list_documents(db, driver) if item.kind == kind]
    if replaces is not None:
        old = [item for item in old if item.id == replaces]
        if not old:
            raise DocumentNotFound
    elif kind in MAX_PHOTOS:
        if len(old) >= MAX_PHOTOS[kind]:
            raise TooManyPhotos
        old = []

    document = DriverDocument(driver_id=driver.id, kind=kind)
    if old:
        document.place = old[0].place
    name = document.file_name = save_photo(content)
    try:
        unused = remove(db, old)
        db.add(document)
        db.commit()
    except Exception:
        db.rollback()
        delete_photo(name)
        raise
    delete_files(unused)
    return document


def remove_document(db: Session, driver: Driver, document_id: uuid.UUID) -> None:
    lock(db, driver)
    unused = remove(db, [get_document(db, driver, document_id)])
    db.commit()
    delete_files(unused)


def lock(db: Session, driver: Driver) -> None:
    """One change at a time for each driver, even if they tap twice."""
    db.execute(select(Driver.id).where(Driver.id == driver.id).with_for_update())


def remove(db: Session, documents: Sequence[DriverDocument]) -> list[str]:
    """Keeps the photos a bank already has, and really deletes the others.

    Returns the files to delete once this is saved in the database.
    """
    unused = []
    for document in documents:
        sent = exists().where(application_documents.c.document_id == document.id)
        if db.scalar(select(sent)):
            document.removed_at = datetime.now(UTC)
        else:
            unused.append(document.file_name)
            db.delete(document)
    # Before a new photo is added, so there are never two at the same time.
    db.flush()
    return unused


def delete_files(names: Sequence[str]) -> None:
    for name in names:
        delete_photo(name)
