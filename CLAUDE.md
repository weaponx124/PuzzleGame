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
- Parts with state join group "persist" with save_state()/load_state(); saves key them by node path,
  so don't rename nodes in existing rooms. Add a Hint (tiered) for every new puzzle and three
  loot Pickups (ItemDef.loot_value > 0) per room. Saves from scripted runs go to user://save_test.json.
- Run a subset of tests: `godot --headless --path . -- --run-tests --test=<file or name part>`.
- Tweens run in real time, faster than headless frames: wait with tree.create_timer in tests.
- Compare StringNames with `String(a) < String(b)` when sorting; `<` on StringName is not alphabetical.
- Art: materials from `materials/`, props from `scenes/decor/`; adding either is described in
  docs/TOOLKIT.md "Art". Every downloaded model must be CC0 or CC-BY and credited in CREDITS.md
  (tools/sketchfab.py does both). Shrink GLB textures with tools/shrink_glb.py before committing.
- tests/test_walkability.gd flood-fills every room with the player's capsule: props must never wall
  off a corner or a puzzle. Add a new room to its ROOMS list. Aim is forgiving (player.gd
  FOCUS_SLACK_DEGREES / PICK_SLACK_PX): don't make hitboxes pixel-perfect to compensate.
- A heist starts in scenes/levels/study.tscn (tools/gen_study.py); tests and captures start in the
  toolkit sandbox test_room.tscn (main.gd SANDBOX_LEVEL) and `change_level` to a room. Every Hint
  needs a `spot` (the solve confetti). Meshes get ink outlines via material_overlay
  (Level.outline); don't give props their own overlay.
- Difficulty rises room by room (`Level.tier`, docs/DIFFICULTY_AUDIT.md). No puzzle may be solvable
  by guessing or spamming: small answer spaces need a deliberate commit and a `GuessGuard`
  (scripts/core/guess_guard.gd). Never auto-solve the moment a dial or hand passes the answer.
- Writing in a close-up is often too small to read: give every multi-line note or card inside an
  Inspectable a `NotePart` child (click to read full-screen). A loose Pickup within 0.8 m of the
  inspected object can be taken from its close-up, so keys in drawers and bases needn't be children.
