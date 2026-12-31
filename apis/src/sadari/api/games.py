"""HTTP endpoints for games."""

from typing import Annotated

from fastapi import APIRouter, Depends, status

from sadari.api.app_check import require_app_check
from sadari.api.dependencies import get_game_service
from sadari.api.exception_handlers import ErrorResponse
from sadari.game_service import GameService
from sadari.models import Game, GameResult

router = APIRouter(prefix="/games", tags=["Games"])


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    operation_id="createGame",
    dependencies=[Depends(require_app_check)],
    responses={
        403: {"model": ErrorResponse, "description": "App verification failed"},
        413: {"model": ErrorResponse, "description": "Request exceeds 128 KiB"},
        422: {"model": ErrorResponse, "description": "Invalid game request"},
        500: {"model": ErrorResponse, "description": "Game creation failed"},
    },
)
def create_game(
    game: Game,
    service: Annotated[GameService, Depends(get_game_service)],
) -> GameResult:
    """Assign each player once, preserving team order.

    Team sizes differ by at most one. Each request generates a new assignment.
    Use the returned UUID to retrieve the original assignment.
    """
    return service.create_game(game)
