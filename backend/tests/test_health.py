from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.database import get_db
from app.main import app


def test_health_when_database_is_up():
    response = TestClient(app).get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok"}


def test_health_when_database_is_down():
    # Port 1 has nothing listening, so the connection is refused immediately.
    broken_engine = create_engine("postgresql+psycopg://x:x@127.0.0.1:1/x")

    def broken_db():
        with Session(broken_engine) as db:
            yield db

    app.dependency_overrides[get_db] = broken_db
    try:
        response = TestClient(app).get("/health")
    finally:
        app.dependency_overrides.clear()

    assert response.status_code == 503
    assert response.json() == {"detail": "Database unavailable"}
