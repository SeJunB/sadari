from collections import Counter
from unittest.mock import patch

import pytest

from sadari.assignment import AssignmentStrategy, RandomAssignmentStrategy
from sadari.models import Category, Game, Player


@pytest.mark.parametrize("count", [1, 2, 3, 4, 10])
def test_balanced_assignment(count: int):
    game = Game(
        players=tuple(Player(name=str(i)) for i in range(10)),
        categories=tuple(Category(name=f"{i}팀") for i in range(count)),
    )
    strategy: AssignmentStrategy = RandomAssignmentStrategy()
    teams = strategy.assign_players(game).category_results

    assert tuple(team.category for team in teams) == game.categories
    assert Counter(p for team in teams for p in team.players) == Counter(game.players)
    size, extra = divmod(len(game.players), count)
    # Exactly 'extra' teams get one more player. Sort because any team can be chosen.
    assert sorted(len(team.players) for team in teams) == (
        [size] * (count - extra) + [size + 1] * extra
    )


def test_shuffle_and_extra_players_follow_random_selection():
    players = tuple(
        Player(name=name) for name in ("민수", "지영", "서준", "현우", "유진")
    )
    categories = tuple(Category(name=name) for name in ("A", "B", "C"))
    game = Game(players=players, categories=categories)
    with patch("sadari.assignment.SystemRandom") as random_class:
        rng = random_class.return_value
        rng.shuffle.side_effect = list.reverse
        rng.sample.return_value = [categories[2], categories[1]]
        result = RandomAssignmentStrategy().assign_players(game)

    rng.sample.assert_called_once_with(categories, 2)
    # The mock reverses the players and selects C and B for extras. In team
    # order, A takes the first player, B the next two, and C the last two.
    assert [team.players for team in result.category_results] == [
        (players[4],),
        (players[3], players[2]),
        (players[1], players[0]),
    ]
