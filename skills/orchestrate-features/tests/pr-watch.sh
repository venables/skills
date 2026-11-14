#!/usr/bin/env bash
# Tests pr-watch.sh with fake gh and hc programs.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

# Fake gh: prints the next line of $tmp/snapshots at each call; repeats the last.
cat >"$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
n=$(cat "$FAKE/count" 2>/dev/null || echo 0)
n=$((n + 1)); echo "$n" >"$FAKE/count"
total=$(wc -l <"$FAKE/snapshots")
[ "$n" -gt "$total" ] && n=$total
sed -n "${n}p" "$FAKE/snapshots"
GH
# Fake hc: records its arguments.
cat >"$tmp/bin/hc" <<'HC'
#!/usr/bin/env bash
echo "$*" >>"$FAKE/sent"
HC
chmod +x "$tmp/bin/gh" "$tmp/bin/hc"

run() {
  rm -f "$tmp/count" "$tmp/sent"
  FAKE="$tmp" PATH="$tmp/bin:$PATH" PR_WATCH_EVERY=0 PR_WATCH_MAX="${1:-5}" \
    "$here/scripts/pr-watch.sh" https://example.test/pr/1 t9
}
check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; exit 1; fi; }

base="state=OPEN conflicts=false review=none failed=0 pending=0 comments=0 reviews=0"

printf '%s\n%s\n' "$base" "${base/comments=0/comments=1}" >"$tmp/snapshots"
run
check "a new comment sends one message" '[ "$(wc -l <"$tmp/sent")" -eq 1 ] && grep -q "send -- t9 PR watch: https://example.test/pr/1 changed" "$tmp/sent"'

printf '%s\n%s\n' "$base" "${base/failed=0/failed=2}" >"$tmp/snapshots"
run
check "a failed check sends a message" 'grep -q "failed=2" "$tmp/sent"'

printf '%s\n%s\n' "$base" "${base/state=OPEN/state=MERGED}" >"$tmp/snapshots"
run
check "a merge sends a message" 'grep -q "state=MERGED" "$tmp/sent"'

printf '%s\n%s\n%s\n' "$base" "${base/pending=0/pending=3}" "$base" >"$tmp/snapshots"
run 3
check "checks that start and end green send nothing" '[ ! -e "$tmp/sent" ]'

printf '%s\n' "$base" >"$tmp/snapshots"
run 3
check "no change sends nothing and the watch ends" '[ ! -e "$tmp/sent" ]'
