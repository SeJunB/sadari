"""Domain models for a game and its saved team assignment."""

from datetime import UTC, datetime, timedelta
from typing import Annotated, Self
from uuid import UUID, uuid4

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field, model_validator
from pydantic_core import PydanticCustomError

from sadari.errors import ErrorCode


class _Model(BaseModel):
    """Base class for immutable game data that rejects unknown fields."""

    model_config = ConfigDict(frozen=True, extra="forbid")


Name = Annotated[str, Field(pattern=r"\S")]


class Player(_Model):
    """A participant identified by a nonblank name within a game."""

    name: Name


class Category(_Model):
    """A team identified by a nonblank name within a game."""

    name: Name


def _validate_players(players: tuple[Player, ...]) -> None:
    if len(set(players)) != len(players):
        raise PydanticCustomError(
            ErrorCode.DUPLICATE_PLAYER_NAME.value, "Player names must be unique"
        )


def _validate_categories(categories: tuple[Category, ...]) -> None:
    if len(set(categories)) != len(categories):
        raise PydanticCustomError(
            ErrorCode.DUPLICATE_CATEGORY_NAME.value, "Team names must be unique"
        )


class Game(_Model):
    """The players and teams supplied before assignment.

    Player names must be unique, and team names must be unique. A game
    needs at least one team and enough players to fill every team.
    """

    players: tuple[Player, ...] = Field(max_length=200)
    categories: tuple[Category, ...] = Field(min_length=1, max_length=200)

    @model_validator(mode="after")
    def validate_roster(self) -> Self:
        # Limit only new submissions so older stored assignments remain readable.
        if any(len(item.name) > 64 for item in (*self.players, *self.categories)):
            raise PydanticCustomError(
                ErrorCode.INVALID_REQUEST.value, "Names cannot exceed 64 characters."
            )
        _validate_categories(self.categories)
        _validate_players(self.players)
        if len(self.players) < len(self.categories):
            raise PydanticCustomError(
                ErrorCode.INSUFFICIENT_PLAYERS.value,
                "The number of players cannot be less than the number of teams.",
            )
        return self


class CategoryResult(_Model):
    """One team's roster of one or more players with unique names."""

    category: Category
    players: tuple[Player, ...] = Field(min_length=1)

    @model_validator(mode="after")
    def validate_players(self) -> Self:
        _validate_players(self.players)
        return self


class GameResult(_Model):
    """A completed assignment identified by a UUID and creation time.

    Each team and player name may appear only once across the assignment.
    Team sizes differ by at most one. New results default to a random UUID
    and the current UTC time.
    """

    category_results: tuple[CategoryResult, ...] = Field(min_length=1)
    uuid: UUID = Field(default_factory=uuid4)
    created_at: AwareDatetime = Field(default_factory=lambda: datetime.now(UTC))
    # Earlier documents carry only created_at. Preserve the original deadline.
    expires_at: AwareDatetime = Field(
        default_factory=lambda data: data["created_at"] + timedelta(days=7)
    )

    @model_validator(mode="after")
    def validate_assignment(self) -> Self:
        results = self.category_results
        _validate_categories(tuple(result.category for result in results))
        _validate_players(
            tuple(player for result in results for player in result.players)
        )
        sizes = [len(result.players) for result in results]
        # For n players and t teams, q, r = divmod(n, t). Each team gets q
        # players, and r distinct teams get one extra. Since 0 <= r < t,
        # even at r = t - 1 one team still has q players. Therefore, the largest and
        # smallest sizes differ by 0 when r = 0 and by 1 otherwise.
        if max(sizes) - min(sizes) > 1:
            raise PydanticCustomError(
                ErrorCode.UNBALANCED_TEAMS.value,
                "Team sizes must differ by at most one",
            )
        return self
