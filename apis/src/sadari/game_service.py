"""Game creation independent of the HTTP layer."""

from sadari.assignment import AssignmentStrategy
from sadari.game_result_repository import (
    GameResultAlreadyExistsError,
    GameResultRepository,
)
from sadari.models import Game, GameResult


class GameCreationError(Exception):
    """The server could not store a generated game result."""


class GameService:
    """Generate and store a game result before returning it."""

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
