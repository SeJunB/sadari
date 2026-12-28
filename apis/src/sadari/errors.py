from enum import StrEnum


class ErrorCode(StrEnum):
    """Stable error codes for client-side localization."""

    DUPLICATE_PLAYER_NAME = "DUPLICATE_PLAYER_NAME"
    DUPLICATE_CATEGORY_NAME = "DUPLICATE_CATEGORY_NAME"
    INSUFFICIENT_PLAYERS = "INSUFFICIENT_PLAYERS"
    UNBALANCED_TEAMS = "UNBALANCED_TEAMS"
