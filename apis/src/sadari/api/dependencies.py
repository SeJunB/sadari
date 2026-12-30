"""Dependency providers for the game API."""

from typing import Annotated

from fastapi import Depends
from google.cloud.firestore_v1 import Client

from sadari.assignment import AssignmentStrategy, RandomAssignmentStrategy
from sadari.config import Environment, Settings
from sadari.firestore_repository import FirestoreGameResultRepository
from sadari.game_result_repository import (
    GameResultRepository,
    InMemoryGameResultRepository,
)
from sadari.game_service import GameService


def build_repository(settings: Settings) -> GameResultRepository:
    if (
        settings.environment == Environment.LOCAL
        and not settings.firestore_emulator_host
    ):
        return InMemoryGameResultRepository()
    # The SDK reads FIRESTORE_EMULATOR_HOST directly from the environment.
    return FirestoreGameResultRepository(Client(project=settings.firestore_project_id))


settings = Settings()
_repository = build_repository(settings)


def get_game_result_repository() -> GameResultRepository:
    return _repository


def get_assignment_strategy() -> AssignmentStrategy:
    return RandomAssignmentStrategy()


def get_game_service(
    strategy: Annotated[AssignmentStrategy, Depends(get_assignment_strategy)],
    repository: Annotated[GameResultRepository, Depends(get_game_result_repository)],
) -> GameService:
    return GameService(
        strategy, repository, retention_days=settings.game_result_retention_days
    )
