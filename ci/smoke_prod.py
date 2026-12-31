"""Check the public site and verify the creation gate without saving a game."""

import http.client
import json
import sys
import time
from urllib.parse import urlsplit


def check(base: str) -> None:
    url = urlsplit(base)
    if url.scheme != "https" or not url.hostname:
        raise ValueError("Expected an HTTPS revision or Hosting URL")
    for path, expected, marker in [
        ("/", 200, b"sadari-landing"),
        ("/privacy", 200, b"Sadari Privacy Policy"),
        ("/terms", 200, b"Sadari Terms of Service"),
        ("/docs", 404, None),
        ("/openapi.json", 404, None),
        ("/main.dart.js", 404, None),
        ("/api/v1/games", 403, b"APP_CHECK_FAILED"),
    ]:
        connection = http.client.HTTPSConnection(url.hostname, timeout=10)
        try:
            if path == "/api/v1/games":
                # An empty roster cannot be saved even if the gate is misconfigured.
                connection.request(
                    "POST", path, json.dumps({}), {"Content-Type": "application/json"}
                )
            else:
                connection.request("GET", path)
            response = connection.getresponse()
            if response.status != expected or (
                marker and marker not in response.read()
            ):
                raise RuntimeError(
                    f"Unexpected response for {path} ({response.status})"
                )
        finally:
            connection.close()


if __name__ == "__main__":
    for attempt in range(4):
        try:
            check(sys.argv[1])
            break
        except (OSError, http.client.HTTPException, RuntimeError):
            if attempt == 3:
                raise
            time.sleep(5)
