from uuid import uuid4

import pytest

from sadari.game_result_repository import (
    GameResultAlreadyExistsError,
    GameResultRepository,
    InMemoryGameResultRepository,
)
from sadari.models import Category, CategoryResult, GameResult, Player


@pytest.fixture
def repository() -> GameResultRepository:
    return InMemoryGameResultRepository()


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
