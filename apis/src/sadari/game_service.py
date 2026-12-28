"""Game creation independent of the HTTP layer."""

from sadari.assignment import AssignmentStrategy
from sadari.models import Game, GameResult


class GameService:
    """Coordinate game creation using the supplied assignment strategy."""

    def __init__(self, assignment_strategy: AssignmentStrategy):
        self._assignment_strategy = assignment_strategy

    def create_game(self, game: Game) -> GameResult:
        return self._assignment_strategy.assign_players(game)
