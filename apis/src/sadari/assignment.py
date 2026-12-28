"""Strategies for assigning players to teams."""

from random import SystemRandom
from typing import Protocol, override

from sadari.models import CategoryResult, Game, GameResult


class AssignmentStrategy(Protocol):
    """Assign every player exactly once while preserving team order."""

    def assign_players(self, game: Game) -> GameResult:
        """Return a balanced assignment for the supplied game."""
        ...


class RandomAssignmentStrategy(AssignmentStrategy):
    """Shuffle players and randomly choose which teams get an extra player."""

    @override
    def assign_players(self, game: Game) -> GameResult:
        rng = SystemRandom()
        players = list(game.players)
        rng.shuffle(players)
        base_size, remainder = divmod(len(players), len(game.categories))
        extra_teams = set(rng.sample(game.categories, remainder))

        results: list[CategoryResult] = []
        start = 0
        for category in game.categories:
            # Take the next unassigned players from the shuffled list, including
            # one extra for each team selected to share the remainder.
            size = base_size + 1 if category in extra_teams else base_size
            team = tuple(players[start : start + size])
            results.append(CategoryResult(category=category, players=team))
            start += size
        return GameResult(category_results=tuple(results))
