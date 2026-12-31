import pytest
from fastapi.testclient import TestClient

from sadari.config import PROJECTS, Environment, Settings
from sadari.main import app, create_app
from sadari.request_limits import MAX_BODY_BYTES


@pytest.fixture
def production(monkeypatch):
    config = Settings(
        environment=Environment.PROD,
        firestore_project_id=PROJECTS[Environment.PROD],
        firestore_emulator_host=None,
        firebase_android_app_id="1:123:android:abc",
    )
    monkeypatch.setattr("sadari.main.settings", config)
    return TestClient(create_app())


def test_production_routes(production):
    client = production
    assert "sadari-landing" in client.get("/").text
    assert client.get("/main.dart.js").status_code == 404
    assert client.post("/api/v1/games", json={}).status_code == 403
    for path in ("/docs", "/docs/oauth2-redirect", "/redoc", "/openapi.json"):
        assert client.get(path).status_code == 404
    assert TestClient(app).get("/openapi.json").status_code == 200
    for path in ("/privacy", "/terms"):
        page = client.get(path)
        mobile = client.get(path + "?plain=true")
        assert page.status_code == mobile.status_code == 200
        assert mobile.headers["content-type"].startswith("text/plain")
        assert mobile.text.splitlines()[0] in page.text
        assert "qotpwns123@gmail.com" in mobile.text


def test_oversize_request_rejected_before_json_parsing():
    response = TestClient(app).post(
        "/api/v1/games",
        content=iter([b"x" * MAX_BODY_BYTES, b"x"]),
        headers={"content-type": "application/json"},
    )
    assert response.status_code == 413
    assert response.json()["errors"][0]["code"] == "REQUEST_TOO_LARGE"


def test_new_game_limits():
    client = TestClient(app)
    for names in [["가" * 65], [str(n) for n in range(201)]]:
        response = client.post(
            "/api/v1/games",
            json={
                "players": [{"name": name} for name in names],
                "categories": [{"name": "A"}],
            },
        )
        assert response.status_code == 422


def test_app_check_blocks_missing_invalid_and_other_apps(production, monkeypatch):
    def verify(token, *, app):
        if token == "invalid":
            raise ValueError
        return {"app_id": "1:123:android:def"}

    monkeypatch.setattr("sadari.api.app_check.app_check.verify_token", verify)
    game = {"players": [{"name": "A"}], "categories": [{"name": "B"}]}
    for token in (None, "invalid", "wrong-app"):
        headers = {"X-Firebase-AppCheck": token} if token else {}
        response = production.post("/api/v1/games", headers=headers, json=game)
        assert response.status_code == 403
        assert response.json()["errors"][0]["code"] == "APP_CHECK_FAILED"


def test_verified_creation_and_public_read(production, monkeypatch):
    monkeypatch.setattr(
        "sadari.api.app_check.app_check.verify_token",
        lambda token, app: {"app_id": "1:123:android:abc"},
    )
    response = production.post(
        "/api/v1/games",
        headers={"X-Firebase-AppCheck": "valid"},
        json={"players": [{"name": "A"}], "categories": [{"name": "B"}]},
    )
    assert response.status_code == 201
    uuid = response.json()["uuid"]
    assert production.get(f"/api/v1/game-results/{uuid}").status_code == 200
    assert production.get(f"/game-results/{uuid}").status_code == 200


def test_production_requires_android_app_id():
    with pytest.raises(ValueError, match="Firebase Android app ID"):
        Settings(
            environment=Environment.PROD,
            firestore_project_id=PROJECTS[Environment.PROD],
            firestore_emulator_host=None,
            firebase_android_app_id="",
        )
