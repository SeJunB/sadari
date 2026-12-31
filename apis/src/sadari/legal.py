"""Serve the same document to browsers and the Android reader."""

from pathlib import Path

from fastapi import APIRouter, Request, Response
from fastapi.responses import PlainTextResponse
from fastapi.templating import Jinja2Templates

router = APIRouter(include_in_schema=False)
directory = Path(__file__).parent / "templates"
templates = Jinja2Templates(directory=directory)


def _document(request: Request, filename: str, plain: bool) -> Response:
    text = (directory / filename).read_text(encoding="utf-8")
    headers = {
        "Content-Security-Policy": "default-src 'none'; style-src 'self'; frame-ancestors 'none'",
        "Referrer-Policy": "no-referrer",
        "X-Content-Type-Options": "nosniff",
        "Cache-Control": "no-store",
    }
    if plain:
        return PlainTextResponse(text, headers=headers)
    title, *sections = text.strip().split("\n\n")
    return templates.TemplateResponse(
        request=request,
        name="legal.html",
        context={"title": title, "sections": sections},
        headers=headers,
    )


@router.get("/privacy")
def privacy(request: Request, plain: bool = False) -> Response:
    return _document(request, "privacy.txt", plain)


@router.get("/terms")
def terms(request: Request, plain: bool = False) -> Response:
    return _document(request, "terms.txt", plain)
