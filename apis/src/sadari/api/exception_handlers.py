"""Translate request validation failures into public API errors."""

from fastapi import Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel

from sadari.errors import ErrorCode


class ApiError(BaseModel):
    """A stable localization code and an English diagnostic message."""

    code: ErrorCode
    message: str


class ErrorResponse(BaseModel):
    """Validation errors for a single request."""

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
            message = "Invalid request body."
        else:
            message = error["msg"]
        errors[code] = ApiError(code=code, message=message)
    response = ErrorResponse(errors=list(errors.values()))
    return JSONResponse(status_code=422, content=response.model_dump(mode="json"))
