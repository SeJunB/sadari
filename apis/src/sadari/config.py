"""Validate environment boundaries before serving requests."""

from enum import StrEnum
from typing import Self

from pydantic import Field, model_validator
from pydantic_settings import BaseSettings


class Environment(StrEnum):
    LOCAL = "local"
    DEV = "dev"
    PROD = "prod"


# The production ID is provisional until that project is created.
PROJECTS = {
    Environment.LOCAL: "demo-sadari",
    Environment.DEV: "sadari-dev-56ece",
    Environment.PROD: "sadari-prod",
}


class Settings(BaseSettings):
    environment: Environment = Environment.LOCAL
    firestore_project_id: str = "demo-sadari"
    firestore_emulator_host: str | None = None
    firebase_android_app_id: str = ""
    owner_email: str = ""
    google_client_id: str = ""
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
        if self.environment == Environment.DEV and not (
            self.owner_email.endswith("@gmail.com")
            and self.google_client_id.endswith(".apps.googleusercontent.com")
        ):
            raise ValueError(
                "Development requires the owner Gmail address and Google client ID"
            )
        if (
            self.environment == Environment.PROD
            and ":android:" not in self.firebase_android_app_id
        ):
            raise ValueError("Production requires a Firebase Android app ID")
        return self
