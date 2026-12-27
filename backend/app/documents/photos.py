import uuid
from io import BytesIO
from pathlib import Path

from cryptography.fernet import Fernet

from app.config import settings
from app.photos import redraw

MAX_UPLOAD_BYTES = 10 * 1024 * 1024
# Bigger and sharper than a car's photo, so the bank can read small text.
MAX_SIDE = 2400

# Locks and unlocks the photos. The backend doesn't start with a key that can't work.
fernet = Fernet(settings.documents_key)


def photo_path(name: str) -> Path:
    return settings.private_dir / "documents" / name


def save_photo(content: bytes) -> str:
    """Lock an uploaded picture and save it. Returns its new file name."""
    picture = redraw(content, MAX_SIDE)
    name = f"{uuid.uuid4().hex}.webp"
    path = photo_path(name)
    # 700: other accounts on this computer can't open the folder.
    settings.private_dir.mkdir(mode=0o700, parents=True, exist_ok=True)
    path.parent.mkdir(mode=0o700, exist_ok=True)
    # Made in memory, so only the locked photo is written to the folder.
    memory = BytesIO()
    picture.save(memory, "WEBP", quality=90)
    path.write_bytes(fernet.encrypt(memory.getvalue()))
    return name


def open_photo(name: str) -> bytes:
    """Unlock a photo. Fails if the key is wrong or the file was changed."""
    return fernet.decrypt(photo_path(name).read_bytes())


def delete_photo(name: str) -> None:
    photo_path(name).unlink(missing_ok=True)
