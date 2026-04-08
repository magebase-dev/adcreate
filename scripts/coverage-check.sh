#!/usr/bin/env bash
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

threshold=80
tmp_output="$(mktemp)"
trap 'rm -f "$tmp_output"' EXIT

mix test.coverage 2>&1 | tee "$tmp_output"

total_coverage="$(awk '/\| Total$/ { gsub("%", "", $1); coverage = $1 } END { if (coverage != "") print coverage }' "$tmp_output")"

if [[ -z "$total_coverage" ]]; then
  echo "Failed to parse total coverage from mix test.coverage output" >&2
  exit 1
fi

if ! awk -v coverage="$total_coverage" -v threshold="$threshold" 'BEGIN { exit !(coverage > threshold) }'; then
  echo "Total coverage ${total_coverage}% must be greater than ${threshold}%" >&2
  exit 1
fi