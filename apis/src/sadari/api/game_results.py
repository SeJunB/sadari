"""Public access to shared game results."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response

from sadari.api.dependencies import get_game_service
from sadari.api.exception_handlers import ErrorResponse
from sadari.game_service import GameService
from sadari.models import GameResult

router = APIRouter(prefix="/game-results", tags=["Game results"])


@router.get(
    "/{id}",
    operation_id="getGameResult",
    responses={
        404: {"model": ErrorResponse, "description": "Game result not found"},
        422: {"model": ErrorResponse, "description": "Invalid game result UUID"},
    },
)
def get_game_result(
    id: UUID,
    response: Response,
    service: Annotated[GameService, Depends(get_game_service)],
) -> GameResult:
    """Return the stored team assignment to anyone with its UUID."""
    # Ask browsers and shared proxies not to cache participant names so a
    # cached copy cannot be served after the result is removed from storage.
    response.headers["Cache-Control"] = "no-store"
    return service.get_game_result(id)
