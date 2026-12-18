#!/usr/bin/env bash
# Run the automated test suite headless. Fails if any test fails OR any script error is logged.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
LOG=$(mktemp)
"$GODOT" --headless --path . -- --run-tests 2>&1 | tee "$LOG" | grep -vE "^Godot Engine|^$"
STATUS=${PIPESTATUS[0]}
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$LOG"; then
  echo
  echo "Script errors were logged:"
  grep -E -A2 "SCRIPT ERROR|Parse Error|Failed to load script" "$LOG" | head -40
  STATUS=1
fi
rm -f "$LOG"
exit $STATUS
