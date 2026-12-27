from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import UUID, uuid4

import pytest
from sqlalchemy import func, select, text
from sqlalchemy.exc import IntegrityError

from app.branches.models import BankBranch
from app.cars.models import Car
from app.documents.models import DocumentKind, DriverDocument
from app.documents.photos import fernet, photo_path
from app.drivers import service as drivers
from app.drivers.models import Driver
from app.loan_products.models import InterestType
from app.loans.models import LoanApplication
from tests.conftest import PASSWORD
from tests.test_cars import admin_header  # noqa: F401
from tests.test_drivers import driver, log_in  # noqa: F401
from tests.test_loan_offers import add_loan, as_driver, seagull  # noqa: F401
from tests.test_loan_products import login_as  # noqa: F401

BRANCH_ID = UUID("11111111-1111-1111-1111-111111111111")


def add_branch(db, bank, **changes):
    details = {"name": "Toul Kork", "address": "Street 315", "phone": "+85523123456"}
    branch = BankBranch(bank_id=bank.id, **(details | changes))
    db.add(branch)
    db.commit()
    return branch


@pytest.fixture
def loan(db, add_loan):  # noqa: F811
    """A loan from a bank that has one branch."""
    loan = add_loan("Zebra Bank", "9.5", InterestType.DECLINING)
    add_branch(db, loan.bank, id=BRANCH_ID)
    return loan


@pytest.fixture
def details(seagull, loan):  # noqa: F811
    """What the app sends for the worked example."""
    return {
        "car_id": seagull["id"],
        "loan_product_id": str(loan.id),
        "deposit_percent": 20,
        "months": 48,
        "payment_per_month": 251,
        "monthly_income": 600,
        "agreed": True,
    }


# Everything a driver needs. The ID card has 2 sides.
ALL_PHOTOS = (DocumentKind.ID_CARD, *DocumentKind)


def add_documents(db, owner, kinds=ALL_PHOTOS):
    added = [
        DriverDocument(driver_id=owner.id, kind=kind, file_name=uuid4().hex)
        for kind in kinds
    ]
    db.add_all(added)
    db.commit()
    return added


@pytest.fixture(autouse=True)
def documents(db, driver):  # noqa: F811
    """In this file, the driver already has all 4 documents."""
    return add_documents(db, driver)


def send(client, headers, details):
    return client.post("/driver/loan-applications", json=details, headers=headers)


def bank_list(client, headers):
    return client.get("/loan-applications", headers=headers)


def meeting(**changes):
    """Tomorrow, at the branch of the loan's bank."""
    tomorrow = (datetime.now(UTC) + timedelta(days=1)).isoformat()
    return {"branch_id": str(BRANCH_ID), "meeting_at": tomorrow} | changes


def approve(client, headers, application_id, **changes):
    return client.post(
        f"/loan-applications/{application_id}/approve",
        json=meeting(**changes),
        headers=headers,
    )


def change_meeting(client, headers, application_id, **changes):
    return client.put(
        f"/loan-applications/{application_id}/meeting",
        json=meeting(**changes),
        headers=headers,
    )


def refuse(client, headers, application_id, reason="Income too low"):
    return client.post(
        f"/loan-applications/{application_id}/refuse",
        json={"reason": reason},
        headers=headers,
    )


def start(client, headers, application_id):
    return client.post(f"/loan-applications/{application_id}/start", headers=headers)


def cancel(client, headers, application_id, reason="Never came to the meeting"):
    return client.post(
        f"/loan-applications/{application_id}/cancel",
        json={"reason": reason},
        headers=headers,
    )


def count(db):
    return db.scalar(select(func.count()).select_from(LoanApplication))


def test_a_driver_applies(client, db, driver, as_driver, details):  # noqa: F811
    response = send(client, as_driver, details)

    assert response.status_code == 201
    application = db.scalar(select(LoanApplication))
    assert response.json()["id"] == str(application.id)
    assert response.json()["status"] == "waiting"
    assert response.json()["payment_per_month"] == "251.23"
    assert application.driver_id == driver.id
    assert application.monthly_income == 600


