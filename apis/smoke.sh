#!/bin/sh
set -eu
docker build -t sadari-api:check .
container=$(docker run -d -p 127.0.0.1::8080 sadari-api:check)
trap 'docker logs "$container"; docker rm -f "$container"' EXIT
address=$(docker port "$container" 8080/tcp)
curl --retry 10 --retry-connrefused --retry-delay 1 -fsS "http://$address/openapi.json" -o /dev/null
