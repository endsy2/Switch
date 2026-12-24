import uuid
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageOps, UnidentifiedImageError

from app.config import settings

MAX_UPLOAD_BYTES = 5 * 1024 * 1024
MAX_PIXELS = 50_000_000
MAX_SIDE = 1600


class InvalidPhoto(Exception):
    pass


def photo_path(name: str) -> Path:
    return settings.media_dir / "cars" / name


def save_photo(content: bytes) -> str:
    """Save an uploaded picture and return its new file name.

    The picture is redrawn as a new file. That removes hidden details such as the
    place it was taken, and anything in the upload that isn't really a picture.
    """
    try:
        with Image.open(BytesIO(content), formats=["JPEG", "PNG", "WEBP"]) as original:
            if original.width * original.height > MAX_PIXELS:
                raise InvalidPhoto
            picture = ImageOps.exif_transpose(original).convert("RGBA")
    except (UnidentifiedImageError, OSError, SyntaxError, ValueError) as error:
        raise InvalidPhoto from error
    except Image.DecompressionBombError as error:
        raise InvalidPhoto from error

    picture.thumbnail((MAX_SIDE, MAX_SIDE))
    # Put see-through pictures on white instead of black.
    background = Image.new("RGB", picture.size, "white")
    background.paste(picture, mask=picture.getchannel("A"))

    name = f"{uuid.uuid4().hex}.webp"
    path = photo_path(name)
    path.parent.mkdir(parents=True, exist_ok=True)
    background.save(path, "WEBP", quality=82)
    return name


def delete_photo(name: str) -> None:
    photo_path(name).unlink(missing_ok=True)
