import os

# Tests use their own database, so they can never touch real data.
os.environ["POSTGRES_DB"] = "switch_test"
# Test what real users get, even if API_DOCS is on in .env.
os.environ["API_DOCS"] = "false"
# Not the real key: this one is only 32 zero bytes.
os.environ["DOCUMENTS_KEY"] = "A" * 43 + "="
os.environ["STATION_KEY"] = "only-for-tests-" * 3

from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.auth import service
from app.config import settings
from app.database import engine, get_db
from app.main import app

ALEMBIC_INI = Path(__file__).resolve().parents[1] / "alembic.ini"
PASSWORD = "correct horse battery"


@pytest.fixture(scope="session")
def alembic_config():
    return Config(ALEMBIC_INI)


@pytest.fixture(scope="session", autouse=True)
def test_database(alembic_config):
    assert settings.postgres_db == "switch_test"
    server = create_engine(
        settings.database_url.set(database="postgres"), isolation_level="AUTOCOMMIT"
    )
    with server.connect() as connection:
        connection.execute(text("DROP DATABASE IF EXISTS switch_test WITH (FORCE)"))
        connection.execute(text("CREATE DATABASE switch_test"))
    command.upgrade(alembic_config, "head")


@pytest.fixture(autouse=True)
def media_dir(tmp_path, monkeypatch):
    """Uploads go to a temporary folder."""
    monkeypatch.setattr(settings, "media_dir", tmp_path)
    return tmp_path


@pytest.fixture(autouse=True)
def private_dir(tmp_path, monkeypatch):
    """So do drivers' documents."""
    folder = tmp_path / "private"
    monkeypatch.setattr(settings, "private_dir", folder)
    return folder


@pytest.fixture
def db():
    """A database session whose changes are all undone after the test."""
    with engine.connect() as connection:
        transaction = connection.begin()
        with Session(connection, join_transaction_mode="create_savepoint") as session:
            yield session
        transaction.rollback()


@pytest.fixture
def client(db):
    app.dependency_overrides[get_db] = lambda: db
    yield TestClient(app)
    app.dependency_overrides.clear()


@pytest.fixture
def admin(db):
    return service.create_admin(db, "admin@example.com", "Test Admin", PASSWORD)
