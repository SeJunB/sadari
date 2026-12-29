"""Game creation and retrieval independent of the HTTP layer."""

from uuid import UUID

from sadari.assignment import AssignmentStrategy
from sadari.game_result_repository import (
    GameResultAlreadyExistsError,
    GameResultRepository,
)
from sadari.models import Game, GameResult


class GameCreationError(Exception):
    """The server could not store a generated game result."""


class GameResultNotFoundError(Exception):
    """No stored game result matches the requested UUID."""


class GameService:
    """Create and retrieve game results."""

    def __init__(
        self, assignment_strategy: AssignmentStrategy, repository: GameResultRepository
    ):
        self._assignment_strategy = assignment_strategy
        self._repository = repository

    def create_game(self, game: Game) -> GameResult:
        result = self._assignment_strategy.assign_players(game)
        try:
            self._repository.create(result)
        except GameResultAlreadyExistsError as exc:
            # The server chose this UUID, so the caller cannot resolve the conflict.
            raise GameCreationError from exc
        return result

    def get_game_result(self, id: UUID) -> GameResult:
        """Return the original assignment without generating a new one."""
        result = self._repository.get(id)
        if result is None:
            raise GameResultNotFoundError(id)
        return result
