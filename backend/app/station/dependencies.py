import secrets
from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials

from app.auth.dependencies import bearer
from app.config import settings


def require_station(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
) -> None:
    """Only a station's own server knows the key. Later, each company has its own."""
    sent = credentials.credentials if credentials else ""
    # Takes the same time for every wrong key, so it gives no hints.
    if not secrets.compare_digest(sent.encode(), settings.station_key.encode()):
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED,
            detail="Wrong station key",
            headers={"WWW-Authenticate": "Bearer"},
        )
