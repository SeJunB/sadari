"""Dependency providers for the game API."""

from typing import Annotated

from fastapi import Depends

from sadari.assignment import AssignmentStrategy, RandomAssignmentStrategy
from sadari.game_result_repository import (
    GameResultRepository,
    InMemoryGameResultRepository,
)
from sadari.game_service import GameService

# Share one store across requests in this process.
_repository = InMemoryGameResultRepository()


def get_game_result_repository() -> GameResultRepository:
    return _repository


def get_assignment_strategy() -> AssignmentStrategy:
    return RandomAssignmentStrategy()


def get_game_service(
    strategy: Annotated[AssignmentStrategy, Depends(get_assignment_strategy)],
    repository: Annotated[GameResultRepository, Depends(get_game_result_repository)],
) -> GameService:
    return GameService(strategy, repository)
