# For development on this computer. Going online will need a separate production setup.
FROM python:3.13-slim

COPY --from=ghcr.io/astral-sh/uv:0.12.3 /uv /usr/local/bin/uv

# Packages live outside /srv/backend so they never mix with the .venv on your computer.
ENV UV_PROJECT_ENVIRONMENT=/opt/venv \
    UV_LINK_MODE=copy \
    PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /srv/backend

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-cache

COPY app ./app
COPY tests ./tests

RUN useradd --uid 1000 --create-home app
USER app

CMD ["fastapi", "dev", "app/main.py", "--host", "0.0.0.0", "--port", "8010"]
