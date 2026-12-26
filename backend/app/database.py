import enum
from collections.abc import Iterator

from sqlalchemy import Enum, MetaData, create_engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.config import settings

engine = create_engine(
    settings.database_url,
    pool_pre_ping=True,
    connect_args={"connect_timeout": 3},
)
SessionLocal = sessionmaker(bind=engine)


class Base(DeclarativeBase):
    # Predictable names, so later migrations can change these rules.
    metadata = MetaData(
        naming_convention={
            "ix": "ix_%(column_0_label)s",
            "uq": "uq_%(table_name)s_%(column_0_name)s",
            "ck": "ck_%(table_name)s_%(constraint_name)s",
            "fk": "fk_%(table_name)s_%(column_0_name)s_%(referred_table_name)s",
            "pk": "pk_%(table_name)s",
        }
    )


def text_enum(values: type[enum.StrEnum], name: str) -> Enum:
    """Stored as normal text, with a check that only these values are allowed."""
    return Enum(
        values,
        name=name,
        native_enum=False,
        create_constraint=True,
        length=20,
        values_callable=lambda types: [type_.value for type_ in types],
    )


def get_db() -> Iterator[Session]:
    with SessionLocal() as db:
        yield db
