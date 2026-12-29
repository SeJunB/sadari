"""Storage and retrieval of immutable game results."""

from threading import Lock
from typing import Protocol, override
from uuid import UUID

from sadari.models import GameResult


class GameResultAlreadyExistsError(Exception):
    """A game result with the supplied UUID already exists."""


class GameResultRepository(Protocol):
    """Store each game result once and look it up by UUID."""

    def get(self, id: UUID) -> GameResult | None:
        """Return the stored result, or None if the UUID is unknown."""
        ...

    def create(self, game_result: GameResult) -> None:
        """Store a new result without overwriting an existing one.

        Raise GameResultAlreadyExistsError if the UUID is already stored.
        """
        ...


class InMemoryGameResultRepository(GameResultRepository):
    """Keep results in memory for the lifetime of this repository instance."""

    def __init__(self) -> None:
        self._results: dict[UUID, GameResult] = {}
        self._lock = Lock()

    @override
    def get(self, id: UUID) -> GameResult | None:
        with self._lock:
            return self._results.get(id)

    @override
    def create(self, game_result: GameResult) -> None:
        # Check and insert together so concurrent requests cannot overwrite a result.
        with self._lock:
            if game_result.uuid in self._results:
                raise GameResultAlreadyExistsError(game_result.uuid)
            self._results[game_result.uuid] = game_result
