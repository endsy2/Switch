from concurrent.futures import ThreadPoolExecutor
from decimal import Decimal

import pytest
from sqlalchemy import delete, select, text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.charging.models import ChargingStation
from app.config import settings
from app.database import engine
from app.drivers import service as drivers
from app.drivers.models import Driver
from app.payments import service
from app.payments.models import Payment
from app.payments.schemas import BillDetails
from app.tasks.models import Reward, Task
from app.wallet.models import Wallet
from app.wallet.service import NotEnoughMoney
from tests.conftest import PASSWORD
from tests.test_tasks import (
    NOBODY,
    add_task,
    as_driver,
    days_from_now,
    ev_driver,  # noqa: F401
    other_ev_driver,  # noqa: F401
)

STATION_KEY = {"Authorization": f"Bearer {settings.station_key}"}


def add_station(db, **changes):
    station = ChargingStation(
        **{
            "name": "Test Station 1",
            "address": "Street 271",
            "latitude": 11.56,
            "longitude": 104.91,
            "power_kw": 60,
            "ccs2_ports": 1,
            "gbt_ports": 0,
            "type2_ports": 0,
            "price_per_kwh": Decimal("0.34"),
        }
        | changes
    )
    db.add(station)
    db.commit()
    return station


def add_reward(db, driver, **changes):
    values = {
        "reward_type": "percent",
        "reward_amount": Decimal(20),
        "reward_max": Decimal(2),
    } | changes
    use_by = values.pop("use_by", days_from_now(30))
    reward = Reward(
        driver_id=driver.id, task_id=add_task(db, **values).id, use_by=use_by, **values
    )
    db.add(reward)
    db.commit()
    return reward


def set_balance(db, driver, balance):
    db.merge(Wallet(driver_id=driver.id, balance=Decimal(balance)))
    db.commit()


@pytest.fixture
def station(db):
    return add_station(db)


@pytest.fixture
def headers(client, db, ev_driver):  # noqa: F811
    """Dara, with $35 in the wallet."""
    set_balance(db, ev_driver, 35)
    return as_driver(client, ev_driver)


def bill(station, **changes):
    return {
        "station_id": str(station.id),
        "bill_number": "138",
        "kwh": "24.00",
        "total": "8.16",
    } | changes


