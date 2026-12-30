"""Game creation and retrieval independent of the HTTP layer."""

from datetime import UTC, datetime, timedelta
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
        self,
        assignment_strategy: AssignmentStrategy,
        repository: GameResultRepository,
        *,
        retention_days: int = 7,
    ):
        self._assignment_strategy = assignment_strategy
        self._repository = repository
        self._retention = timedelta(days=retention_days)

    def create_game(self, game: Game) -> GameResult:
        result = self._assignment_strategy.assign_players(game)
        result = result.model_copy(
            update={"expires_at": result.created_at + self._retention}
        )
        try:
            self._repository.create(result)
        except GameResultAlreadyExistsError as exc:
            # The server chose this UUID, so the caller cannot resolve the conflict.
            raise GameCreationError from exc
        return result

    def get_game_result(self, id: UUID) -> GameResult:
        """Return the original assignment without generating a new one."""
        result = self._repository.get(id)
        # Firestore TTL deletion is asynchronous. Enforce the deadline on reads.
        if result is None or result.expires_at <= datetime.now(UTC):
            raise GameResultNotFoundError(id)
        return result
