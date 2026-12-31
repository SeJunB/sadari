"""Bound POST bodies before the framework buffers or parses them."""

from starlette.requests import ClientDisconnect, Request
from starlette.responses import JSONResponse
from starlette.types import ASGIApp, Message, Receive, Scope, Send

from sadari.errors import ErrorCode

MAX_BODY_BYTES = 128 * 1024


class RequestSizeLimit:
    """Count actual bytes even when Content-Length is missing or inaccurate."""

    def __init__(self, app: ASGIApp):
        self.app = app

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http" or scope["method"] != "POST":
            await self.app(scope, receive, send)
            return

        body = bytearray()
        try:
            async for chunk in Request(scope, receive).stream():
                if len(body) + len(chunk) > MAX_BODY_BYTES:
                    response = JSONResponse(
                        {
                            "errors": [
                                {
                                    "code": ErrorCode.REQUEST_TOO_LARGE,
                                    "message": "Request body exceeds 128 KiB.",
                                }
                            ]
                        },
                        status_code=413,
                        headers={"Cache-Control": "no-store"},
                    )
                    await response(scope, receive, send)
                    return
                body.extend(chunk)
        except ClientDisconnect:
            return

        delivered = False

        async def replay() -> Message:
            nonlocal delivered
            if delivered:
                return await receive()
            delivered = True
            return {"type": "http.request", "body": bytes(body), "more_body": False}

        await self.app(scope, replay, send)
