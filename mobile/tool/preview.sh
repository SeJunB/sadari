#!/bin/sh
# Local only. Serve the Flutter build and Sadari API from the same origin.
set -eu
cd "$(dirname "$0")/.."
origin=http://127.0.0.1:8081
flutter build web --no-web-resources-cdn --no-wasm-dry-run \
  --dart-define=SADARI_API="$origin" --dart-define=SADARI_SITE="$origin"
cd ../apis
exec uv run --locked python -c '
import uvicorn
from fastapi.staticfiles import StaticFiles
from sadari.main import app

app.mount("/", StaticFiles(directory="../mobile/build/web", html=True))
uvicorn.run(app, host="127.0.0.1", port=8081)
'
