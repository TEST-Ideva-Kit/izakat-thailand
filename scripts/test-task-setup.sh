#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH='' cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp_root=$(mktemp -d)
trap 'rm -rf "$tmp_root"' EXIT

mkdir -p "$tmp_root/.specify/scripts/bash" "$tmp_root/.specify/templates" "$tmp_root/specs/001-space feature's quote"
cp "$repo_root/.specify/scripts/bash/common.sh" "$repo_root/.specify/scripts/bash/setup-tasks.sh" "$tmp_root/.specify/scripts/bash/"
cp "$repo_root/.specify/templates/tasks-template.md" "$tmp_root/.specify/templates/"
touch "$tmp_root/specs/001-space feature's quote/spec.md" "$tmp_root/specs/001-space feature's quote/plan.md"

output=$(cd "$tmp_root" && SPECIFY_NO_JQ=1 SPECIFY_FEATURE="001-space feature's quote" bash .specify/scripts/bash/setup-tasks.sh --json)
python3 -c 'import json, sys; value=json.loads(sys.stdin.read()); assert value["FEATURE_DIR"].endswith("001-space feature\u0027s quote"); assert value["TASKS_TEMPLATE"].endswith("tasks-template.md")' <<<"$output"

if (cd "$tmp_root" && SPECIFY_FEATURE='002-missing' bash .specify/scripts/bash/setup-tasks.sh --json >/dev/null 2>&1); then
  echo 'expected missing feature to fail' >&2
  exit 1
fi

rm "$tmp_root/specs/001-space feature's quote/plan.md"
if (cd "$tmp_root" && SPECIFY_FEATURE="001-space feature's quote" bash .specify/scripts/bash/setup-tasks.sh --json >/dev/null 2>&1); then
  echo 'expected missing plan to fail' >&2
  exit 1
fi

touch "$tmp_root/specs/001-space feature's quote/plan.md"
rm "$tmp_root/specs/001-space feature's quote/spec.md"
if (cd "$tmp_root" && SPECIFY_FEATURE="001-space feature's quote" bash .specify/scripts/bash/setup-tasks.sh --json >/dev/null 2>&1); then
  echo 'expected missing spec to fail' >&2
  exit 1
fi

touch "$tmp_root/specs/001-space feature's quote/spec.md"
mv "$tmp_root/.specify/templates/tasks-template.md" "$tmp_root/.specify/templates/tasks-template.disabled"
if (cd "$tmp_root" && SPECIFY_FEATURE="001-space feature's quote" bash .specify/scripts/bash/setup-tasks.sh --json >/dev/null 2>&1); then
  echo 'expected missing template to fail' >&2
  exit 1
fi
mv "$tmp_root/.specify/templates/tasks-template.disabled" "$tmp_root/.specify/templates/tasks-template.md"

mkdir -p "$tmp_root/.specify/templates/overrides"
touch "$tmp_root/.specify/templates/overrides/tasks-template.md"
output=$(cd "$tmp_root" && SPECIFY_FEATURE="001-space feature's quote" bash .specify/scripts/bash/setup-tasks.sh --json)
python3 -c 'import json, sys; assert "/overrides/tasks-template.md" in json.load(sys.stdin)["TASKS_TEMPLATE"]' <<<"$output"

git -C "$tmp_root" init -q
git -C "$tmp_root" config user.email test@example.invalid
git -C "$tmp_root" config user.name 'Task setup test'
git -C "$tmp_root" add .
git -C "$tmp_root" commit -qm fixture
if (cd "$tmp_root" && env -u SPECIFY_FEATURE bash .specify/scripts/bash/setup-tasks.sh --json >/dev/null 2>&1); then
  echo 'expected non-feature branch to fail' >&2
  exit 1
fi

echo 'task setup checks passed'
