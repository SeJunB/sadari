"""Require the development owner's Google identity across every HTTP route."""

from html import escape
from pathlib import Path

import requests
from cachecontrol import CacheControl
from google.auth.exceptions import GoogleAuthError
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2.id_token import verify_oauth2_token
from starlette.concurrency import run_in_threadpool
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint
from starlette.requests import Request
from starlette.responses import HTMLResponse, Response

# Cache Google's signing certificates according to their HTTP expiry.
_transport = GoogleRequest(session=CacheControl(requests.Session()))
_login = (Path(__file__).parent / "templates/login.html").read_text()
_private = {
    "Cache-Control": "private, no-store",
    "Referrer-Policy": "no-referrer",
    "X-Robots-Tag": "noindex",
}


def verify_owner(token: str, client_id: str, email: str) -> int:
    if not token or not client_id or not email:
        return 401
    try:
        claims = verify_oauth2_token(token, _transport, audience=client_id)
    except (ValueError, GoogleAuthError):
        return 401
    if claims.get("email_verified") is not True or claims.get("email") != email:
        return 403
    return 200


class DevelopmentAccess(BaseHTTPMiddleware):
    """Firebase Hosting forwards only __session. Verify it on every request."""

    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        config = request.app.state.settings
        origin = f"https://{config.firestore_project_id}.web.app"
        if request.method not in {"GET", "HEAD"}:
            # JSON requires a CORS preflight across origins. Hosting proxies may
            # omit Origin, so require JSON and reject any foreign Origin.
            if request.headers.get("origin", origin) != origin:
                return Response(status_code=403, headers=_private)
            if (
                request.headers.get("content-type", "").split(";")[0].strip()
                != "application/json"
            ):
                return Response(status_code=415, headers=_private)
        login = request.url.path == "/session" and request.method == "POST"
        token = request.cookies.get("__session", "")
        if login:
            try:
                data = await request.json()
            except (ValueError, UnicodeError):
                return Response(status_code=400, headers=_private)
            token = data.get("credential") if isinstance(data, dict) else None
            if not isinstance(token, str) or not token or len(token) > 4000:
                return Response(status_code=400, headers=_private)
        status = await run_in_threadpool(
            verify_owner, token, config.google_client_id, config.owner_email
        )
        if status != 200:
            if (
                request.method == "GET"
                and "text/html" in request.headers.get("accept", "")
                and not request.url.path.startswith("/api/")
            ):
                return HTMLResponse(
                    _login.replace("CLIENT_ID", escape(config.google_client_id)),
                    headers=_private,
                )
            return Response(status_code=status if login else 401, headers=_private)
        if login:
            response = Response(status_code=204, headers=_private)
            response.set_cookie(
                "__session",
                token,
                secure=True,
                httponly=True,
                samesite="lax",
                max_age=3600,
            )
            return response
        response = await call_next(request)
        response.headers.update(_private)
        return response
