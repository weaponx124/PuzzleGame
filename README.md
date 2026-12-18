# PuzzleGame

Local co-op escape-room puzzle game (working title). Godot 4.8, GDScript. See [docs/DESIGN.md](docs/DESIGN.md).

## Play

Open the folder in Godot 4.8 and press F5, or `godot --path .`.

In the lobby, player 1 presses any key, click or controller button to join. Player 2 joins the same way
on another device. Player 1 presses Enter or Start to begin.

## Automation

```bash
tools/run_tests.sh              # headless test suite (tests/test_*.gd)
tools/capture.sh inspect        # render a scenario screenshot to captures/inspect.png
```

Screenshot capture works without a GPU (xvfb + Mesa lavapipe). Scenarios are in `tests/scenarios.gd`.

## Layout

```
scripts/core/         autoloads: InputRouter, PlayerInput, GameState, DevTools
scripts/player/       Player controller, split-screen PlayerView, HUD
scripts/interaction/  Interactable, Inspectable, PuzzlePart, Dial
scripts/puzzles/      puzzle logic (CombinationLockbox)
scenes/               main, player, props, levels
tests/                test cases, test runner, capture scenarios
tools/                shell entry points
```
