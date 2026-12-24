#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH='' cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
project="izakat-compose-check-$(python3 -c 'import uuid; print(uuid.uuid4().hex)')"
compose=(docker compose -p "$project" -f "$repo_root/docker-compose.yml" -f "$repo_root/scripts/compose-health.override.yml")

if ! docker info >/dev/null 2>&1; then
  echo 'ERROR: Docker daemon is unavailable.' >&2
  exit 1
fi

cleanup() {
  "${compose[@]}" down -v --remove-orphans >/dev/null 2>&1 || true
}
trap cleanup EXIT

"${compose[@]}" up -d postgres redis
for _ in {1..30}; do
  states=$("${compose[@]}" ps --format json)
  if python3 -c 'import json, sys; data=sys.stdin.read(); rows=json.loads(data) if data.lstrip().startswith("[") else [json.loads(line) for line in data.splitlines() if line.strip()]; sys.exit(0 if len(rows) == 2 and all(row["Health"] == "healthy" for row in rows) else 1)' <<<"$states"; then
    echo 'Compose services are healthy.'
    exit 0
  fi
  sleep 2
done

"${compose[@]}" ps
exit 1
