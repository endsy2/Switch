import uuid
from collections.abc import Sequence
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.auth.dependencies import require_admin
from app.cars import photos, service
from app.cars.models import Car
from app.cars.schemas import CarCreate, CarResponse, CarUpdate, DriverCarResponse
from app.database import get_db
from app.drivers.dependencies import CurrentDriver, get_current_driver
from app.photos import InvalidPhoto

Database = Annotated[Session, Depends(get_db)]

# Every route on this router is for admins only.
router = APIRouter(prefix="/cars", tags=["cars"], dependencies=[Depends(require_admin)])
# Every route on this router is for drivers only.
driver_router = APIRouter(
    prefix="/driver/cars", tags=["driver"], dependencies=[Depends(get_current_driver)]
)
# Car pictures aren't secret, and the driver app needs to show them.
photo_router = APIRouter(prefix="/car-photos", tags=["cars"])


def not_found() -> HTTPException:
    return HTTPException(status.HTTP_404_NOT_FOUND, detail="Car not found")


def already_exists() -> HTTPException:
    return HTTPException(
        status.HTTP_409_CONFLICT,
        detail="A car with that brand, model and year already exists",
    )


@router.get("", response_model=list[CarResponse])
def list_cars(db: Database) -> Sequence[Car]:
    return service.list_cars(db)


@router.post("", response_model=CarResponse, status_code=status.HTTP_201_CREATED)
def create_car(body: CarCreate, db: Database) -> Car:
    try:
        return service.create_car(db, body)
    except service.CarAlreadyExists as error:
        raise already_exists() from error


@router.patch("/{car_id}", response_model=CarResponse)
def update_car(car_id: uuid.UUID, body: CarUpdate, db: Database) -> Car:
    try:
        return service.update_car(db, car_id, body)
    except service.CarNotFound as error:
        raise not_found() from error
    except service.CarAlreadyExists as error:
        raise already_exists() from error


@router.put("/{car_id}/photo", response_model=CarResponse)
def upload_photo(car_id: uuid.UUID, photo: UploadFile, db: Database) -> Car:
    content = photo.file.read(photos.MAX_UPLOAD_BYTES + 1)
    if len(content) > photos.MAX_UPLOAD_BYTES:
        raise HTTPException(
            status.HTTP_413_CONTENT_TOO_LARGE, detail="The photo is larger than 5 MB"
        )
    try:
        return service.replace_photo(db, car_id, content)
    except service.CarNotFound as error:
        raise not_found() from error
    except InvalidPhoto as error:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="The photo must be a JPEG, PNG or WebP picture",
        ) from error


@driver_router.get("")
def list_visible_cars(driver: CurrentDriver, db: Database) -> list[DriverCarResponse]:
    return service.list_visible_cars(db, driver)


@photo_router.get("/{name}", response_class=FileResponse)
def show_photo(
    name: Annotated[str, Path(pattern=r"^[0-9a-f]{32}\.webp$")],
) -> FileResponse:
    """Public: car pictures only."""
    path = photos.photo_path(name)
    if not path.is_file():
        raise HTTPException(status.HTTP_404_NOT_FOUND, detail="Photo not found")
    # A new photo always gets a new name, so this one never changes.
    return FileResponse(
        path,
        media_type="image/webp",
        headers={"Cache-Control": "public, max-age=31536000, immutable"},
    )
