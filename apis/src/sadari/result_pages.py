"""Public HTML pages for shared game results."""

from datetime import timedelta, timezone
from pathlib import Path
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Request
from fastapi.responses import HTMLResponse
from fastapi.templating import Jinja2Templates

from sadari.api.dependencies import get_game_service
from sadari.game_service import GameResultNotFoundError, GameService

router = APIRouter(include_in_schema=False)
templates = Jinja2Templates(directory=Path(__file__).parent / "templates")

# Links grant access to names. Keep them out of caches, search and referrers.
_HEADERS = {
    "Cache-Control": "no-store",
    "Referrer-Policy": "no-referrer",
    "X-Robots-Tag": "noindex, nofollow, noarchive",
    "Content-Security-Policy": "default-src 'self'; frame-ancestors 'none'; base-uri 'none'",
}


@router.get("/game-results/{id}", response_class=HTMLResponse)
def result_page(
    request: Request,
    id: str,
    service: Annotated[GameService, Depends(get_game_service)],
) -> HTMLResponse:
    """Render the original assignment, including uneven team sizes."""
    try:
        result_id = UUID(id)
    except ValueError:
        return _missing_result(request)
    try:
        result = service.get_game_result(result_id)
    except GameResultNotFoundError:
        return _missing_result(request)

    teams = result.category_results
    sizes = [len(team.players) for team in teams]
    low, high = min(sizes), max(sizes)
    return templates.TemplateResponse(
        request=request,
        name="results.html",
        context={
            "teams": teams,
            "expires": result.expires_at.astimezone(
                timezone(timedelta(hours=9))
            ).strftime("%Y.%m.%d %H:%M"),
            "total": sum(sizes),
            "per_team": str(low) if low == high else f"{low}–{high}",
        },
        headers=_HEADERS,
    )


def _missing_result(request: Request) -> HTMLResponse:
    return templates.TemplateResponse(
        request=request,
        name="results.html",
        context={"teams": ()},
        status_code=404,
        headers=_HEADERS,
    )
