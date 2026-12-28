from contextlib import contextmanager

import pytest
from pydantic import ValidationError

from sadari.errors import ErrorCode
from sadari.models import Category, CategoryResult, Game, GameResult, Player

a, b = Category(name="노랑"), Category(name="파랑")
players = tuple(Player(name=name) for name in ["민수", "지영", "서준", "현우"])


@contextmanager
def raises_code(code: ErrorCode):
    with pytest.raises(ValidationError) as exc:
        yield
    assert [error["type"] for error in exc.value.errors()] == [code]


def test_duplicate_team_names():
    with raises_code(ErrorCode.DUPLICATE_CATEGORY_NAME):
        Game(players=players, categories=(a, Category(name=a.name)))


def test_duplicate_player_names():
    with raises_code(ErrorCode.DUPLICATE_PLAYER_NAME):
        Game(players=(players[0], Player(name="민수")), categories=(a,))


def test_fewer_players_than_teams():
    with raises_code(ErrorCode.INSUFFICIENT_PLAYERS):
        Game(players=players[:1], categories=(a, b))


def test_duplicate_player_within_team():
    with raises_code(ErrorCode.DUPLICATE_PLAYER_NAME):
        CategoryResult(category=a, players=(players[0], players[0]))


def test_duplicate_team_in_result():
    with raises_code(ErrorCode.DUPLICATE_CATEGORY_NAME):
        GameResult(
            category_results=(
                CategoryResult(category=a, players=players[:2]),
                CategoryResult(category=a, players=players[2:]),
            )
        )


def test_player_assigned_to_multiple_teams():
    with raises_code(ErrorCode.DUPLICATE_PLAYER_NAME):
        GameResult(
            category_results=(
                CategoryResult(category=a, players=players[:2]),
                CategoryResult(category=b, players=players[1:3]),
            )
        )


def test_team_sizes_differ_by_two():
    with raises_code(ErrorCode.UNBALANCED_TEAMS):
        GameResult(
            category_results=(
                CategoryResult(category=a, players=players[:3]),
                CategoryResult(category=b, players=players[3:]),
            )
        )


def test_all_but_one_team_can_have_an_extra_player():
    GameResult(
        category_results=(
            CategoryResult(category=a, players=players[:2]),
            CategoryResult(category=b, players=players[2:]),
            CategoryResult(
                category=Category(name="초록"), players=(Player(name="유진"),)
            ),
        )
    )
