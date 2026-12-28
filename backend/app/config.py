from decimal import Decimal
from pathlib import Path

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import URL

PROJECT_ROOT = Path(__file__).resolve().parents[2]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=PROJECT_ROOT / ".env", extra="ignore")

    postgres_user: str
    postgres_password: str
    postgres_db: str
    postgres_host: str = "127.0.0.1"
    postgres_port: int = 5440
    # Off unless asked for, because the docs list every endpoint.
    api_docs: bool = False
    # Uploaded pictures. In Docker this is /srv/media, kept in its own volume.
    media_dir: Path = PROJECT_ROOT / "media"
    # Drivers' documents. Never show anything in here without checking who asks.
    # In Docker this is /srv/private, also in its own volume.
    private_dir: Path = PROJECT_ROOT / "private"
    # Locks those documents. If it is lost, they can never be opened again.
    documents_key: str
    # US dollars for fast charging, used to estimate savings. 1,350 riel is the most
    # stations could charge from July 2025.
    charging_price_per_kwh: Decimal = Field(default=Decimal("0.3375"), gt=0)
    # Charging stations send this with every bill, so nobody else can make one.
    station_key: str = Field(min_length=32)
    # Opens a bill in the driver app. The bill's id goes after it.
    pay_link: str = "https://switch.komnottra.org/pay/"

    @property
    def database_url(self) -> URL:
        return URL.create(
            "postgresql+psycopg",
            username=self.postgres_user,
            password=self.postgres_password,
            host=self.postgres_host,
            port=self.postgres_port,
            database=self.postgres_db,
        )


settings = Settings()
