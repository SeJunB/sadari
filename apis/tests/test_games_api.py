import json

import pytest
from fastapi.testclient import TestClient

from sadari.api.dependencies import get_game_result_repository
from sadari.errors import ErrorCode
from sadari.game_result_repository import (
    GameResultAlreadyExistsError,
    InMemoryGameResultRepository,
)
from sadari.main import app
from sadari.models import GameResult

client = TestClient(app)
path = "/api/v1/games"


def payload(players: list[str], teams: list[str]):
    return {
        "players": [{"name": name} for name in players],
        "categories": [{"name": name} for name in teams],
    }


def test_create_game():
    names = ["민수", "지영", "서준"]
    response = client.post(path, json=payload(names, ["A", "B"]))
    assert response.status_code == 201
    result = GameResult.model_validate(response.json())
    assert get_game_result_repository().get(result.uuid) == result
    teams = result.category_results
    assert [team.category.name for team in teams] == ["A", "B"]
    assert sorted(p.name for t in teams for p in t.players) == sorted(names)


@pytest.mark.parametrize(
    "body, code",
    [
        (payload(["민수", "민수"], ["A"]), ErrorCode.DUPLICATE_PLAYER_NAME),
        (payload(["민수", "지영"], ["A", "A"]), ErrorCode.DUPLICATE_CATEGORY_NAME),
        (payload(["민수"], ["A", "B"]), ErrorCode.INSUFFICIENT_PLAYERS),
        (payload(["민수"], []), ErrorCode.INVALID_REQUEST),
    ],
)
def test_validation_errors_exclude_input(body, code):
    response = client.post(path, json=body)
    assert response.status_code == 422
    (error,) = response.json()["errors"]
    assert error["code"] == code
    assert error["message"]
    assert "민수" not in response.text
    assert set(error) == {"code", "message"}


def test_missing_fields_produce_one_generic_error():
    response = client.post(path, json={})
    assert response.status_code == 422
    (error,) = response.json()["errors"]
    assert error["code"] == ErrorCode.INVALID_REQUEST
    assert error["message"] == "Invalid request."


def test_duplicate_result_id_stays_internal(monkeypatch, capsys):
    class ConflictingRepository(InMemoryGameResultRepository):
        def create(self, game_result: GameResult) -> None:
            raise GameResultAlreadyExistsError(game_result.uuid)

    monkeypatch.setitem(
        app.dependency_overrides, get_game_result_repository, ConflictingRepository
    )
    response = client.post(path, json=payload(["민수"], ["A"]))
    assert response.status_code == 500
    assert response.json() == {
        "errors": [{"code": "INTERNAL_ERROR", "message": "Unable to create game."}]
    }
    entry = json.loads(capsys.readouterr().out)
    assert entry["exception"] == "GameCreationError"
    assert entry["request_id"] == response.headers["x-request-id"]
    assert "GameResultAlreadyExistsError" in entry["message"]
