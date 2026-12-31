#!/usr/bin/env bash
set -euo pipefail
case "${1:-dev}" in
  dev) smoke=ci/smoke.py ;;
  prod) smoke=ci/smoke_prod.py ;;
  *) exit 1 ;;
esac
service=sadari-api
region=asia-northeast3
tag="check-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"

describe() {
  gcloud run services describe "$service" --region="$region" --format=json
}

traffic() {
  gcloud run services update-traffic "$service" --region="$region" --quiet "$@"
}

# The rollback target must be unambiguous. Preserve unrelated revision tags.
previous=$(describe | jq -er '[.status.traffic[] | select(.percent == 100) | .revisionName] | unique | if length == 1 then .[0] else error("Expected one active revision") end')
if [[ -n "$ROLLBACK" ]]; then
  [[ "$ROLLBACK" =~ ^sadari-api-[a-z0-9-]+$ ]] || exit 1
  traffic --update-tags="$tag=$ROLLBACK"
else
  gcloud auth configure-docker asia-northeast3-docker.pkg.dev --quiet
  docker push "$IMAGE:$GITHUB_SHA"
  digest=$(docker inspect --format '{{index .RepoDigests 0}}' "$IMAGE:$GITHUB_SHA")
  [[ "$digest" == "$IMAGE@sha256:"* ]] || exit 1
  gcloud run deploy "$service" --region="$region" --image="$digest" \
    --no-traffic --tag="$tag" --quiet
fi

cleanup() {
  traffic --remove-tags="$tag" || echo "::warning::Remove stale tag $tag"
}
trap cleanup EXIT
candidate=$(describe | jq -er --arg tag "$tag" '.status.traffic[] | select(.tag == $tag)')
revision=$(jq -er '.revisionName' <<<"$candidate")
python3 "$smoke" "$(jq -er '.url' <<<"$candidate")"

echo "Previous revision: $previous. Candidate: $revision." >> "$GITHUB_STEP_SUMMARY"
traffic --to-revisions="$revision=100"
if ! python3 "$smoke" "$SITE"; then
  echo "::error::Restoring $previous"
  traffic --to-revisions="$previous=100"
  exit 1
fi
