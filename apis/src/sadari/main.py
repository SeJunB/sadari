"""FastAPI application for Sadari."""

from pathlib import Path

from fastapi import FastAPI
from fastapi.exceptions import RequestValidationError
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from sadari.api.app_check import (
    AppCheckRejected,
    app_check_rejected_handler,
    configure_firebase,
)
from sadari.api.dependencies import settings
from sadari.api.exception_handlers import (
    game_creation_exception_handler,
    game_result_not_found_handler,
    validation_exception_handler,
)
from sadari.api.game_results import router as game_results_router
from sadari.api.games import router as games_router
from sadari.config import Environment
from sadari.dev_access import DevelopmentAccess
from sadari.game_service import GameCreationError, GameResultNotFoundError
from sadari.legal import router as legal_pages
from sadari.request_limits import RequestSizeLimit
from sadari.request_logging import RequestLogging
from sadari.result_pages import router as result_pages


def production_landing() -> FileResponse:
    return FileResponse(
        Path(__file__).parent / "templates" / "landing.html",
        headers={
            "Cache-Control": "no-store",
            "Content-Security-Policy": "default-src 'none'; style-src 'self'; frame-ancestors 'none'",
            "Referrer-Policy": "no-referrer",
        },
    )


def create_app() -> FastAPI:
    """Expose interactive documentation only locally and behind development sign-in."""
    app = FastAPI(
        title="Sadari API",
        version="1.0.0",
        openapi_url=None
        if settings.environment == Environment.PROD
        else "/openapi.json",
    )
    app.state.settings = settings
    if settings.environment == Environment.PROD:
        app.add_api_route(
            "/", production_landing, methods=["GET"], include_in_schema=False
        )
        app.state.firebase = configure_firebase(settings.firestore_project_id)
    app.exception_handler(AppCheckRejected)(app_check_rejected_handler)
    app.exception_handler(RequestValidationError)(validation_exception_handler)
    app.exception_handler(GameCreationError)(game_creation_exception_handler)
    app.exception_handler(GameResultNotFoundError)(game_result_not_found_handler)
    app.include_router(game_results_router, prefix="/api/v1")
    app.include_router(games_router, prefix="/api/v1")
    app.include_router(result_pages)
    app.include_router(legal_pages)
    app.mount(
        "/result-assets",
        StaticFiles(directory=Path(__file__).parent / "static"),
        name="result-assets",
    )

    app.add_middleware(RequestSizeLimit)
    if settings.environment == Environment.DEV:
        app.add_middleware(DevelopmentAccess)
        app.mount("/", StaticFiles(directory="/app/web", html=True))

    # Register last so the logger also sees development authentication failures.
    app.add_middleware(RequestLogging, project=settings.firestore_project_id)
    return app


app = create_app()
