from uuid import uuid4

from fastapi.testclient import TestClient

from sadari.errors import ErrorCode
from sadari.main import app

client = TestClient(app)
path = "/api/v1/game-results"


def test_shared_result_matches_original_assignment():
    created = client.post(
        "/api/v1/games",
        json={
            "players": [{"name": name} for name in ("민수", "지영", "서준")],
            "categories": [{"name": "A"}, {"name": "B"}],
        },
    )
    assert created.status_code == 201
    original = created.json()
    with TestClient(app) as viewer:
        response = viewer.get(f"{path}/{original['uuid']}")
    assert response.status_code == 200
    assert response.json() == original
    assert response.headers["Cache-Control"] == "no-store"


def test_unknown_result():
    response = client.get(f"{path}/{uuid4()}")
    assert response.status_code == 404
    (error,) = response.json()["errors"]
    assert error["code"] == ErrorCode.GAME_RESULT_NOT_FOUND


def test_invalid_result_id():
    response = client.get(f"{path}/invalid-id")
    assert response.status_code == 422
    (error,) = response.json()["errors"]
    assert error["code"] == ErrorCode.INVALID_REQUEST
    assert error["message"] == "Invalid request."
