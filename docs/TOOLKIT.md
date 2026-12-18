# Puzzle toolkit

The building blocks puzzles are made from. Each one is a script you attach to a Node3D
(or a ready-made prop scene in `scenes/props/`). Puzzles talk to each other through
**GameState flags**: a part sets a flag when something happens; other parts unlock or
move when that flag is set. Most chains need no code at all.

Collision rule: every clickable part needs a `StaticBody3D` hitbox on physics layer 2.
Inspectable shells use layers 1+2 (value 3) so they also block walking and line of sight.

## Containers

| Script | What it is | Key settings |
|---|---|---|
| `Inspectable` | Something you zoom into. Parts under it are worked with the cursor. | `view_offset`, `focus_offset` (camera placement), `prompt` |
| `CombinationLockbox` | Inspectable with N dials and a lid. | `code`, `solved_flag`; child `Reward` (a Pickup) unlocks on solve |

## Parts (`PuzzlePart`)

Every part has `require_inspect` (only usable inside a close-up) and `requires_flag`
(does nothing, says "Locked", until that flag is set). Every part works with **drag**
and with **steps** (scroll wheel / LB-RB / d-pad), so it's fine on a controller.

| Script / prop | Behaviour | Key settings | Emits / sets |
|---|---|---|---|
| `Dial` / `props/dial.tscn` | Rotary dial with numbered positions | `positions`, `value` | `value_changed` |
| `PushButton` / `props/push_button.tscn` | Momentary or toggle press; animates `Moving` | `toggle`, `press_offset`, `press_rotation_degrees` | `pressed`, `toggled` |
| `Lever` / `props/lever.tscn` | Throw by drag or click; `Handle` pivots | `spring_return`, `latch_in_solo`, `on_flag` | `switched`, flag mirrors state |
| `Drawer` | Slides `Moving` along an axis: drawers, panels, hatches | `travel`, `axis`, `drag_direction`, `open_flag` | `opened`, `closed` |
| `ItemSocket` | Takes a specific item (gear on axle, key in lock) | `accepts` (item id), `filled_flag`, `empty_hint`; child `Anchor` | `filled` |
| `Pickup` | An item lying in the world | `item` (an `ItemDef`) | `taken` |

## Reactions

| Script | Behaviour | Key settings |
|---|---|---|
| `FlagMover` | Moves/rotates itself when a flag turns on: hidden panels, doors | `flag`, `move_by`, `rotate_by_degrees`, `duration`, `delay`, `sfx` |
| `TwoPartLock` | Together puzzle: a lever must be held while a button is pressed | `hold_part`, `trigger_part`, `solved_flag` |

## Items

An item is an `ItemDef` resource in `items/` (`id`, `display_name`, `description`, `model`).
Models are scenes in `scenes/items/` built facing +Z. Players can pick items up, examine them
(Tab / Y; drag or right stick to turn them over), switch which one they hold (scroll / LB-RB),
give the held item to their partner (look at them + interact) or drop it (Q / B).

## Sound

`Sfx.play_at(&"name", node)` plays `audio/sfx/name.ogg` or `.wav` at that node; missing files are
silently skipped. Current files are synthesized placeholders from `tools/gen_placeholder_sfx.py`;
drop a real recording in with the same name to replace one.

## Solo variants

Two-person parts check `GameState.solo`. Today: `Lever.latch_in_solo` (a spring lever clicks into
place in solo). Every room must be finishable solo; see docs/DESIGN.md.

## Example chain (test room)

Lockbox code (clue on far wall) → brass gear → clock's empty axle (`ItemSocket`, sets
`gear_placed`) → compartment door opens (`FlagMover`) → brass key (`Pickup`,
`requires_flag = gear_placed`) → desk keyhole (`ItemSocket`, sets `drawer_unlocked`) → drawer
(`requires_flag = drawer_unlocked`) → poem. Separately: HOLD lever (west wall) + RELEASE button
(east wall) → exit door (`TwoPartLock` → `exit_open` → `FlagMover`).