def make_bill(client, station, **changes):
    response = client.post(
        "/station/bills", json=bill(station, **changes), headers=STATION_KEY
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


def show(client, headers, payment_id):
    return client.get(f"/driver/payments/{payment_id}", headers=headers).json()


def pay(client, headers, payment_id, reward=None):
    return client.post(
        f"/driver/payments/{payment_id}/pay",
        json={"reward_id": str(reward.id) if reward else None},
        headers=headers,
    )


def is_paid(client, payment_id):
    status = client.get(f"/station/bills/{payment_id}", headers=STATION_KEY).json()
    return status["is_paid"]


def test_a_driver_pays_with_a_reward(client, db, station, ev_driver, headers):  # noqa: F811
    reward = add_reward(db, ev_driver)
    created = client.post("/station/bills", json=bill(station), headers=STATION_KEY)
    assert created.status_code == 201
    payment_id = created.json()["id"]
    assert created.json()["link"] == f"https://switch.komnottra.org/pay/{payment_id}"

    seen = show(client, headers, payment_id)
    assert seen["station_name"] == "Test Station 1"
    assert (seen["kwh"], seen["total"], seen["balance"]) == ("24.00", "8.16", "35.00")
    assert (seen["is_paid"], seen["receipt"]) == (False, None)
    assert [(r["id"], r["discount"]) for r in seen["rewards"]] == [
        (str(reward.id), "1.63")
    ]
    assert not is_paid(client, payment_id)

    response = pay(client, headers, payment_id, reward)

    assert response.status_code == 200
    receipt = response.json()
    assert receipt == {
        "discount": "1.63",
        "paid": "6.53",
        "paid_at": receipt["paid_at"],
        "balance": "28.47",
    }
    seen = show(client, headers, payment_id)
    assert (seen["is_paid"], seen["receipt"], seen["rewards"]) == (True, receipt, [])
    status = client.get(f"/station/bills/{payment_id}", headers=STATION_KEY).json()
    # The station doesn't learn who paid.
    assert status == {
        "id": payment_id,
        "is_paid": True,
        "paid_at": receipt["paid_at"],
    }


def test_a_driver_pays_without_a_reward(client, station, headers):
    payment_id = make_bill(client, station)

    receipt = pay(client, headers, payment_id).json()

    assert Decimal(receipt["discount"]) == 0
    assert (receipt["paid"], receipt["balance"]) == ("8.16", "26.84")


@pytest.mark.parametrize(
    ("reward", "total", "discount"),
    [
        ({}, "8.16", "1.63"),
        # 20% of 30 is 6, but this reward gives 2 at most.
        ({}, "30.00", "2.00"),
        # Half a cent goes up.
        ({"reward_amount": Decimal(50)}, "0.05", "0.03"),
        (
            {
                "reward_type": "dollars",
                "reward_amount": Decimal("1.50"),
                "reward_max": None,
            },
            "8.16",
            "1.50",
        ),
        # A reward never gives money back.
        (
            {
                "reward_type": "dollars",
                "reward_amount": Decimal(10),
                "reward_max": None,
            },
            "8.16",
            "8.16",
        ),
    ],
)
def test_discounts(client, db, station, ev_driver, headers, reward, total, discount):  # noqa: F811
    reward = add_reward(db, ev_driver, **reward)
    payment_id = make_bill(client, station, total=total)

    assert show(client, headers, payment_id)["rewards"][0]["discount"] == discount
    receipt = pay(client, headers, payment_id, reward).json()

    assert receipt["discount"] == discount
    assert Decimal(receipt["paid"]) == Decimal(total) - Decimal(discount)
    assert Decimal(receipt["balance"]) == 35 - Decimal(receipt["paid"])


def test_paying_twice_takes_the_money_once(client, station, headers):
    payment_id = make_bill(client, station)

    first = pay(client, headers, payment_id)
    second = pay(client, headers, payment_id)

    assert (first.status_code, second.status_code) == (200, 200)
    assert first.json() == second.json()
    assert show(client, headers, payment_id)["balance"] == "26.84"


def test_someone_else_paid_already(client, db, station, headers, other_ev_driver):  # noqa: F811
    set_balance(db, other_ev_driver, 50)
    other = as_driver(client, other_ev_driver)
    payment_id = make_bill(client, station)
    pay(client, headers, payment_id)

    response = pay(client, other, payment_id)

    assert response.status_code == 409
    assert response.json()["detail"] == "This bill is already paid"
    seen = show(client, other, payment_id)
    # They see that it is paid, but not the other driver's receipt.
    assert (seen["is_paid"], seen["receipt"], seen["balance"]) == (True, None, "50.00")


def test_not_enough_money(client, db, station, ev_driver, headers):  # noqa: F811
    set_balance(db, ev_driver, "8.15")
    payment_id = make_bill(client, station)

    response = pay(client, headers, payment_id)

    assert response.status_code == 409
    assert response.json()["detail"] == "Not enough money in the wallet"
    assert show(client, headers, payment_id)["balance"] == "8.15"
    assert not is_paid(client, payment_id)
    # A reward makes it cheaper, so now it works.
    assert pay(client, headers, payment_id, add_reward(db, ev_driver)).json() == {
        "discount": "1.63",
        "paid": "6.53",
        "paid_at": show(client, headers, payment_id)["receipt"]["paid_at"],
        "balance": "1.62",
    }


def test_a_driver_without_a_wallet_has_no_money(client, db, station, other_ev_driver):  # noqa: F811
    headers = as_driver(client, other_ev_driver)
    payment_id = make_bill(client, station)

    assert Decimal(show(client, headers, payment_id)["balance"]) == 0
    assert pay(client, headers, payment_id).status_code == 409


def test_a_failed_payment_keeps_the_reward(client, db, station, ev_driver, headers):  # noqa: F811
    set_balance(db, ev_driver, 1)
    reward = add_reward(db, ev_driver)
    payment_id = make_bill(client, station)

    assert pay(client, headers, payment_id, reward).status_code == 409

    assert len(show(client, headers, payment_id)["rewards"]) == 1


def test_a_reward_works_once(client, db, station, ev_driver, headers):  # noqa: F811
    reward = add_reward(db, ev_driver)
    first, second = (
        make_bill(client, station, bill_number=number) for number in ("1", "2")
    )
    pay(client, headers, first, reward)

    response = pay(client, headers, second, reward)

    assert response.status_code == 409
    assert response.json()["detail"] == "You can't use this reward"
    assert show(client, headers, second)["rewards"] == []
    assert not is_paid(client, second)


def test_my_rewards_says_when_it_was_used(client, db, station, ev_driver, headers):  # noqa: F811
    used, unused = add_reward(db, ev_driver), add_reward(db, ev_driver)
    pay(client, headers, make_bill(client, station), used)

    rewards = client.get("/driver/rewards", headers=headers).json()

    # The one that still works is first.
    assert [(reward["id"], reward["used_on"]) for reward in rewards] == [
        (str(unused.id), None),
        (str(used.id), str(days_from_now(0))),
    ]


def test_someone_elses_or_an_expired_reward(
    client,
    db,
    station,
    ev_driver,  # noqa: F811
    other_ev_driver,  # noqa: F811
    headers,
):
    payment_id = make_bill(client, station)
    not_mine = add_reward(db, other_ev_driver)
    expired = add_reward(db, ev_driver, use_by=days_from_now(-1))

    assert show(client, headers, payment_id)["rewards"] == []
    for reward in (not_mine, expired):
        assert pay(client, headers, payment_id, reward).status_code == 409
    assert show(client, headers, payment_id)["balance"] == "35.00"
    # It still works on its last day.
    today = add_reward(db, ev_driver, use_by=days_from_now(0))
    assert pay(client, headers, payment_id, today).status_code == 200


def test_the_app_cant_send_a_price(client, station, headers):
    payment_id = make_bill(client, station)

    response = client.post(
        f"/driver/payments/{payment_id}/pay",
        json={"reward_id": None, "total": "0.01"},
        headers=headers,
    )

    assert response.status_code == 422
    assert not is_paid(client, payment_id)


def test_tapping_switch_twice_finds_the_same_bill(client, db, station):
    assert make_bill(client, station) == make_bill(client, station)
    # Another station can have the same number.
    other = add_station(db, name="Test Station 2")
    assert make_bill(client, other) != make_bill(client, station)


def test_a_bill_cant_change(client, station, headers):
    payment_id = make_bill(client, station)

    response = client.post(
        "/station/bills", json=bill(station, total="0.01"), headers=STATION_KEY
    )

    assert response.status_code == 409
    assert show(client, headers, payment_id)["total"] == "8.16"


@pytest.mark.parametrize(
    "wrong",
    [
        {"total": "0"},
        {"total": "-1"},
        {"total": "1.001"},
        {"kwh": "0"},
        {"bill_number": ""},
        {"bill_number": "1" * 51},
        {"station_id": "1"},
    ],
)
def test_wrong_bills_are_refused(client, station, wrong):
    response = client.post(
        "/station/bills", json=bill(station, **wrong), headers=STATION_KEY
    )
    assert response.status_code == 422


def test_unknown_bills_and_stations(client, station, headers):
    unknown = bill(station, station_id=NOBODY)
    response = client.post("/station/bills", json=unknown, headers=STATION_KEY)
    assert response.status_code == 404
    assert (
        client.get(f"/station/bills/{NOBODY}", headers=STATION_KEY).status_code == 404
    )
    assert client.get(f"/driver/payments/{NOBODY}", headers=headers).status_code == 404
    assert pay(client, headers, NOBODY).status_code == 404


def test_only_the_station_key_makes_bills(client, station, headers):
    payment_id = make_bill(client, station)
    for wrong in ({}, headers, {"Authorization": "Bearer "}, {"Authorization": "é"}):
        assert (
            client.post(
                "/station/bills",
                json=bill(station, bill_number="9"),
                headers={k: v.encode() for k, v in wrong.items()},
            ).status_code
            == 401
        )
    assert client.get(f"/station/bills/{payment_id}").status_code == 401


def test_only_drivers_see_and_pay_bills(client, station):
    payment_id = make_bill(client, station)
    for wrong in ({}, STATION_KEY):
        url = f"/driver/payments/{payment_id}"
        assert client.get(url, headers=wrong).status_code == 401
        assert pay(client, wrong, payment_id).status_code == 401


@pytest.mark.parametrize(
    "change",
    [
        "UPDATE wallets SET balance = -0.01",
        "UPDATE payments SET paid_at = now()",
        # The discount is more than the bill.
        (
            "UPDATE payments SET discount = 9, paid_at = now(), driver_id = drivers.id"
            " FROM drivers"
        ),
        "UPDATE payments SET reward_id = (SELECT id FROM rewards)",
    ],
)
def test_the_database_blocks_impossible_payments(
    client,
    db,
    station,
    ev_driver,  # noqa: F811
    headers,
    change,
):
    make_bill(client, station)
    add_reward(db, ev_driver)

    with pytest.raises(IntegrityError):
        db.execute(text(change))


# These need two real connections at once, so they save to the test database and
# clean up after themselves.
@pytest.fixture
def two_phones():
    """Dara with $10, one reward, and two unpaid bills of $8."""
    with Session(engine, expire_on_commit=False) as db:
        driver = drivers.create_driver(
            db, "+85512999999", "Dara", PASSWORD, has_ev=True
        )
        set_balance(db, driver, 10)
        reward = add_reward(db, driver)
        station = add_station(db)
        bills = [
            service.make_bill(
                db,
                BillDetails(station_id=station.id, bill_number=number, kwh=24, total=8),
            ).id
            for number in ("1", "2")
        ]

        def pay_together(*payments):
            def one(payment):
                with Session(engine) as own:
                    try:
                        service.pay(own, own.get(Driver, driver.id), *payment)
                    except (service.RewardNotUsable, NotEnoughMoney) as error:
                        return type(error).__name__
                    return "paid"

            with ThreadPoolExecutor(len(payments)) as phones:
                results = sorted(phones.map(one, payments))
            db.expire_all()
            return results, db.scalar(select(Wallet.balance))

        try:
            yield db, driver, reward, bills, pay_together
        finally:
            db.rollback()
            for table in (Payment, Reward, Task, Wallet, Driver, ChargingStation):
                db.execute(delete(table))
            db.commit()


def test_the_same_bill_from_two_phones(two_phones):
    _, _, _, (bill_id, _), pay_together = two_phones

    results, balance = pay_together(*[(bill_id, None)] * 5)

    assert (results, balance) == (["paid"] * 5, Decimal("2.00"))


def test_two_bills_with_money_for_one(two_phones):
    _, _, _, (first, second), pay_together = two_phones

    results, balance = pay_together((first, None), (second, None))

    assert (results, balance) == (["NotEnoughMoney", "paid"], Decimal("2.00"))


def test_one_reward_for_two_bills(two_phones):
    db, driver, reward, (first, second), pay_together = two_phones
    set_balance(db, driver, 100)

    results, balance = pay_together((first, reward.id), (second, reward.id))

    assert results == ["RewardNotUsable", "paid"]
    assert balance == Decimal("93.60")
