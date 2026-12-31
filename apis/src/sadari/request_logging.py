"""Emit one structured Cloud Logging entry per HTTP request."""

import json
import re
import sys
import traceback
from time import perf_counter
from uuid import uuid4

from starlette.datastructures import Headers, MutableHeaders
from starlette.types import ASGIApp, Message, Receive, Scope, Send


class RequestLogging:
    """Measure the full response, including rejected requests and streamed bodies."""

    def __init__(self, app: ASGIApp, project: str):
        self.app = app
        self.project = project

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        start = perf_counter()
        state = scope.setdefault("state", {})
        request_id = uuid4().hex
        state["request_id"] = request_id
        status = 500

        async def record_status(message: Message) -> None:
            nonlocal status
            if message["type"] == "http.response.start":
                status = message["status"]
                MutableHeaders(scope=message)["X-Request-ID"] = request_id
            await send(message)

        try:
            await self.app(scope, receive, record_status)
        except Exception as exc:
            state["request_error"] = exc
            raise
        finally:
            error = state.pop("request_error", None)
            route = getattr(scope.get("route"), "path", None) or "unmatched"
            entry = {
                "severity": "ERROR" if error or status >= 500 else "INFO",
                "message": f"{scope['method']} {route} {status}",
                "request_id": request_id,
                "method": scope["method"],
                "route": route,
                "status": status,
                "duration_ms": round((perf_counter() - start) * 1000, 3),
            }
            # Link stdout to Cloud Run's request log without exporting spans.
            trace = Headers(scope=scope).get("x-cloud-trace-context", "").split("/")[0]
            if re.fullmatch("[0-9a-f]{32}", trace):
                entry["logging.googleapis.com/trace"] = (
                    f"projects/{self.project}/traces/{trace}"
                )
            if error:
                entry["exception"] = type(error).__name__
                entry["message"] += "\n" + "".join(traceback.format_exception(error))
            sys.stdout.write(json.dumps(entry, ensure_ascii=False) + "\n")
            sys.stdout.flush()
