"""Protect production game creation without requiring player accounts."""

import firebase_admin
from fastapi import Request
from fastapi.responses import JSONResponse
from firebase_admin import app_check
from jwt.exceptions import PyJWKClientConnectionError, PyJWTError

from sadari.api.exception_handlers import ApiError, ErrorResponse
from sadari.config import Environment
from sadari.errors import ErrorCode


class AppCheckRejected(Exception):
    """The caller did not present a valid Sadari Android token."""


def configure_firebase(project_id: str):
    """Keep Firebase Admin scoped to the configured Cloud project."""
    try:
        return firebase_admin.get_app(project_id)
    except ValueError:
        return firebase_admin.initialize_app(
            options={"projectId": project_id}, name=project_id
        )


def require_app_check(request: Request) -> None:
    config = request.app.state.settings
    if config.environment != Environment.PROD:
        return
    token = request.headers.get("X-Firebase-AppCheck")
    if not token:
        raise AppCheckRejected
    try:
        claims = app_check.verify_token(token, app=request.app.state.firebase)
    except PyJWKClientConnectionError:
        # A key service outage should surface in server error monitoring.
        raise
    except (ValueError, PyJWTError):
        raise AppCheckRejected from None
    if claims.get("app_id") != config.firebase_android_app_id:
        raise AppCheckRejected


async def app_check_rejected_handler(
    request: Request, exc: AppCheckRejected
) -> JSONResponse:
    response = ErrorResponse(
        errors=[
            ApiError(
                code=ErrorCode.APP_CHECK_FAILED, message="App verification failed."
            )
        ]
    )
    return JSONResponse(
        response.model_dump(mode="json"),
        status_code=403,
        headers={"Cache-Control": "no-store"},
    )
