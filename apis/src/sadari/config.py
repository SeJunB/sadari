"""Validate environment boundaries before serving requests."""

from enum import StrEnum
from typing import Self

from pydantic import Field, model_validator
from pydantic_settings import BaseSettings


class Environment(StrEnum):
    LOCAL = "local"
    DEV = "dev"
    PROD = "prod"


# Replace the cloud IDs here when the projects are provisioned.
PROJECTS = {
    Environment.LOCAL: "demo-sadari",
    Environment.DEV: "sadari-dev",
    Environment.PROD: "sadari-prod",
}


class Settings(BaseSettings):
    environment: Environment = Environment.LOCAL
    firestore_project_id: str = "demo-sadari"
    firestore_emulator_host: str | None = None
    game_result_retention_days: int = Field(default=7, gt=0, le=365)

    @model_validator(mode="after")
    def validate_target(self) -> Self:
        if self.firestore_project_id != PROJECTS[self.environment]:
            raise ValueError("Firestore project does not match the environment")
        host = self.firestore_emulator_host
        if self.environment != Environment.LOCAL:
            if host is not None:
                raise ValueError("Cloud environments must not use an emulator")
        elif host is not None and host not in {
            "localhost:8080",
            "127.0.0.1:8080",
            "firebase:8080",
        }:
            raise ValueError("Use the local Firestore emulator on port 8080")
        return self
