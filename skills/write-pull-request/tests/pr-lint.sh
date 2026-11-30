#!/usr/bin/env bash
#
# pr-lint.sh must finish quickly on a long PR body under the bash that ships
# with macOS (3.2), and must still reject a body that is only whitespace.
#
# Runs against local fixtures: no network, no gh.

set -euo pipefail

skill_dir="$(cd "$(dirname "$0")/.." && pwd)"
script="$skill_dir/scripts/pr-lint.sh"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/pr-lint.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
failures=0
limit_seconds=10
shell_bin=/bin/bash

check() {
  local name=$1 expected=$2 actual=$3
  if [[ "$actual" == "$expected" ]]; then
    printf 'ok    %s\n' "$name"
  else
    printf 'FAIL  %s\n      expected: %s\n      actual:   %s\n' "$name" "$expected" "$actual"
    failures=$((failures + 1))
  fi
}

# Runs pr-lint.sh with the body file, and kills it after $limit_seconds.
# Prints the exit code, or "timeout" when the kill (SIGTERM, 143) stopped it.
run_lint() {
  local body_file=$1 pid watcher rc
  "$shell_bin" "$script" --repo-template "Add a slow-body test" "$body_file" \
    > "$tmp/out.txt" 2>&1 &
  pid=$!
  ( sleep "$limit_seconds" && kill "$pid" 2>/dev/null ) &
  watcher=$!
  rc=0
  wait "$pid" || rc=$?
  kill "$watcher" 2>/dev/null || true
  wait "$watcher" 2>/dev/null || true
  if [[ "$rc" -eq 143 ]]; then
    echo timeout
  else
    echo "$rc"
  fi
}

# About 16 KB of short sentences: the size of a large audit PR body.
long_body="$tmp/long.md"
{
  echo "Trims the agent instructions."
  echo
  echo "## Why"
  echo
  for i in $(seq 1 400); do
    echo "Line $i keeps one rule short."
  done
} > "$long_body"

check "long body finishes in ${limit_seconds}s" "0" "$(run_lint "$long_body")"

blank_body="$tmp/blank.md"
printf '  \n\t\n' > "$blank_body"
check "whitespace-only body fails" "1" "$(run_lint "$blank_body")"
grep -q "body is empty" "$tmp/out.txt" \
  && printf 'ok    %s\n' "whitespace-only body says it is empty" \
  || { printf 'FAIL  %s\n' "whitespace-only body says it is empty"; failures=$((failures + 1)); }

[[ "$failures" -eq 0 ]]
