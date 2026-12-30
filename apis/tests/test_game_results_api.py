from datetime import datetime, timedelta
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
    assert datetime.fromisoformat(original["expires_at"]) - datetime.fromisoformat(
        original["created_at"]
    ) == timedelta(days=7)
    assert "공유 링크 만료일" in client.get(f"/game-results/{original['uuid']}").text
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


def test_expired_result_is_hidden_before_storage_cleanup():
    from datetime import UTC, datetime, timedelta

    from sadari.api.dependencies import get_game_result_repository
    from sadari.models import Category, CategoryResult, GameResult, Player

    team = CategoryResult(category=Category(name="A"), players=(Player(name="민수"),))
    expired = GameResult(
        category_results=(team,), created_at=datetime.now(UTC) - timedelta(days=8)
    )
    repository = get_game_result_repository()
    repository.create(expired)
    for prefix in (path, "/game-results"):
        response = client.get(f"{prefix}/{expired.uuid}")
        assert response.status_code == 404
        assert "민수" not in response.text
    assert repository.get(expired.uuid) == expired


def test_changing_retention_does_not_extend_existing_links(monkeypatch):
    from sadari.api.dependencies import settings

    game = {"players": [{"name": "민수"}], "categories": [{"name": "A"}]}
    monkeypatch.setattr(settings, "game_result_retention_days", 2)
    result = client.post("/api/v1/games", json=game).json()
    deadline = datetime.fromisoformat(result["expires_at"])
    assert deadline - datetime.fromisoformat(result["created_at"]) == timedelta(days=2)

    monkeypatch.setattr(settings, "game_result_retention_days", 10)
    assert client.get(f"{path}/{result['uuid']}").json() == result
