from datetime import UTC, datetime
from io import BytesIO

import pytest
from cryptography.fernet import Fernet, InvalidToken
from PIL import Image, UnidentifiedImageError
from sqlalchemy import delete, func, select, text
from sqlalchemy.exc import IntegrityError

from app.documents import photos
from app.documents.models import DocumentKind, DriverDocument
from app.documents.photos import MAX_UPLOAD_BYTES
from app.loans.models import LoanApplication, application_documents
from tests.test_cars import admin_header, picture  # noqa: F401
from tests.test_drivers import driver  # noqa: F401
from tests.test_loan_applications import (  # noqa: F401
    ALL_PHOTOS,
    as_other_driver,
    details,
    loan,
    send,
)
from tests.test_loan_offers import add_loan, as_driver, seagull  # noqa: F401
from tests.test_loan_products import login_as  # noqa: F401


@pytest.fixture
def add_document(db, driver):  # noqa: F811
    def add(kind, file_name, **changes):
        document = DriverDocument(
            driver_id=driver.id, kind=kind, file_name=file_name, **changes
        )
        db.add(document)
        db.flush()
        return document

    return add


def test_only_one_photo_for_a_driving_licence(add_document):
    add_document(DocumentKind.DRIVING_LICENCE, "a.jpg")
    add_document(DocumentKind.GRAB_INCOME, "b.jpg")

    with pytest.raises(IntegrityError):
        add_document(DocumentKind.DRIVING_LICENCE, "c.jpg")


def test_a_removed_photo_makes_room_for_a_new_one(add_document):
    add_document(DocumentKind.DRIVING_LICENCE, "a.jpg", removed_at=datetime.now(UTC))
    add_document(DocumentKind.DRIVING_LICENCE, "b.jpg", removed_at=datetime.now(UTC))
    add_document(DocumentKind.DRIVING_LICENCE, "c.jpg")


@pytest.mark.parametrize("kind", [DocumentKind.ID_CARD, DocumentKind.ADDRESS_PROOF])
def test_a_document_with_several_photos(add_document, kind):
    add_document(kind, "photo-1.jpg")
    add_document(kind, "photo-2.jpg")


def test_unknown_documents_are_refused(db, add_document):
    add_document(DocumentKind.DRIVING_LICENCE, "a.jpg")

    with pytest.raises(IntegrityError):
        db.execute(text("UPDATE driver_documents SET kind = 'selfie'"))


@pytest.fixture
def sent(client, db, as_driver, details, add_document):  # noqa: F811
    """An application, and the 5 photos that were sent with it."""
    documents = [
        add_document(kind, f"{number}.jpg") for number, kind in enumerate(ALL_PHOTOS)
    ]
    assert send(client, as_driver, details).status_code == 201
    return db.scalars(select(LoanApplication)).one(), documents


def test_an_application_only_has_the_photos_that_were_sent(db, sent, add_document):
    application, documents = sent
    add_document(DocumentKind.ADDRESS_PROOF, "added-later.jpg")
    db.expire_all()

    assert set(application.documents) == set(documents)


def test_a_photo_that_a_bank_has_cannot_be_deleted(db, sent):
    _, [document, *_] = sent

    with pytest.raises(IntegrityError):
        db.execute(delete(DriverDocument).where(DriverDocument.id == document.id))


URL = "/driver/documents"


def upload(client, headers, kind="driving_licence", content=None, **more):
    return client.post(
        URL,
        data={"kind": kind, **more},
        files={"photo": ("photo.jpg", content or picture(), "image/jpeg")},
        headers=headers,
    )


def photo_of(client, headers, document):
    return client.get(f"{URL}/{document['id']}/photo", headers=headers)


def files(private_dir):
    return {file.name for file in (private_dir / "documents").iterdir()}


def test_a_driver_adds_and_opens_a_photo(client, db, driver, as_driver, private_dir):  # noqa: F811
    response = upload(client, as_driver)
    assert response.status_code == 201
    document = response.json()
    # Nothing about where the file is.
    assert set(document) == {"id", "kind", "created_at"}
    assert client.get(URL, headers=as_driver).json() == [document]

    saved = db.scalars(select(DriverDocument)).one()
    assert (saved.driver_id, saved.kind) == (driver.id, "driving_licence")
    assert files(private_dir) == {saved.file_name}

    photo = photo_of(client, as_driver, document)
    assert photo.status_code == 200
    assert photo.headers["content-type"] == "image/webp"
    assert photo.headers["cache-control"] == "private, no-store"
    assert Image.open(BytesIO(photo.content)).size == (40, 30)