# Without one side of the ID card, it isn't complete either.
@pytest.mark.parametrize("missing", range(len(ALL_PHOTOS)))
def test_every_document_is_needed(
    client,
    db,
    as_driver,  # noqa: F811
    details,
    documents,
    missing,
):
    # A photo the driver removed doesn't count.
    documents[missing].removed_at = datetime.now(UTC)
    db.commit()

    assert send(client, as_driver, details).status_code == 400
    assert count(db) == 0


def test_the_bank_gets_the_photos_the_driver_has_now(
    client,
    db,
    driver,  # noqa: F811
    as_driver,  # noqa: F811
    as_other_driver,
    details,
    documents,
):
    documents[0].removed_at = datetime.now(UTC)
    db.flush()
    new_id_card, page_2 = add_documents(
        db, driver, [DocumentKind.ID_CARD, DocumentKind.ADDRESS_PROOF]
    )
    other = db.scalars(select(Driver).where(Driver.id != driver.id)).one()
    add_documents(db, other)

    assert send(client, as_driver, details).status_code == 201
    sent = db.scalars(select(LoanApplication)).one().documents
    assert set(sent) == {*documents[1:], new_id_card, page_2}


def test_the_numbers_stay_the_same_when_the_car_or_loan_changes(
    client,
    db,
    admin_header,  # noqa: F811
    as_driver,  # noqa: F811
    seagull,  # noqa: F811
    loan,
    details,
):
    send(client, as_driver, details)
    client.patch(
        f"/cars/{seagull['id']}", json={"price": "15000"}, headers=admin_header
    )
    loan.interest_rate = Decimal(20)
    db.commit()

    application = db.scalar(select(LoanApplication))
    db.refresh(application)
    assert application.price == Decimal("12500.00")
    assert application.deposit == Decimal("2500.00")
    assert application.loan_amount == Decimal("10000.00")
    assert application.interest_rate == Decimal("9.50")
    assert application.payment_per_month == Decimal("251.23")


def test_a_payment_the_driver_did_not_see_is_refused(
    client,
    db,
    as_driver,  # noqa: F811
    loan,
    details,
):
    loan.interest_rate = Decimal(12)
    db.commit()

    assert send(client, as_driver, details).status_code == 412
    assert count(db) == 0


@pytest.mark.parametrize("change", [{"deposit_percent": 10}, {"months": 72}])
def test_a_choice_the_bank_does_not_allow_is_refused(
    client,
    db,
    as_driver,  # noqa: F811
    details,
    change,
):
    assert send(client, as_driver, details | change).status_code == 404
    assert count(db) == 0


def test_hidden_loans_banks_and_cars_are_refused(
    client,
    db,
    admin_header,  # noqa: F811
    as_driver,  # noqa: F811
    seagull,  # noqa: F811
    loan,
    details,
):
    loan.is_active = False
    db.commit()
    assert send(client, as_driver, details).status_code == 404

    loan.is_active = True
    loan.bank.is_active = False
    db.commit()
    assert send(client, as_driver, details).status_code == 404

    loan.bank.is_active = True
    db.commit()
    path = f"/cars/{seagull['id']}"
    client.patch(path, json={"is_active": False}, headers=admin_header)
    assert send(client, as_driver, details).status_code == 404
    assert count(db) == 0


