"""FastAPI application for Sadari."""

from fastapi import FastAPI
from fastapi.exceptions import RequestValidationError

from sadari.api.exception_handlers import (
    game_creation_exception_handler,
    game_result_not_found_handler,
    validation_exception_handler,
)
from sadari.api.game_results import router as game_results_router
from sadari.api.games import router as games_router
from sadari.game_service import GameCreationError, GameResultNotFoundError

app = FastAPI(title="Sadari API", version="1.0.0")
app.exception_handler(RequestValidationError)(validation_exception_handler)
app.exception_handler(GameCreationError)(game_creation_exception_handler)
app.exception_handler(GameResultNotFoundError)(game_result_not_found_handler)
app.include_router(game_results_router, prefix="/api/v1")
app.include_router(games_router, prefix="/api/v1")