def test_the_saved_file_is_locked(client, as_driver, private_dir):  # noqa: F811
    document = upload(client, as_driver).json()
    [file] = (private_dir / "documents").iterdir()

    # Someone who copies the file can't open it as a picture.
    with pytest.raises(UnidentifiedImageError):
        Image.open(file)
    assert file.read_bytes() != photo_of(client, as_driver, document).content


def test_a_wrong_key_does_not_open_a_photo(client, as_driver, private_dir, monkeypatch):  # noqa: F811
    upload(client, as_driver)
    [name] = files(private_dir)
    monkeypatch.setattr(photos, "fernet", Fernet(Fernet.generate_key()))

    with pytest.raises(InvalidToken):
        photos.open_photo(name)


def test_a_changed_file_does_not_open(client, as_driver, private_dir):  # noqa: F811
    upload(client, as_driver)
    [file] = (private_dir / "documents").iterdir()
    locked = bytearray(file.read_bytes())
    middle = len(locked) // 2
    locked[middle] = ord("A") if locked[middle] != ord("A") else ord("B")
    file.write_bytes(locked)

    with pytest.raises(InvalidToken):
        photos.open_photo(file.name)


def test_a_missing_file_is_not_found(client, as_driver, private_dir):  # noqa: F811
    document = upload(client, as_driver).json()
    [file] = (private_dir / "documents").iterdir()
    file.unlink()

    assert photo_of(client, as_driver, document).status_code == 404


def test_only_the_backend_account_can_open_the_folder(client, as_driver, private_dir):  # noqa: F811
    upload(client, as_driver)

    for folder in (private_dir, private_dir / "documents"):
        assert folder.stat().st_mode & 0o777 == 0o700


def test_nobody_else_can_open_change_or_see_it(
    client,
    db,
    as_driver,  # noqa: F811
    as_other_driver,  # noqa: F811
    admin_header,  # noqa: F811
    login_as,  # noqa: F811
    loan,  # noqa: F811
):
    document = upload(client, as_driver).json()
    address = f"{URL}/{document['id']}"

    for headers in ({}, admin_header, login_as(loan.bank)):
        assert client.get(URL, headers=headers).status_code == 401
        assert upload(client, headers).status_code == 401
        assert photo_of(client, headers, document).status_code == 401
        assert client.delete(address, headers=headers).status_code == 401

    assert client.get(URL, headers=as_other_driver).json() == []
    assert photo_of(client, as_other_driver, document).status_code == 404
    assert client.delete(address, headers=as_other_driver).status_code == 404

    # The public address for car photos can't reach it.
    name = db.scalar(select(DriverDocument.file_name))
    assert client.get(f"/car-photos/{name}").status_code == 404
    assert photo_of(client, as_driver, document).status_code == 200


def test_a_new_photo_replaces_the_old_one(client, as_driver, private_dir):  # noqa: F811
    old = upload(client, as_driver).json()
    other = upload(client, as_driver, "grab_income").json()
    new = upload(client, as_driver).json()

    assert client.get(URL, headers=as_driver).json() == [new, other]
    assert photo_of(client, as_driver, old).status_code == 404
    # It was never sent to a bank, so the file is gone too.
    assert len(files(private_dir)) == 2


@pytest.mark.parametrize(
    ("kind", "photos"), [("id_card", 2), ("address_proof", 5), ("grab_income", 1)]
)
def test_one_photo_can_be_replaced(client, as_driver, private_dir, kind, photos):  # noqa: F811
    old, *others = [upload(client, as_driver, kind).json() for _ in range(photos)]
    # This also works when the document already has all its photos.
    new = upload(client, as_driver, kind, replaces=old["id"])

    assert new.status_code == 201
    # In the same place: the front of an ID card stays above the back.
    assert client.get(URL, headers=as_driver).json() == [new.json(), *others]
    assert len(files(private_dir)) == photos


def test_only_your_own_photo_of_the_same_document_can_be_replaced(
    client,
    as_driver,  # noqa: F811
    as_other_driver,  # noqa: F811
    private_dir,
):
    mine = upload(client, as_driver, "id_card").json()
    someone_elses = upload(client, as_other_driver, "id_card").json()

    for kind, wrong in [
        ("id_card", someone_elses["id"]),
        ("driving_licence", mine["id"]),
        ("id_card", "00000000-0000-0000-0000-000000000000"),
    ]:
        assert upload(client, as_driver, kind, replaces=wrong).status_code == 404
    assert upload(client, as_driver, "id_card", replaces="abc").status_code == 422

    assert client.get(URL, headers=as_driver).json() == [mine]
    assert client.get(URL, headers=as_other_driver).json() == [someone_elses]
    assert len(files(private_dir)) == 2


