"""HTTP endpoints for games."""

from typing import Annotated

from fastapi import APIRouter, Depends, status

from sadari.api.dependencies import get_game_service
from sadari.api.exception_handlers import ErrorResponse
from sadari.game_service import GameService
from sadari.models import Game, GameResult

router = APIRouter(prefix="/games", tags=["Games"])


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    operation_id="createGame",
    responses={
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
    Results are stored in memory until the server process exits.
    """
    return service.create_game(game)
