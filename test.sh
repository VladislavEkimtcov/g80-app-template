#!/usr/bin/env bash
# test.sh — host tests: run the app headless with a key script, check what it told the launcher, keep
# screenshots (build/host/<id>/screens/*.png), then the target build. Exit 0 = all pass.
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
G80_PLATFORM="${G80_PLATFORM:-$D/../g80-platform}"
export G80_PLATFORM
APP="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$D/app.json")"
B="$D/build/host/$APP"
fail() { echo "FAIL: $*" >&2; exit 1; }
exec 3<&-   # never hand an inherited fd 3 (the launcher protocol) to the app under test

"$D/build.sh" host >/dev/null
T="$B/screens"; rm -rf "$T"; mkdir -p "$T/app"
export G80_LOG_DIR="$T/log"

echo "== headless: safety disclaimer (not in P), passenger button, count, reset, BACK"
cat > "$T/script.txt" <<'S'
parked 0
shot 00_safety_disclaimer
key jog press 5
tap 640 455
shot 01_start
key jog press 3
expect-title count 3
shot 02_counted
key push press
expect-title count 0
key up press
key back press
S
G80_HEADLESS="$T/run" G80_SCRIPT="$T/script.txt" G80_APP_DIR="$T/app" G80_DATA_DIR="$T/data" "$B/$APP" || fail "app exit $?"
[ -f "$T/app/passenger_ack.json" ] || fail "missing passenger_ack.json deposit in G80_APP_DIR"
cmp -s "$T/run/00_safety_disclaimer.png" "$T/run/01_start.png" && fail "safety disclaimer was not shown/dismissed"
grep -q '^title count 3$' "$T/run/proto.txt" || fail "jog did not count to 3"
tail -1 "$T/run/proto.txt" | grep -q '^back-unhandled' || fail "BACK must end in back-unhandled"
ls "$T/run"/*.png >/dev/null 2>&1 || fail "no screenshots"
grep -q '"count": 1' "$T"/data/save/hello.json 2>/dev/null || grep -rq '"count": 1' "$T/data" || fail "count not saved on quit"

echo "== target build (links against the car's libraries)"
"$D/build.sh" target
echo "test.sh: all passed"
