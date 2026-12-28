from typing import Annotated

from fastapi import Depends, FastAPI, HTTPException
from sqlalchemy import text
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session

from app.auth.router import router as auth_router
from app.banks.router import router as banks_router
from app.branches.router import router as branches_router
from app.cars.router import driver_router as driver_cars_router
from app.cars.router import photo_router
from app.cars.router import router as cars_router
from app.charging.router import driver_router as driver_charging_router
from app.charging.router import router as charging_router
from app.config import settings
from app.database import get_db
from app.documents.router import driver_router as driver_documents_router
from app.drivers.router import router as drivers_router
from app.loan_products.router import driver_router as driver_loan_offers_router
from app.loan_products.router import router as loan_products_router
from app.loans.router import driver_router as driver_loans_router
from app.loans.router import router as loans_router
from app.payments.router import driver_router as driver_payments_router
from app.payments.router import station_router as station_bills_router
from app.referrals.router import driver_router as driver_referrals_router
from app.referrals.router import router as referrals_router
from app.station.router import router as demo_station_router
from app.tasks.router import days_router, rewards_router
from app.tasks.router import driver_router as driver_tasks_router
from app.tasks.router import router as tasks_router

app = FastAPI(
    title="Switch API",
    # Without this address, /docs and /redoc are turned off too.
    openapi_url="/openapi.json" if settings.api_docs else None,
)
app.include_router(auth_router)
app.include_router(banks_router)
app.include_router(branches_router)
app.include_router(cars_router)
app.include_router(photo_router)
app.include_router(driver_cars_router)
app.include_router(loan_products_router)
app.include_router(driver_loan_offers_router)
app.include_router(driver_loans_router)
app.include_router(loans_router)
app.include_router(driver_documents_router)
app.include_router(charging_router)
app.include_router(driver_charging_router)
app.include_router(tasks_router)
app.include_router(days_router)
app.include_router(driver_tasks_router)
app.include_router(rewards_router)
app.include_router(referrals_router)
app.include_router(driver_referrals_router)
app.include_router(station_bills_router)
app.include_router(driver_payments_router)
app.include_router(demo_station_router)
app.include_router(drivers_router)


@app.get("/health")
def health(db: Annotated[Session, Depends(get_db)]) -> dict[str, str]:
    """Public on purpose: reports only whether the API can reach the database."""
    try:
        db.execute(text("SELECT 1"))
    except OperationalError as error:
        raise HTTPException(status_code=503, detail="Database unavailable") from error
    return {"status": "ok", "database": "ok"}
