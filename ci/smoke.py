"""Check the login screen and protected endpoints without an owner token."""

import http.client
import sys
import time
from urllib.parse import urlsplit


def check(base: str) -> None:
    url = urlsplit(base)
    if url.scheme != "https" or not url.hostname:
        raise ValueError("Expected an HTTPS revision or Hosting URL")
    for path, status in [
        ("/", 200),
        ("/api/v1/game-results/00000000-0000-0000-0000-000000000000", 401),
        ("/game-results/example", 401),
        ("/main.dart.js", 401),
        ("/openapi.json", 401),
    ]:
        connection = http.client.HTTPSConnection(url.hostname, timeout=10)
        try:
            accept = "text/html" if path == "/" else "application/json"
            connection.request("GET", path, headers={"Accept": accept})
            response = connection.getresponse()
            if response.status != status:
                raise RuntimeError(
                    f"{path} expected {status}, received {response.status}"
                )
            if "no-store" not in response.getheader("Cache-Control", ""):
                raise RuntimeError(f"Missing no-store on {path}")
            if path == "/" and b"g_id_onload" not in response.read():
                raise RuntimeError("Google sign-in page missing")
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