def test_a_wrong_new_photo_keeps_the_old_one(client, as_driver, private_dir):  # noqa: F811
    old = upload(client, as_driver, "id_card").json()
    wrong = upload(client, as_driver, "id_card", b"not a picture", replaces=old["id"])

    assert wrong.status_code == 422
    assert client.get(URL, headers=as_driver).json() == [old]
    assert len(files(private_dir)) == 1


@pytest.mark.parametrize("change", ["replace", "remove"])
def test_a_photo_that_a_bank_has_is_kept(
    client,
    db,
    as_driver,  # noqa: F811
    details,  # noqa: F811
    private_dir,
    change,
):
    kinds = ["driving_licence", "id_card", "id_card", "grab_income", "address_proof"]
    old, *others = [upload(client, as_driver, kind).json() for kind in kinds]
    assert send(client, as_driver, details).status_code == 201

    if change == "replace":
        left = [upload(client, as_driver).json(), *others]
    else:
        client.delete(f"{URL}/{old['id']}", headers=as_driver)
        left = others

    # The driver doesn't see it anymore, but the bank's copy is still there.
    assert client.get(URL, headers=as_driver).json() == left
    assert photo_of(client, as_driver, old).status_code == 404
    sent = db.scalars(select(LoanApplication)).one().documents
    assert [str(photo.id) for photo in sent] == [old["id"], *(o["id"] for o in others)]
    assert sent[0].removed_at
    assert sent[0].file_name in files(private_dir)


def test_removing_a_photo_deletes_the_file(client, as_driver, private_dir):  # noqa: F811
    document = upload(client, as_driver).json()
    address = f"{URL}/{document['id']}"

    assert client.delete(address, headers=as_driver).status_code == 204
    assert client.get(URL, headers=as_driver).json() == []
    assert files(private_dir) == set()
    assert client.delete(address, headers=as_driver).status_code == 404


@pytest.mark.parametrize(("kind", "most"), [("id_card", 2), ("address_proof", 5)])
def test_not_too_many_photos(client, as_driver, private_dir, kind, most):  # noqa: F811
    for _ in range(most):
        assert upload(client, as_driver, kind).status_code == 201

    refused = upload(client, as_driver, kind)
    assert refused.status_code == 409
    assert refused.json()["detail"] == f"This document can have {most} photos at most"
    assert len(client.get(URL, headers=as_driver).json()) == most
    assert len(files(private_dir)) == most


@pytest.mark.parametrize(
    "content", [b"not a picture", b"%PDF-1.7", picture("GIF"), picture()[:200]]
)
def test_only_real_photos_are_saved(client, as_driver, private_dir, content):  # noqa: F811
    good = upload(client, as_driver).json()

    assert upload(client, as_driver, content=content).status_code == 422
    # The old photo is still there.
    assert client.get(URL, headers=as_driver).json() == [good]
    assert len(files(private_dir)) == 1


def test_wrong_kinds_and_big_files_are_refused(client, as_driver):  # noqa: F811
    assert upload(client, as_driver, "selfie").status_code == 422
    too_big = picture() + b"0" * MAX_UPLOAD_BYTES
    assert upload(client, as_driver, content=too_big).status_code == 413
    assert client.get(URL, headers=as_driver).json() == []


def test_documents_are_sharp_and_lose_hidden_details(client, as_driver):  # noqa: F811
    exif = Image.Exif()
    exif[0x010F] = "Secret camera"
    content = picture(size=(4000, 3000), exif=exif)
    document = upload(client, as_driver, content=content).json()

    saved = Image.open(BytesIO(photo_of(client, as_driver, document).content))
    assert saved.size == (2400, 1800)
    assert not saved.getexif()


def test_deleting_an_application_keeps_the_drivers_photos(db, sent):
    application, documents = sent
    db.execute(delete(LoanApplication).where(LoanApplication.id == application.id))

    links = select(func.count()).select_from(application_documents)
    assert db.scalar(links) == 0
    assert set(db.scalars(select(DriverDocument))) == set(documents)
