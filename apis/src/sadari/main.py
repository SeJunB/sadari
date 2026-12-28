"""FastAPI application for Sadari."""

from fastapi import FastAPI
from fastapi.exceptions import RequestValidationError

from sadari.api.exception_handlers import validation_exception_handler
from sadari.api.games import router as games_router

app = FastAPI(title="Sadari API", version="1.0.0")
app.exception_handler(RequestValidationError)(validation_exception_handler)
app.include_router(games_router, prefix="/api/v1")
