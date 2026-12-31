import pytest
from pydantic import ValidationError

from sadari.config import PROJECTS, Environment, Settings


@pytest.mark.parametrize(
    "environment,project",
    [
        ("local", "sadari-prod"),
        ("dev", "sadari-prod"),
        ("prod", "sadari-dev-56ece"),
        ("prod", "demo-sadari"),
        ("local", "sadari-dev-56ece"),
    ],
)
def test_reject_mismatched_project(monkeypatch, environment, project):
    monkeypatch.setenv("ENVIRONMENT", environment)
    monkeypatch.setenv("FIRESTORE_PROJECT_ID", project)
    with pytest.raises(ValidationError, match="does not match"):
        Settings()


@pytest.mark.parametrize("environment", [Environment.DEV, Environment.PROD])
def test_reject_emulator_in_cloud(monkeypatch, environment):
    monkeypatch.setenv("FIRESTORE_EMULATOR_HOST", "localhost:8080")
    with pytest.raises(ValidationError, match="must not use"):
        Settings(environment=environment, firestore_project_id=PROJECTS[environment])


def test_local_emulator_only(monkeypatch):
    monkeypatch.setenv("ENVIRONMENT", "local")
    monkeypatch.setenv("FIRESTORE_PROJECT_ID", "demo-sadari")
    monkeypatch.setenv("FIRESTORE_EMULATOR_HOST", "firebase:8080")
    assert Settings().firestore_emulator_host == "firebase:8080"
    monkeypatch.setenv("FIRESTORE_EMULATOR_HOST", "remote.example:8080")
    with pytest.raises(ValidationError, match="local Firestore"):
        Settings()
