from unittest.mock import patch

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from sadari.config import Environment, Settings
from sadari.dev_access import DevelopmentAccess

origin = "https://sadari-dev-56ece.web.app"
owner = "example@gmail.com"


@pytest.fixture
def client(monkeypatch):
    monkeypatch.delenv("FIRESTORE_EMULATOR_HOST", raising=False)
    app = FastAPI()
    app.state.settings = Settings(
        environment=Environment.DEV,
        firestore_project_id="sadari-dev-56ece",
        owner_email=owner,
        google_client_id="test.apps.googleusercontent.com",
    )
    app.add_middleware(DevelopmentAccess)
    return TestClient(app, base_url=origin)


@pytest.mark.parametrize(
    "path",
    [
        "/",
        "/privacy",
        "/terms",
        "/api/v1/games",
        "/game-results/example",
        "/openapi.json",
        "/main.dart.js",
    ],
)
def test_private_routes(client, path):
    assert client.get(path).status_code == 401
    assert (
        client.get(path, headers={"accept": "text/html"}).headers["cache-control"]
        == "private, no-store"
    )


@pytest.mark.parametrize(
    "email,verified", [(owner, False), ("someone@gmail.com", True)]
)
def test_reject_other_accounts(client, email, verified):
    with patch(
        "sadari.dev_access.verify_oauth2_token",
        return_value={"email": email, "email_verified": verified},
    ):
        assert (
            client.post(
                "/session", headers={"origin": origin}, json={"credential": "token"}
            ).status_code
            == 403
        )


def test_owner_session(client):
    with patch(
        "sadari.dev_access.verify_oauth2_token",
        return_value={"email": owner, "email_verified": True},
    ):
        headers = {"origin": origin}
        assert (
            client.post(
                "/session", headers=headers, json={"credential": "token"}
            ).status_code
            == 204
        )
        assert client.get("/openapi.json").status_code == 200
        assert (
            client.post(
                "/api/v1/games", headers={"origin": "https://other.example"}
            ).status_code
            == 403
        )
    with patch("sadari.dev_access.verify_oauth2_token", side_effect=ValueError):
        assert client.get("/openapi.json").status_code == 401


def test_session_requires_json_and_valid_credential(client):
    assert client.post("/session", data={"credential": "token"}).status_code == 415
    assert client.post("/session", json={}).status_code == 400
    with patch("sadari.dev_access.verify_oauth2_token", side_effect=ValueError):
        assert client.post("/session", json={"credential": "bad"}).status_code == 401
    assert "__session" not in client.cookies
