"""Translate application failures into public API errors."""

import logging

from fastapi import Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel

from sadari.errors import ErrorCode
from sadari.game_service import GameCreationError, GameResultNotFoundError

logger = logging.getLogger(__name__)


class ApiError(BaseModel):
    """A stable localization code and an English diagnostic message."""

    code: ErrorCode
    message: str


class ErrorResponse(BaseModel):
    """Errors for a single request."""

    errors: list[ApiError]


async def validation_exception_handler(
    request: Request, exc: RequestValidationError
) -> JSONResponse:
    errors: dict[ErrorCode, ApiError] = {}
    for error in exc.errors():
        # Only expose messages from our own validators. Framework errors
        # can include parts of the submitted roster or unexpected field names.
        try:
            code = ErrorCode(error["type"])
        except ValueError:
            code = ErrorCode.INVALID_REQUEST
            message = "Invalid request."
        else:
            message = error["msg"]
        errors[code] = ApiError(code=code, message=message)
    response = ErrorResponse(errors=list(errors.values()))
    return JSONResponse(status_code=422, content=response.model_dump(mode="json"))


async def game_creation_exception_handler(
    request: Request, exc: GameCreationError
) -> JSONResponse:
    logger.error("Game creation failed", exc_info=exc)
    response = ErrorResponse(
        errors=[
            ApiError(code=ErrorCode.INTERNAL_ERROR, message="Unable to create game.")
        ]
    )
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content=response.model_dump(mode="json"),
    )


async def game_result_not_found_handler(
    request: Request, exc: GameResultNotFoundError
) -> JSONResponse:
    response = ErrorResponse(
        errors=[
            ApiError(
                code=ErrorCode.GAME_RESULT_NOT_FOUND, message="Game result not found."
            )
        ]
    )
    return JSONResponse(
        status_code=status.HTTP_404_NOT_FOUND, content=response.model_dump(mode="json")
    )
