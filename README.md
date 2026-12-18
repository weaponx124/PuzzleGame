# PuzzleGame

Local co-op escape-room puzzle game (working title). Godot 4.7.2, GDScript. See [docs/DESIGN.md](docs/DESIGN.md) and the plan in [docs/ROADMAP.md](docs/ROADMAP.md).

## Play

Open the folder in Godot 4.7.2 (or newer) and press F5, or `godot --path .`.

In the lobby, player 1 presses any key, click or controller button to join. Player 2 joins the same way
on another device. Player 1 presses Enter or Start to begin; with nobody else joined, that's a solo game. If there's a
save, Enter / Start continues it and Tab / Y starts a new heist (erasing the save).
In game, pause → Restart replays any room you've reached from its start, or starts a new heist.

Solo testing shortcuts:

```bash
godot --path . -- --solo        # skip the lobby, straight into a solo game
godot --path . -- --solo --level=gadget_room   # start in a given room
godot --path . -- --continue    # continue the saved heist, solo
```

In a solo game (debug builds), **F2** / controller **Back** adds a test partner body and **F3** / **Back**
swaps which body you control, so two-person puzzles can be tested alone.

## Automation

```bash
tools/run_tests.sh              # headless test suite (tests/test_*.gd)
godot --headless --path . -- --run-tests --test=gadget   # only tests whose file or name matches
tools/capture.sh inspect        # render a scenario screenshot to captures/inspect.png
python3 tools/gen_placeholder_sfx.py   # regenerate placeholder sounds in audio/sfx/
```

Screenshot capture works without a GPU (xvfb + Mesa lavapipe). Scenarios are in `tests/scenarios.gd`.

## Layout

```
scripts/core/         autoloads: Settings, GameState, InputRouter, Sfx, DevTools; PlayerInput, SaveSystem
scripts/player/       Player controller, split-screen PlayerView, HUD
scripts/interaction/  Interactable, Inspectable, PuzzlePart, Dial
scripts/interaction/  also Pickup, ItemSocket, PushButton, Lever, Drawer, FlagMover (docs/TOOLKIT.md)
scripts/items/        ItemDef, Inventory, ProceduralGear
scripts/puzzles/      puzzle logic (lockbox, two-part lock, keypad, rings, tiles, mirrors, beams)
items/                item definitions (.tres)
audio/sfx/            sound effects (placeholders for now)
scenes/               main, player, props, levels
tests/                test cases, test runner, capture scenarios
tools/                shell entry points
```
