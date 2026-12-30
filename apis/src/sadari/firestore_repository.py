"""Persist one immutable assignment per UUID in Firestore."""

from uuid import UUID

from google.api_core.exceptions import Conflict
from google.cloud.firestore_v1 import Client

from sadari.game_result_repository import GameResultAlreadyExistsError
from sadari.models import GameResult


class FirestoreGameResultRepository:
    """Use atomic document creation to prevent overwriting shared links."""

    def __init__(self, client: Client):
        self._results = client.collection("game_results")

    def create(self, game_result: GameResult) -> None:
        data = game_result.model_dump(mode="json", include={"category_results"})
        data["created_at"] = game_result.created_at
        data["expires_at"] = game_result.expires_at
        data["schema_version"] = 1
        try:
            self._results.document(str(game_result.uuid)).create(data)
        except Conflict as exc:
            raise GameResultAlreadyExistsError(game_result.uuid) from exc

    def get(self, id: UUID) -> GameResult | None:
        data = self._results.document(str(id)).get().to_dict()
        if data is None:
            return None
        if data.pop("schema_version", None) != 1:
            raise ValueError("Unsupported game result schema")
        return GameResult.model_validate({**data, "uuid": id})
