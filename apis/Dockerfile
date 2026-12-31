FROM python:3.12-slim AS build
COPY --from=ghcr.io/astral-sh/uv:0.13.15 /uv /bin/uv
WORKDIR /app
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-dev --no-install-project
COPY src src
RUN uv sync --locked --no-dev --no-editable

FROM python:3.12-slim
WORKDIR /app
COPY --from=build /app/.venv .venv
ENV PORT=8080 PYTHONDONTWRITEBYTECODE=1
USER 10001:10001
CMD ["sh", "-c", "exec .venv/bin/uvicorn sadari.main:app --no-access-log --host 0.0.0.0 --port $PORT"]
