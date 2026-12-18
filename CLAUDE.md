# Project notes for Claude

- Godot 4.7.2 + GDScript, Forward+ renderer. Local 2-player split-screen co-op puzzle game; see docs/DESIGN.md.
- Run `tools/run_tests.sh` after every change; add a test in `tests/test_*.gd` (extends TestCase) for new
  puzzle logic. Tests drive players through virtual input (`player.input.v_down`, `v_cursor`, `v_move`).
- Visual check: `tools/capture.sh <scenario>` then look at captures/<scenario>.png. Add scenarios in
  tests/scenarios.gd. captures/ is git-ignored.
- Input: never read Godot InputMap actions in gameplay code. Read the player's `PlayerInput`
  (`just_pressed`, `move`, `look`, `cursor`, `nudge`) so per-device routing keeps working.
- Every new PuzzlePart must work with both drag and `nudge()` steps, so it's playable on a controller.
- Every room must be completable solo. Two-person puzzles read `GameState.solo` to enable their solo
  variant, and need a test for both modes (tests/test_solo.gd shows how to start a solo session).
- Puzzle building blocks and how they chain through GameState flags: docs/TOOLKIT.md. Prefer wiring
  existing parts with flags over new scripts.
- Interaction colliders go on physics layer 2 ("interact"); world collision is layer 1. Inspectable
  shells use layer 3 (both) so they block line of sight.
- tools/run_tests.sh also fails on any SCRIPT ERROR in the log. GDScript can't infer `:=` from
  untyped loop vars or Variant returns; give those an explicit type.
- Scenes are hand-written .tscn: use `position` / `rotation_degrees` instead of raw Transform3D.
- Compare StringNames with `String(a) < String(b)` when sorting; `<` on StringName is not alphabetical.
