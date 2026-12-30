from contextlib import closing
from uuid import uuid4

import pytest

from sadari.api.dependencies import get_game_result_repository
from sadari.game_result_repository import (
    GameResultAlreadyExistsError,
    GameResultRepository,
)
from sadari.models import Category, CategoryResult, GameResult, Player


@pytest.fixture
def repository() -> GameResultRepository:
    return get_game_result_repository()


def make_result(name: str) -> GameResult:
    team = CategoryResult(category=Category(name="A"), players=(Player(name=name),))
    return GameResult(category_results=(team,))


def test_unknown_id_returns_none(repository: GameResultRepository):
    assert repository.get(uuid4()) is None


def test_get_returns_the_requested_result(repository: GameResultRepository):
    first = make_result("민수")
    second = make_result("지영")
    repository.create(first)
    repository.create(second)

    assert repository.get(first.uuid) == first
    assert repository.get(second.uuid) == second


def test_duplicate_id_preserves_original(repository: GameResultRepository):
    original = make_result("민수")
    repository.create(original)
    conflicting = GameResult(
        uuid=original.uuid, category_results=make_result("지영").category_results
    )

    with pytest.raises(GameResultAlreadyExistsError):
        repository.create(conflicting)

    assert repository.get(original.uuid) == original


def test_emulator_document_format():
    from google.cloud.firestore_v1 import Client

    from sadari.api.dependencies import settings
    from sadari.firestore_repository import FirestoreGameResultRepository

    if not settings.firestore_emulator_host:
        pytest.skip("Requires the local Firestore emulator")

    result = make_result("민수")
    with closing(Client(project=settings.firestore_project_id)) as client:
        repository = get_game_result_repository()
        assert isinstance(repository, FirestoreGameResultRepository)
        repository.create(result)
        document = client.collection("game_results").document(str(result.uuid))
        assert document.get().to_dict() == {
            "schema_version": 1,
            "created_at": result.created_at,
            "expires_at": result.expires_at,
            "category_results": result.model_dump(mode="json")["category_results"],
        }
