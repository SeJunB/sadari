#!/bin/sh
set -eu
docker build -t sadari-api:check .
container=$(docker run -d -p 127.0.0.1::8080 sadari-api:check)
trap 'docker logs "$container"; docker rm -f "$container"' EXIT
address=$(docker port "$container" 8080/tcp)
# Docker may accept and reset connections before Uvicorn starts listening.
for attempt in $(seq 1 20); do
    if curl -fsS --max-time 2 "http://$address/openapi.json" -o /dev/null; then
        exit 0
    fi
    [ "$(docker inspect -f '{{.State.Running}}' "$container")" = true ] || exit 1
    sleep 1
done
echo "API did not become ready" >&2
exit 1
