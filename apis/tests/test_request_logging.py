import json

from fastapi import FastAPI
from fastapi.testclient import TestClient

from sadari.request_logging import RequestLogging


def test_log_links_request_to_cloud_run_and_uses_route_template(capsys):
    app = FastAPI()
    app.add_middleware(RequestLogging, project="demo-sadari")

    @app.get("/items/{id}")
    def item(id: str):
        return {"id": id}

    trace = "a" * 32
    response = TestClient(app).get(
        "/items/test", headers={"X-Cloud-Trace-Context": f"{trace}/1;o=1"}
    )
    entry = json.loads(capsys.readouterr().out)
    assert entry["request_id"] == response.headers["x-request-id"]
    assert (
        entry["logging.googleapis.com/trace"] == f"projects/demo-sadari/traces/{trace}"
    )
    assert entry["route"] == "/items/{id}"
    assert entry["method"] == "GET"
    assert entry["status"] == 200
    assert entry["duration_ms"] >= 0


def test_unexpected_failure_logs_stack_and_status(capsys):
    app = FastAPI()
    app.add_middleware(RequestLogging, project="demo-sadari")

    @app.get("/failed")
    def failed():
        raise RuntimeError("unavailable")

    response = TestClient(app, raise_server_exceptions=False).get("/failed")
    entry = json.loads(capsys.readouterr().out)
    assert entry["status"] == response.status_code == 500
    assert entry["severity"] == "ERROR"
    assert entry["exception"] == "RuntimeError"
    assert "Traceback" in entry["message"]