def test_only_one_waiting_application_for_each_loan(
    client,
    db,
    as_driver,  # noqa: F811
    add_loan,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    first = send(client, as_driver, details)
    assert first.status_code == 201
    assert send(client, as_driver, details).status_code == 409

    # Asking another bank is fine.
    other = add_loan("Other Bank", "9.5", InterestType.DECLINING)
    elsewhere = details | {"loan_product_id": str(other.id)}
    assert send(client, as_driver, elsewhere).status_code == 201

    # So is asking again after a refusal.
    refuse(client, login_as(loan.bank), first.json()["id"])
    assert send(client, as_driver, details).status_code == 201


def test_an_approved_loan_cannot_be_asked_for_again(
    client,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    first = send(client, as_driver, details).json()["id"]
    approve(client, login_as(loan.bank), first)

    assert send(client, as_driver, details).status_code == 409


@pytest.fixture
def as_other_driver(client, db):
    drivers.create_driver(db, "+85511111111", "Other Test", PASSWORD)
    token = log_in(client, phone="011 111 111").json()["token"]
    return {"Authorization": f"Bearer {token}"}


def test_two_drivers_can_ask_for_the_same_loan(
    client,
    db,
    driver,  # noqa: F811
    as_driver,  # noqa: F811
    as_other_driver,
    details,
):
    assert send(client, as_driver, details).status_code == 201
    # The first driver's documents don't count for the other one.
    assert send(client, as_other_driver, details).status_code == 400
    add_documents(db, db.scalars(select(Driver).where(Driver.id != driver.id)).one())
    assert send(client, as_other_driver, details).status_code == 201


def driver_list(client, headers):
    return client.get("/driver/loan-applications", headers=headers).json()


def mark_seen(client, headers, *application_ids):
    return client.post(
        "/driver/loan-applications/seen",
        json={"application_ids": application_ids},
        headers=headers,
    )


def test_the_driver_sees_the_answer(
    client,
    db,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    assert driver_list(client, as_driver) == []
    db.get(Car, UUID(details["car_id"])).photo = "seagull.webp"
    db.flush()
    application_id = send(client, as_driver, details).json()["id"]
    [waiting] = driver_list(client, as_driver)
    created_at = waiting.pop("created_at")
    # No bank employee's name in here.
    assert waiting == {
        "id": application_id,
        "status": "waiting",
        "car": {
            "brand": "BYD",
            "model": "Seagull",
            "year": 2026,
            "photo": "seagull.webp",
        },
        "loan_product": {
            "id": str(loan.id),
            "name": "EV Loan",
            "bank": {"name": "Zebra Bank"},
        },
        "deposit": "2500.00",
        "loan_amount": "10000.00",
        "interest_rate": "9.50",
        "interest_type": "declining",
        "months": 48,
        "payment_per_month": "251.23",
        "decided_at": None,
        "closed_at": None,
        "refusal_reason": None,
        "branch": None,
        "meeting_at": None,
        "has_new_answer": False,
    }

    refuse(client, login_as(loan.bank), application_id, "Income too low")
    [refused] = driver_list(client, as_driver)
    assert refused["decided_at"]
    assert refused == waiting | {
        "created_at": created_at,
        "status": "refused",
        "decided_at": refused["decided_at"],
        "refusal_reason": "Income too low",
        "has_new_answer": True,
    }


def test_the_newest_application_is_first(
    client,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    old = send(client, as_driver, details).json()["id"]
    refuse(client, login_as(loan.bank), old)
    new = send(client, as_driver, details).json()["id"]

    assert [item["id"] for item in driver_list(client, as_driver)] == [new, old]


def test_an_answer_is_new_until_the_driver_sees_it(
    client,
    db,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    application_id = send(client, as_driver, details).json()["id"]

    # Still waiting: there is no answer to see yet.
    assert mark_seen(client, as_driver, application_id).status_code == 204
    approve(client, login_as(loan.bank), application_id)
    assert driver_list(client, as_driver)[0]["has_new_answer"]

    assert mark_seen(client, as_driver, application_id).status_code == 204
    assert not driver_list(client, as_driver)[0]["has_new_answer"]
    first_time = db.scalar(select(LoanApplication.answer_seen_at))

    # Opening the page again keeps the first time.
    mark_seen(client, as_driver, application_id)
    db.expire_all()
    assert db.scalar(select(LoanApplication.answer_seen_at)) == first_time


def test_only_the_answers_on_the_screen_are_marked(
    client,
    as_driver,  # noqa: F811
    add_loan,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    other = add_loan("Other Bank", "9.5", InterestType.DECLINING)
    shown = send(client, as_driver, details).json()["id"]
    elsewhere = details | {"loan_product_id": str(other.id)}
    late = send(client, as_driver, elsewhere).json()["id"]
    approve(client, login_as(loan.bank), shown)
    refuse(client, login_as(other.bank), late)

    mark_seen(client, as_driver, shown)

    new = {
        item["id"]: item["has_new_answer"] for item in driver_list(client, as_driver)
    }
    assert new == {shown: False, late: True}


def test_a_driver_never_sees_or_marks_another_drivers_application(
    client,
    as_driver,  # noqa: F811
    as_other_driver,
    login_as,  # noqa: F811
    loan,
    details,
):
    application_id = send(client, as_driver, details).json()["id"]
    approve(client, login_as(loan.bank), application_id)

    assert driver_list(client, as_other_driver) == []
    assert mark_seen(client, as_other_driver, application_id).status_code == 204
    assert driver_list(client, as_driver)[0]["has_new_answer"]


def test_only_drivers_have_their_own_list(
    client,
    login_as,  # noqa: F811
    loan,
    application_id,
):
    for headers in ({}, login_as(loan.bank)):
        response = client.get("/driver/loan-applications", headers=headers)
        assert response.status_code == 401
        assert mark_seen(client, headers, application_id).status_code == 401


@pytest.mark.parametrize(
    "change",
    [
        {"agreed": False},
        {"agreed": None},
        {"monthly_income": 0},
        {"monthly_income": 100_001},
        {"monthly_income": "abc"},
        {"status": "approved"},
        {"driver_id": "00000000-0000-0000-0000-000000000000"},
    ],
)
def test_wrong_details_are_refused(client, db, as_driver, details, change):  # noqa: F811
    assert send(client, as_driver, details | change).status_code == 422
    assert count(db) == 0


@pytest.fixture
def application_id(client, as_driver, details):  # noqa: F811
    return send(client, as_driver, details).json()["id"]


@pytest.fixture
def other_bank(add_loan):  # noqa: F811
    return add_loan("Other Bank", "9.5", InterestType.DECLINING).bank


@pytest.fixture
def photos(documents):
    """The files of the 5 photos. Each one is different."""
    files = {str(document.id): document.file_name.encode() for document in documents}
    for document in documents:
        path = photo_path(document.file_name)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(fernet.encrypt(files[str(document.id)]))
    return files


def open_photo(client, headers, application_id, document_id):
    return client.get(
        f"/loan-applications/{application_id}/documents/{document_id}/photo",
        headers=headers,
    )


def test_the_bank_opens_the_photos_it_was_sent(
    client,
    db,
    login_as,  # noqa: F811
    loan,
    documents,
    photos,
    application_id,
):
    # The driver replaced this one later. The bank still has the one it was sent.
    documents[0].removed_at = datetime.now(UTC)
    db.commit()

    staff = login_as(loan.bank)
    for document_id, content in photos.items():
        response = open_photo(client, staff, application_id, document_id)
        assert response.status_code == 200
        assert response.content == content
        assert response.headers["content-type"] == "image/webp"
        assert response.headers["cache-control"] == "private, no-store"


def test_nobody_else_can_open_the_photos(
    client,
    admin_header,  # noqa: F811
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    other_bank,
    photos,
    application_id,
):
    for headers, status in [
        ({}, 401),
        (as_driver, 401),
        (admin_header, 403),
        (login_as(other_bank), 404),
    ]:
        for document_id in photos:
            response = open_photo(client, headers, application_id, document_id)
            assert response.status_code == status


def test_a_bank_cannot_open_photos_that_were_not_sent_to_it(
    client,
    db,
    driver,  # noqa: F811
    as_driver,  # noqa: F811
    add_loan,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
    photos,
    application_id,
):
    # Added after the first bank got its photos, and then sent to another bank.
    [page_2] = add_documents(db, driver, [DocumentKind.ADDRESS_PROOF])
    photo_path(page_2.file_name).write_bytes(fernet.encrypt(b"page 2"))
    other = add_loan("Other Bank", "9.5", InterestType.DECLINING)
    elsewhere = details | {"loan_product_id": str(other.id)}
    other_id = send(client, as_driver, elsewhere).json()["id"]

    first, second = login_as(loan.bank), login_as(other.bank)
    assert open_photo(client, second, other_id, page_2.id).status_code == 200
    assert open_photo(client, first, other_id, page_2.id).status_code == 404
    assert open_photo(client, first, application_id, page_2.id).status_code == 404


def test_the_bank_sees_the_application(
    client,
    login_as,  # noqa: F811
    loan,
    documents,
    application_id,
):
    [seen] = bank_list(client, login_as(loan.bank)).json()

    # Only the names. Nothing about where the files are.
    sent = [{"id": str(item.id), "kind": item.kind} for item in documents]
    assert sorted(seen.pop("documents"), key=str) == sorted(sent, key=str)
    assert seen.pop("created_at")
    # Only what the driver agreed to share: no fuel or km answers.
    assert seen == {
        "id": application_id,
        "status": "waiting",
        "driver": {"full_name": "Dara Test", "phone": "+85512345678"},
        "car": {"brand": "BYD", "model": "Seagull", "year": 2026},
        "loan_product": {"name": "EV Loan"},
        "price": "12500.00",
        "deposit": "2500.00",
        "loan_amount": "10000.00",
        "interest_rate": "9.50",
        "interest_type": "declining",
        "months": 48,
        "payment_per_month": "251.23",
        "monthly_income": 600,
        "decided_by": None,
        "decided_at": None,
        "closed_by": None,
        "closed_at": None,
        "refusal_reason": None,
        "branch": None,
        "meeting_at": None,
    }


def test_staff_can_approve(client, login_as, loan, application_id):  # noqa: F811
    headers = login_as(loan.bank)
    response = approve(client, headers, application_id)

    assert response.status_code == 200
    assert response.json()["status"] == "approved"
    assert response.json()["decided_by"] == {"full_name": "Bank Person"}
    assert response.json()["decided_at"]
    assert response.json()["refusal_reason"] is None
    assert bank_list(client, headers).json() == [response.json()]


def test_staff_can_refuse(client, login_as, loan, application_id):  # noqa: F811
    response = refuse(client, login_as(loan.bank), application_id, " Too low ")

    assert response.status_code == 200
    assert response.json()["status"] == "refused"
    assert response.json()["refusal_reason"] == "Too low"


@pytest.mark.parametrize("reason", ["", "   ", "x" * 201, None])
def test_a_refusal_needs_a_reason(client, login_as, loan, application_id, reason):  # noqa: F811
    headers = login_as(loan.bank)

    assert refuse(client, headers, application_id, reason).status_code == 422
    assert bank_list(client, headers).json()[0]["status"] == "waiting"


def test_a_decision_cannot_be_changed(client, login_as, loan, application_id):  # noqa: F811
    headers = login_as(loan.bank)
    decided = approve(client, headers, application_id).json()

    assert refuse(client, headers, application_id).status_code == 409
    assert approve(client, headers, application_id).status_code == 409
    assert bank_list(client, headers).json() == [decided]


def test_a_bank_never_sees_or_decides_for_another_bank(
    client,
    login_as,  # noqa: F811
    loan,
    other_bank,
    application_id,
):
    outsider = login_as(other_bank)

    assert bank_list(client, outsider).json() == []
    assert approve(client, outsider, application_id).status_code == 404
    assert refuse(client, outsider, application_id).status_code == 404
    [seen] = bank_list(client, login_as(loan.bank)).json()
    assert seen["status"] == "waiting"


def test_only_bank_users_can_see_and_decide(
    client,
    admin_header,  # noqa: F811
    as_driver,  # noqa: F811
    application_id,
):
    for headers, status in [({}, 401), (as_driver, 401), (admin_header, 403)]:
        assert bank_list(client, headers).status_code == status
        assert approve(client, headers, application_id).status_code == status
        assert refuse(client, headers, application_id).status_code == status
        assert change_meeting(client, headers, application_id).status_code == status
        assert start(client, headers, application_id).status_code == status
        assert cancel(client, headers, application_id).status_code == status


NINE_O_CLOCK = "2099-01-05T09:00:00+07:00"
BRANCH = {
    "id": str(BRANCH_ID),
    "name": "Toul Kork",
    "address": "Street 315",
    "phone": "+85523123456",
    "maps_url": None,
}


def test_approving_books_a_meeting(
    client,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    application_id,
):
    headers = login_as(loan.bank)
    approved = approve(client, headers, application_id, meeting_at=NINE_O_CLOCK).json()

    # The bank and the driver see the same place and time.
    for seen in (approved, *driver_list(client, as_driver)):
        assert seen["branch"] == BRANCH
        assert datetime.fromisoformat(seen["meeting_at"]) == datetime.fromisoformat(
            NINE_O_CLOCK
        )


@pytest.mark.parametrize(
    "wrong,status",
    [
        ({"branch_id": None}, 422),
        ({"meeting_at": None}, 422),
        # No time zone, so nobody knows which 9:00 it is.
        ({"meeting_at": "2099-01-05T09:00:00"}, 422),
        ({"meeting_at": "2020-01-05T09:00:00+07:00"}, 422),
        ({"branch_id": "00000000-0000-0000-0000-000000000000"}, 400),
    ],
)
def test_a_wrong_meeting_is_refused(
    client,
    login_as,  # noqa: F811
    loan,
    application_id,
    wrong,
    status,
):
    headers = login_as(loan.bank)

    assert approve(client, headers, application_id, **wrong).status_code == status
    # It isn't approved without a meeting.
    assert bank_list(client, headers).json()[0]["status"] == "waiting"

    approved = approve(client, headers, application_id).json()
    changed = change_meeting(client, headers, application_id, **wrong)
    assert changed.status_code == status
    assert bank_list(client, headers).json() == [approved]


def test_hidden_branches_and_other_banks_branches_are_refused(
    client,
    db,
    login_as,  # noqa: F811
    loan,
    other_bank,
    application_id,
):
    hidden = add_branch(db, loan.bank, name="Hidden", is_active=False)
    elsewhere = add_branch(db, other_bank)
    headers = login_as(loan.bank)

    for branch in (hidden, elsewhere):
        wrong = {"branch_id": str(branch.id)}
        assert approve(client, headers, application_id, **wrong).status_code == 400
    approve(client, headers, application_id)
    for branch in (hidden, elsewhere):
        wrong = {"branch_id": str(branch.id)}
        response = change_meeting(client, headers, application_id, **wrong)
        assert response.status_code == 400


def test_a_changed_meeting_is_new_for_the_driver(
    client,
    db,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    application_id,
):
    headers = login_as(loan.bank)
    approve(client, headers, application_id, meeting_at=NINE_O_CLOCK)
    mark_seen(client, as_driver, application_id)

    # Saving the same meeting again doesn't bother the driver.
    change_meeting(client, headers, application_id, meeting_at=NINE_O_CLOCK)
    db.expire_all()
    assert not driver_list(client, as_driver)[0]["has_new_answer"]

    second = add_branch(db, loan.bank, name="Second")
    response = change_meeting(
        client,
        headers,
        application_id,
        branch_id=str(second.id),
        meeting_at=NINE_O_CLOCK,
    )
    assert response.status_code == 200
    db.expire_all()
    [seen] = driver_list(client, as_driver)
    assert seen["has_new_answer"]
    assert seen["branch"]["name"] == "Second"


def test_a_hidden_branch_stays_on_its_old_meetings(
    client,
    db,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    application_id,
):
    approve(client, login_as(loan.bank), application_id)
    db.get(BankBranch, BRANCH_ID).is_active = False
    db.commit()

    assert driver_list(client, as_driver)[0]["branch"] == BRANCH


def test_only_an_approved_loan_has_a_meeting(client, login_as, loan, application_id):  # noqa: F811
    headers = login_as(loan.bank)

    assert change_meeting(client, headers, application_id).status_code == 409
    refuse(client, headers, application_id)
    assert change_meeting(client, headers, application_id).status_code == 409


def test_a_bank_cannot_change_another_banks_meeting(
    client,
    db,
    login_as,  # noqa: F811
    loan,
    other_bank,
    application_id,
):
    approve(client, login_as(loan.bank), application_id)
    own_branch = {"branch_id": str(add_branch(db, other_bank).id)}

    response = change_meeting(
        client, login_as(other_bank), application_id, **own_branch
    )
    assert response.status_code == 404


def test_a_loan_approved_before_meetings_can_get_one(
    client,
    db,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    application_id,
):
    headers = login_as(loan.bank)
    approve(client, headers, application_id)
    db.execute(text("UPDATE loan_applications SET branch_id = NULL, meeting_at = NULL"))
    db.commit()
    db.expire_all()
    [old] = driver_list(client, as_driver)
    assert (old["status"], old["branch"], old["meeting_at"]) == ("approved", None, None)

    assert change_meeting(client, headers, application_id).json()["branch"] == BRANCH


@pytest.mark.parametrize(
    "change", ["branch_id = NULL", "meeting_at = NULL", "status = 'waiting'"]
)
def test_the_database_refuses_half_a_meeting(
    client,
    db,
    login_as,  # noqa: F811
    loan,
    application_id,
    change,
):
    approve(client, login_as(loan.bank), application_id)
    if change.startswith("status"):
        change += ", decided_at = NULL, decided_by_id = NULL, answer_seen_at = NULL"

    with pytest.raises(IntegrityError, match="meeting"):
        db.execute(text(f"UPDATE loan_applications SET {change}"))


def has_ev(client, headers):
    return client.get("/driver/me", headers=headers).json()["has_ev"]


def test_a_started_loan_gives_the_driver_an_ev(
    client,
    as_driver,  # noqa: F811
    as_other_driver,
    login_as,  # noqa: F811
    loan,
    details,
    application_id,
):
    headers = login_as(loan.bank)
    approve(client, headers, application_id, meeting_at=NINE_O_CLOCK)
    mark_seen(client, as_driver, application_id)
    # Approved isn't enough: they still have to sign.
    assert not has_ev(client, as_driver)

    started = start(client, headers, application_id)

    assert started.status_code == 200
    assert started.json()["status"] == "started"
    assert started.json()["closed_by"] == {"full_name": "Bank Person"}
    assert started.json()["closed_at"]
    assert bank_list(client, headers).json() == [started.json()]
    assert has_ev(client, as_driver)
    assert not has_ev(client, as_other_driver)
    [seen] = driver_list(client, as_driver)
    assert (seen["status"], seen["has_new_answer"]) == ("started", True)
    assert seen["closed_at"] == started.json()["closed_at"]
    assert not seen.keys() & {"closed_by", "decided_by"}
    # They already have this loan.
    assert send(client, as_driver, details).status_code == 409


def test_a_loan_that_did_not_go_ahead(
    client,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
    application_id,
):
    headers = login_as(loan.bank)
    approve(client, headers, application_id)
    mark_seen(client, as_driver, application_id)

    cancelled = cancel(client, headers, application_id, " Never came ")

    assert cancelled.status_code == 200
    assert cancelled.json()["status"] == "cancelled"
    assert cancelled.json()["closed_by"] == {"full_name": "Bank Person"}
    [seen] = driver_list(client, as_driver)
    assert (seen["status"], seen["refusal_reason"]) == ("cancelled", "Never came")
    assert seen["has_new_answer"]
    assert not has_ev(client, as_driver)
    # They can try again.
    assert send(client, as_driver, details).status_code == 201


@pytest.mark.parametrize("reason", ["", "   ", "x" * 201, None])
def test_the_driver_is_always_told_why(client, login_as, loan, application_id, reason):  # noqa: F811
    headers = login_as(loan.bank)
    approve(client, headers, application_id)

    assert cancel(client, headers, application_id, reason).status_code == 422
    assert bank_list(client, headers).json()[0]["status"] == "approved"


def test_only_an_approved_loan_can_start(
    client,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    application_id,
):
    headers = login_as(loan.bank)
    # Still waiting, and then refused.
    assert start(client, headers, application_id).status_code == 409
    assert cancel(client, headers, application_id).status_code == 409
    refuse(client, headers, application_id)
    assert start(client, headers, application_id).status_code == 409
    assert cancel(client, headers, application_id).status_code == 409
    assert not has_ev(client, as_driver)


@pytest.mark.parametrize("first", [start, cancel])
def test_the_result_of_a_meeting_cannot_be_changed(
    client,
    login_as,  # noqa: F811
    loan,
    application_id,
    first,
):
    headers = login_as(loan.bank)
    approve(client, headers, application_id)
    closed = first(client, headers, application_id).json()

    for action in (start, cancel, approve, refuse, change_meeting):
        assert action(client, headers, application_id).status_code == 409
    assert bank_list(client, headers).json() == [closed]


def test_another_bank_cannot_start_or_cancel_a_loan(
    client,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    other_bank,
    application_id,
):
    approve(client, login_as(loan.bank), application_id)
    outsider = login_as(other_bank)

    assert start(client, outsider, application_id).status_code == 404
    assert cancel(client, outsider, application_id).status_code == 404
    assert not has_ev(client, as_driver)


@pytest.mark.parametrize(
    "change",
    [
        "status = 'started'",
        "status = 'cancelled', refusal_reason = 'x'",
        "closed_at = now()",
        "closed_at = now(), closed_by_id = decided_by_id",
        "status = 'cancelled', closed_at = now(), closed_by_id = decided_by_id",
    ],
)
def test_the_database_refuses_half_a_result(
    client,
    db,
    login_as,  # noqa: F811
    loan,
    application_id,
    change,
):
    approve(client, login_as(loan.bank), application_id)

    with pytest.raises(IntegrityError):
        db.execute(text(f"UPDATE loan_applications SET {change}"))


def test_waiting_applications_come_first(
    client,
    db,
    as_driver,  # noqa: F811
    login_as,  # noqa: F811
    loan,
    details,
):
    headers = login_as(loan.bank)
    decided = send(client, as_driver, details).json()["id"]
    refuse(client, headers, decided)
    waiting = send(client, as_driver, details).json()["id"]

    order = [item["id"] for item in bank_list(client, headers).json()]
    assert order == [waiting, decided]


@pytest.mark.parametrize(
    "change", ["status = 'approved'", "status = 'refused'", "refusal_reason = 'x'"]
)
def test_the_database_refuses_half_a_decision(db, application_id, change):
    with pytest.raises(IntegrityError):
        db.execute(text(f"UPDATE loan_applications SET {change}"))


def test_only_drivers_can_apply(client, db, admin_header, details):  # noqa: F811
    assert send(client, {}, details).status_code == 401
    assert send(client, admin_header, details).status_code == 401
    assert count(db) == 0
