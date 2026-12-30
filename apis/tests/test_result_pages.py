from uuid import uuid4

import pytest
from fastapi.testclient import TestClient

from sadari.main import app

client = TestClient(app)


def test_public_page_uses_saved_teams_and_keeps_names_out_of_metadata():
    players = [f"참가자{i}" for i in range(13)]
    created = client.post(
        "/api/v1/games",
        json={
            "players": [{"name": name} for name in players],
            "categories": [{"name": "노랑"}, {"name": "초록"}],
        },
    ).json()
    response = client.get(f"/game-results/{created['uuid']}")
    assert response.status_code == 200
    assert response.headers["cache-control"] == "no-store"
    assert response.headers["referrer-policy"] == "no-referrer"
    assert "noindex" in response.headers["x-robots-tag"]
    head, body = response.text.split("</head>")
    assert "참가자0" not in head
    assert "참가자 13명이 2개 팀으로 나뉘었어요." in body
    assert "6–7" in body
    cards = body.split("<article>")[1:]
    for card, team in zip(cards, created["category_results"], strict=True):
        assert team["category"]["name"] in card
        names = [p["name"] for p in team["players"]]
        assert f"{len(names)}명" in card
        for start in range(0, len(names), 5):
            assert " · ".join(names[start : start + 5]) in card


def test_shared_names_are_plain_text():
    created = client.post(
        "/api/v1/games",
        json={
            "players": [{"name": "<b>민수</b>"}],
            "categories": [{"name": "<i>A</i>"}],
        },
    ).json()
    html = client.get(f"/game-results/{created['uuid']}").text
    assert "&lt;b&gt;민수&lt;/b&gt;" in html
    assert "&lt;i&gt;A&lt;/i&gt;" in html
    assert "<dd>1</dd>" in html


@pytest.mark.parametrize("key", ["invalid", str(uuid4())])
def test_missing_result_is_a_korean_html_page(key):
    response = client.get(f"/game-results/{key}")
    assert response.status_code == 404
    assert response.headers["content-type"].startswith("text/html")
    assert "결과를 찾을 수 없어요." in response.text
    assert "결과 공유하기" not in response.text
