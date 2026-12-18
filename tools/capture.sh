#!/usr/bin/env bash
# Render a screenshot of a scripted scenario (see tests/scenarios.gd).
# usage: tools/capture.sh [scenario] [out.png]
# Works without a GPU (xvfb + Mesa lavapipe), just slowly.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
SCENARIO=${1:-overview}
OUT=$(realpath -m "${2:-captures/$SCENARIO.png}")
mkdir -p "$(dirname "$OUT")"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
xvfb-run -a -s "-screen 0 1920x1080x24" \
  "$GODOT" --path . --resolution 1920x1080 --rendering-driver vulkan \
  -- --capture="$OUT" --scenario="$SCENARIO" --players=2
