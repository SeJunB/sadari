"""Dependency providers for the game API."""

from typing import Annotated

from fastapi import Depends

from sadari.assignment import AssignmentStrategy, RandomAssignmentStrategy
from sadari.game_service import GameService


def get_assignment_strategy() -> AssignmentStrategy:
    return RandomAssignmentStrategy()


def get_game_service(
    strategy: Annotated[AssignmentStrategy, Depends(get_assignment_strategy)],
) -> GameService:
    return GameService(strategy)
