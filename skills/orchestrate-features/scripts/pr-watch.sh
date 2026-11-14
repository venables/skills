#!/usr/bin/env bash
# pr-watch.sh: wait until a pull request changes, tell a terminal, and exit.
#
#   pr-watch.sh <pr-url> <terminal>
#
# Start it in the background from the session that owns the PR:
#
#   hc run --bg --rm --no-notify --name "prw-<slug>" -- \
#     <path>/pr-watch.sh <pr-url> "$HC_TERMINAL_ID"
#
# It polls the PR every PR_WATCH_EVERY seconds (default 60). When the state,
# the checks, the reviews, the comments, or the conflict state change, it
# sends one line to <terminal> with `hc send` and exits. Start it again after
# the change is handled. It exits without a message after PR_WATCH_MAX polls
# (default 720, about 12 hours).
set -euo pipefail

url="${1:?usage: pr-watch.sh <pr-url> <terminal>}"
terminal="${2:?usage: pr-watch.sh <pr-url> <terminal>}"
every="${PR_WATCH_EVERY:-60}"
max="${PR_WATCH_MAX:-720}"

# One line that changes when something a person must act on changes.
snapshot() {
  gh pr view "$url" --json state,mergeable,reviewDecision,statusCheckRollup,comments,reviews --jq '[
    "state=" + .state,
    "conflicts=" + (.mergeable == "CONFLICTING" | tostring),
    "review=" + (.reviewDecision // "none"),
    "failed=" + ([.statusCheckRollup[]? | select((.conclusion // .state // "") | test("FAILURE|ERROR|TIMED_OUT|CANCELLED"))] | length | tostring),
    "pending=" + ([.statusCheckRollup[]? | select((.status // "") | test("QUEUED|IN_PROGRESS|PENDING"))] | length | tostring),
    "comments=" + (.comments | length | tostring),
    "reviews=" + (.reviews | length | tostring)
  ] | join(" ")'
}

key() { sed 's/ pending=[0-9]*//' <<<"$1"; }

before="$(snapshot)"
for ((poll = 0; poll < max; poll++)); do
  sleep "$every"
  now="$(snapshot)" || continue
  # Checks that only start or finish green are not news.
  if [[ "$(key "$now")" != "$(key "$before")" ]]; then
    hc send -- "$terminal" "PR watch: $url changed. Before: $before. Now: $now."
    exit 0
  fi
  before="$now"
done
