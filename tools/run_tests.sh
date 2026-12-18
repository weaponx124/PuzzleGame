#!/usr/bin/env bash
# Run the automated test suite headless. Exit code 1 if any test fails.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -- --run-tests
