import uuid
from pathlib import Path

from app.config import settings
from app.photos import redraw

MAX_UPLOAD_BYTES = 5 * 1024 * 1024
MAX_SIDE = 1600


def photo_path(name: str) -> Path:
    return settings.media_dir / "cars" / name


def save_photo(content: bytes) -> str:
    """Save an uploaded picture and return its new file name."""
    picture = redraw(content, MAX_SIDE)
    name = f"{uuid.uuid4().hex}.webp"
    path = photo_path(name)
    path.parent.mkdir(parents=True, exist_ok=True)
    picture.save(path, "WEBP", quality=82)
    return name


def delete_photo(name: str) -> None:
    photo_path(name).unlink(missing_ok=True)
