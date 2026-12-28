from logging.config import fileConfig

from alembic import context

# Import every models file here, so migrations know about its tables.
from app.auth import models as auth_models  # noqa: F401
from app.banks import models as banks_models  # noqa: F401
from app.branches import models as branches_models  # noqa: F401
from app.cars import models as cars_models  # noqa: F401
from app.charging import models as charging_models  # noqa: F401
from app.database import Base, engine
from app.documents import models as documents_models  # noqa: F401
from app.drivers import models as drivers_models  # noqa: F401
from app.loan_products import models as loan_products_models  # noqa: F401
from app.loans import models as loans_models  # noqa: F401
from app.payments import models as payments_models  # noqa: F401
from app.station import models as station_models  # noqa: F401
from app.tasks import models as tasks_models  # noqa: F401
from app.wallet import models as wallet_models  # noqa: F401

if context.config.config_file_name:
    fileConfig(context.config.config_file_name, disable_existing_loggers=False)

with engine.connect() as connection:
    context.configure(connection=connection, target_metadata=Base.metadata)
    with context.begin_transaction():
        context.run_migrations()
