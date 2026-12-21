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

`Inspectable` also has `requires_flag` + `locked_hint` (can't be used yet), `view_fov` (a small
value zooms, e.g. 3 for a telescope) and `clue_title` / `clue_text` (copied to the journal the
first time someone looks).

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
| `Pickup` | An item lying in the world. With a `requires_flag` it stays hidden until the flag is set and appears `reveal_delay` s later, as its lid opens, so it can't show through a door; `hide_while_locked = false` for things meant to be seen first (in the pond) | `item` (an `ItemDef`), `hide_while_locked`, `reveal_delay` | `taken` |
| `RingStack` + `CodeLock` | Concentric letter/symbol rings, built in code; the lock is solved when every dial under it shows `code` | `rings` (one symbol list per ring); lock: `code`, `solved_flag` | flag |
| `Keypad` | 12-key pad with a display; ✓ checks the entry | `code` (string), `solved_flag` | `solved`, flag |
| `SlidingTiles` | N×N sliding-tile puzzle, seeded legal shuffle | `size`, `labels`, `tile_size`, `shuffle_seed`, `solved_flag` | `solved`, flag |
| `NoteKeys` | A row of six gem-coloured keys (Ruby, Amber, Emerald, Sapphire, Amethyst, Pearl), built in code; each press plays `sound_prefix`+index. Solved when the last notes played match `tune`; with no `tune` it just plays (for a `Duet`) | `tune` (key indices), `solved_flag`, `requires_flag` (keys are mute until set), `silent_hint` | `note_played`, flag |
| `Duet` (a Node3D, not a part) | Listens to two `NoteKeys` rows and wants `tune` played across them in turns, `leader` first. In co-op each note must come within `window` seconds of the last, so one player sits at each; solo has no clock. A wrong note or turn starts again | `leader`, `follower` (paths to NoteKeys), `tune`, `window`, `solved_flag` | `solved`, `progressed`, flag |
| `HarpStrings` (strings: `HarpString`) | Plucked strings built in code between `bottoms[i]` and `tops[i]`; each plays `sound_prefix`+index and shivers. Solved when the last plucks match `tune`: then the strings play it back. Show the tune as something to work out (birds on wires), not only to hear | `tune`, `bottoms`, `tops`, `colors`, `names`, `sound_prefix`, `solved_flag` | `solved`, flag |
| `Gramophone` (the crank) | Once its needle socket is filled (`requires_flag`) a press plays the `record` sound, spins a `../Turntable`, then writes `transcript` into the journal and sets `heard_flag` | `record`, `duration`, `transcript`, `heard_flag` | `played`, flag |
| `MusicBox` (the winding crank) | Click or nudge to play `tune`: rings `note_<i>`, spins a `Crank` child and flashes the matching jewel in a row built at `jewels_path`. Plays nothing until `cylinder_flag` is set. First full play writes the tune into the journal | `tune`, `cylinder_flag`, `heard_flag`, `note_gap`, `jewels_path` | `played`, flag |
| `PipeGrid` (tiles: `PipeTile`) | A panel of pipe sections, built in code; click turns a section a quarter turn, nudge turns either way. Water enters at the source once `water_flag` is set (empty: from the start); sight glasses light where it reaches; solved when it flows out of the sink and `solve_requires` is on. Extra `outlets` hold a live flag on while water leaves through them (and off when it stops) | `layout` (rows of I/L/T/+, lower case = fixed), `rotations`, `source_cell`/`source_side`, `sink_cell`/`sink_side` (N 1, E 2, S 4, W 8), `water_flag`, `solve_requires`, `solved_flag`, `outlets`/`outlet_sides`/`outlet_flags` | `solved`, flags |
| `TiltMaze` (knobs: `TiltKnob`) | A marble maze built in code from text rows (`#` wall, `o` start, `x` hole). Each `TiltKnob` (click or nudge) tilts it N/E/S/W and the marble rolls until a wall stops it; a knob with `dir` "R" starts again. The marble's cell is saved | maze: `layout`, `cell`, `solved_flag`, `wall_material`, `floor_material`; knob: `dir`, `maze_path` | `solved`, flag |
| `Swing` | Something on a hinge (origin on the hinge): click toggles, drag swings, nudge opens/closes. Works while walking | `open_degrees`, `open_flag` (set once opened) | `opened`, flag |
| `ClockHands` | A settable clock face built in code: turn the minute hand (drag, or nudge 5 minutes) and the hour hand follows | `target` (minutes after 12), `start`, `dial_material`, `solved_flag` | `solved`, flag |
| `Telephone` (Node3D; parts `TelephoneHandset`, `DialHole`) | A talking candlestick phone. Rings at the start (`ring_on_start`) or when `ring_flag` turns on; lifting the handset answers `incoming`. Its rotary dial (`Plate` with `DialHole` children, one per digit) rings out to `numbers`. A call is a list of lines: "Name: words" is babbled (pitch from `voices`) and subtitled for both players, "~sound*N" plays a sound N times (the cuckoo), "..." pauses. At the end the transcript goes in the journal and `<call>_heard` is set | `incoming`, `numbers` (number → call), `calls` (call → lines), `voices`, `wrong_number`, `number_length` | `call_started`/`call_ended`, flags |
| `ScrewPanel` (parts: `Screw`) | A panel held by screws. Hold the `tool` item (screwdriver) and click or nudge a screw, even while walking: it spins out and drops. All out: `solved_flag` (pair it with a `FlagMover` that drops the grille) | panel: `solved_flag`; screw: `tool`, `spin_axis`, `out_by` | flag |
| `SpotDifference` (parts: `Spot`, `SpotMiss`) | Spot the difference on a picture against another one elsewhere in the room. `Spot` children (round hotspots built in code, `radius`) ring red when clicked; a `SpotMiss` hitbox behind them answers clicks on the plain canvas. Both show the same prompt, so hovering gives nothing away. All found: `solved_flag`, and the picture stops reacting | `solved_flag`, `ring_material`; spot: `radius` | `found`, `solved`, flag |
| `NoteBoard` (per slot: `ItemSocket` + `NoteTurner`) | A torn note to piece together. Each slot has a socket for one piece and a turner beside it; a pinned piece goes up turned `start_turns` quarter turns, and clicking (nudging) it turns it. Every piece in and upright: `solved_flag`, and `journal_text` goes in the journal | board: `solved_flag`, `journal_title`, `journal_text`; turner: `socket_path`, `start_turns`, `requires_flag` (the socket's `filled_flag`) | `solved`, flag |
| `MouseRun` (with an `ItemSocket` nest and `Lever`s) | A clockwork mouse runs through tunnels in the walls. Once the nest socket is filled (`requires_flag`), click or nudge to wind it: it follows `graph` from `start`, each junction going to its first place with its lever up or its second with the lever down, and you hear it scurry from marker to marker (`ways_path` children named for the places). It pops out at the end (`runner_path`), the players are told `ends[end]` ("~sound text" plays a sound first), and it goes home. Reaching `goal` sets `solved_flag`. Pair it with a map of the tunnels somewhere else, so one player reads and one sets levers | `graph`, `levers` (junction → Lever path), `ends`, `start`, `goal`, `ways_path`, `runner_path`, `socket_path`, `speed`, `solved_flag` | `ran`, flag |
| `SequenceGame` (buttons: `SequenceButton`) | Simon says. The first press starts the show: a lamp elsewhere (`lamp_path`, children `Lens0..N`) flashes the first `rounds[0]` notes of `sequence`, and the buttons must repeat them; each round adds notes. A wrong press buzzes and replays the round. In co-op the buttons stay dark, so one player watches the lamp and calls out; solo (or `show_on_buttons`) the button caps flash too. Each button has a `Cap` mesh with its own emissive material | `sequence`, `rounds`, `lamp_path`, `sound_prefix`, `flash_time`, `gap`, `solved_flag`; button: `index`, `colour_name` | flag |
| `PairsGame` (cards: `PairsCard`) | A memory game. Each card has a `Flip` child (back on +Z, face turned 180°) and a `pair` name; turn two over, a match stays up, a miss flips back after `show_time`. All matched: `solved_flag`. Matched cards are saved | `solved_flag`, `show_time`; card: `pair` | flag |
| `WhackGame` (targets: `WhackTarget`; starter: `WhackStart`) | Whack-a-mole, on foot. `WhackStart` (hold its `tool`) starts a round: targets pop up one by one (their `Visual` child grows in) and anyone swats them; `need` hits within `time_limit` sets `solved_flag`, else "grows back" and the starter works again. Solo, targets stay up longer (`solo_pop_time`). A counter floats above. The starter takes the tool on a win | `need`, `time_limit`, `pop_time`, `solo_pop_time`, `interval`, `solved_flag`; start: `game_path`, `tool`, `start_text` | `solved`, `lost`, flag |
| `Swivel` (a set: `SwivelSet`, a Node3D) | Something that turns on the spot in `steps` (a garden gnome on its plinth): click turns it one step, nudge either way, even while walking. Its `Turn` child rotates; step 0 faces local +Z, steps go anticlockwise seen from above. `SwivelSet` watches every Swivel under it: all on `target` → they lock and `solved_flag` is set | `steps`, `step`, `target`; set: `solved_flag` | `turned`; set: `solved`, flag |
| `TuneGlass` (a set: `GlassSet`, a Node3D) | A musical glass. Click taps it (rings `sound_prefix` + note); scroll / LB-RB or drag up and down pours water in or out. More water, lower note: `water` 0..`max_water` rings note `max_water - water`. Needs a `Water` child (a 1 m tall mesh it scales). `GlassSet` watches the glasses under it: every glass with a `target_water` (>= 0) holding it → `solved_flag`, and they can't be poured any more | `water`, `target_water`, `max_water`, `water_height`; set: `solved_flag` | `poured`; set: `solved`, flag |
| `GearBoard` (pegs: `GearPeg`; handle: `GearCrank`) | A pegboard gear train. The first and last pegs carry fixed gears (`fixed_radius`); the rest take gear items (`gear_small` / `gear_medium` / `gear_large`: click to put one on or swap, with empty hands to take it back). Turning the crank (click a half turn, drag, nudge a quarter) turns each gear whose teeth just meet the last (distance = sum of radii, `MESH_SLACK`); too big jams with a shudder, too small spins free. The last gear turning sets `solved_flag` | board: `solved_flag`; peg: `index`, `fixed_radius`; crank: `board` | `cranked`, flag |
| `SeatingPlan` (cards: `PlaceCard`) | Place cards round a table: `Seat0..N` Marker3D children are the places. Click a card to lift it, click another to swap them; nudge shifts a card one seat round. Works while walking. Every guest where `solution` says → `solved_flag`, and the cards freeze. Seats are saved | `solution` (guest per seat), `solved_flag`; card: `guest`, `seat` | `swapped`, `solved`, flag |
| `MovedSet` (objects: `MovedObject`) | "What's been moved?" against a photograph. Every `MovedObject` says "Compare with the photograph"; one that really `moved` glides back to `home_position` / `home_rotation` when clicked (and counts), a decoy says it looks just as in the photo. All found → `solved_flag` | object: `moved`, `home_position`, `home_rotation`; set: `solved_flag` | `solved`, flag |
| `Telegraph` | Pull the lever: it taps `message` in Morse, clicking short and long and flashing the lamp at `lamp_path`. Solo (or `always_print`) it also drops one ticker-tape `Pickup` at `tape_anchor` (never two at once) | `message`, `lamp_path`, `repeats`, `dot`, `tape_item`, `tape_anchor`, `always_print`, `heard_flag` | `finished`, flag |
| `BellEngine` (gates: `BellGate`; starter: `EngineStart`) | A marble-run music machine. Once every `ready_flags` flag is on, cranking `EngineStart` drops marbles one per `interval` (`solo_interval` solo); each falls through `GateA` then `GateB` (left) or `GateC` (right) and rings `Bell0..3`. Gates are read as a marble reaches them, so you flip them between drops. The right `tune` → `solved_flag`; a wrong bell buzzes and stops the run. `Progress/Lamp*` light as notes come right | `tune`, `ready_flags`, `interval`, `solo_interval`, `fall_time`, `solved_flag`; gate: `right` | `rang`, `failed`, `solved`, flag |
| `Mirror` | Turns in steps around Y (click while walking, or nudge); reflects beams. Needs a `Pivot` child holding a body on layer 3 ("light") | `steps`, `step` | — |

A filled `ItemSocket` turns its `Hitbox` off, so whatever it's mounted on can be used afterwards.

## Puzzle boxes and set pieces (built in code)

| Script | What it is | Key settings |
|---|---|---|
| `GlobeBox` (Inspectable) | A floor globe: spin it (drag / nudge, 24 steps) until the right city is under the brass meridian, press the pole knob, and the northern hemisphere lifts. Contents are Pickups under it requiring `open_flag` | `map` (equirectangular), `target_step` (= round(longitude / 15)), `start_step`, `open_flag` |
| `Bookcase` (Inspectable) | A bookcase whose middle-shelf books are levers. Pull the right ones in order (`code`) and the cupboard opens; a wrong set thumps back | `books` ("colour:emblem"), `code`, `spine_texture`, `solved_flag` |
| `MagicLantern` (Inspectable) | A slide projector on a stand with a `LampSocket`, a `SlideSocket` and a `Focus` dial. Lit, it throws the slide on the `projection` quad; the picture is blurred by the wheel's distance from `focus_target`. The wheel's close-up can't see the wall | `projection`, `slides` (sharp → blurred), `focus_target`, `lamp_flag`, `slide_flag`, `lit_flag`, `focused_flag` |

Their textures (globe map, coat of arms, book spines, projected slides) come from
`tools/gen_study_textures.py`.

## Reactions

| Script | Behaviour | Key settings |
|---|---|---|
| `FlagMover` | Moves/rotates itself when a flag turns on: hidden panels, doors. With `follow` it moves back when the flag goes off (water that runs only while fed) | `flag`, `move_by`, `rotate_by_degrees`, `duration`, `delay`, `sfx`, `follow` |
| `TwoPartLock` | Together puzzle: a lever must be held while a button is pressed (no room uses it now; `TestCase.lever_rig()` keeps it tested) | `hold_part`, `trigger_part`, `solved_flag` |
| `LightEmitter` | Beam along its -Z; bounces off Mirrors (kept level), blocked by walls and people. | `requires_flag` (beam off until set), `color` |
| `LightTarget` | Lights up and sets a flag when a beam reaches its layer-3 body; optional `Glow` mesh | `lit_flag` |
| `PressurePlate` (Area3D) | A stone that sinks while a player stands on it; `pressed_flag` follows it. Solo: `latch_in_solo` makes it stay down once stepped on. Needs a CollisionShape3D child and a `Stone` child | `pressed_flag`, `latch_in_solo`, `sink` |
| `FlagGate` | Sets `result_flag` for good once all `flags` are on at the same time (two plates stood on together). | `flags`, `result_flag`, `sfx` |
| `LevelExit` (Area3D) | When every player stands inside, none is still reading or inspecting, and the flag is set, go to the next room | `next_level`, `requires_flag` |

## Clues, hints and loot

| Script | Behaviour | Key settings |
|---|---|---|
| `Readable` | A note or card. Read it full-screen; it's copied to the shared journal (J / D-pad ↓). Needs a layer-2 hitbox. Until `requires_flag` is on it shows `locked_text` instead (a label under water, caked in mud, behind briars) and goes in no journal | `title`, `text`, `add_to_journal`, `read_flag` (set when first read), `requires_flag`, `locked_text` |
| `NotePart` | Writing inside a close-up (a note, card or label) that's small on screen: a child of its Label3D. Click it in the close-up to read it full-screen; closing the reader goes back to the close-up. Builds its own hitbox over the label and takes the label's text. Any multi-line writing in a close-up should have one (`tools/convert_note_parts.py`) | `title`, `text` (defaults to the label's), `add_to_journal` (off: the close-up's clue usually covers it) |
| `Hint` (plain Node, put them under a `Hints` node) | Tiered hints in the pause menu while the puzzle is open: `requires_flag` set and `done_flag` not | `title`, `tiers`, `requires_flag`, `done_flag` |
| `Ping` | Placed by players (F / D-pad ↑); the partner sees it through walls and as an edge arrow | — |

Valuables are ordinary `Pickup`s whose `ItemDef.loot_value` is above 0: taking one adds to the
shared take instead of your pockets. Every room should hide three.

## Items

An item is an `ItemDef` resource in `items/` (`id`, `display_name`, `description`, `model`).
Optional: `clue_text` (journal entry when examined), `combine_with` + `combine_result` (examine
it and press Combine, C / X, while carrying the partner item), `loot_value`.
Models are scenes in `scenes/items/` built facing +Z. Players can pick items up, open their
pockets (Tab / Y: a panel of every item with icons, its description, a "+" on whatever it combines
with, and what the partner carries), examine the selected one (drag or right stick to turn it
over), switch which one they hold (scroll / LB-RB), give the held item to their partner (look at
them + interact) or drop it by holding Back for `Player.DROP_HOLD` seconds in the panel. A tap of
Back never drops anything. Icons are rendered from `model` by the `ItemIcons` autoload, so a new
item needs no icon art.

## Sound

`Sfx.play_at(&"name", node)` plays `audio/sfx/name.ogg` or `.wav` at that node; missing files are
silently skipped. Pitched sets: `note_0`..`note_5` (music box bells) and `organ_0`..`organ_5`, one
per gem key. Greenhouse: `plate`, `pipe_turn`, `water_flow`, `drain`, `snip`, `swivel` (a stone gnome grinding round). Parlour: `glass_0`..`glass_5` (musical glasses, an octave above the organ's `organ_0`..`organ_5`), `pour`. Study: `book`, `clock_chime`, `lamp_on`, `mouse_wind`, `mouse_skitter`, `mouse_squeak`, `mouse_trap`, `mouse_poof`. Music room: `harp_0`..`harp_4`, `piano_0`..`piano_5`, `gramophone` (the record: crackle, a murmur, then the harp phrase hummed). Current files are synthesized placeholders from `tools/gen_placeholder_sfx.py`;
drop a real recording in with the same name to replace one.

## Guessing

`GuessGuard` (scripts/core/guess_guard.gd) stops brute force: call `allow(player, at)` before an
attempt and `wrong(player, at)` after a wrong one; a few are free, then the part jams for longer each
time (`Level.tier` sets how many are free). `GlobeBox`, `ClockHands` (press its `Crown`; `confirm`
is on by default), `SpotDifference`, `MouseRun`, `MovedSet` and `FlagGate.wrong()` (via
`PressurePlate.wrong_gate`) use it. Tests that mean to brute-force set `GuessGuard.enabled = false`.

## Solo variants

Two-person parts check `GameState.solo`. Today: `Lever.latch_in_solo` (a spring lever clicks into
place in solo) and `PressurePlate.latch_in_solo` (a stepping stone stays down). Every room must be finishable solo; see docs/DESIGN.md.

## Saving

Progress autosaves a second after any flag, journal entry or loot changes, on entering a room,
and on pausing. Parts that hold state join the `persist` group and implement
`save_state() -> Dictionary` / `load_state(d)`; `SaveSystem` keys them by their path in the level,
so **don't rename nodes in a shipped room**. Main also keeps a GameState snapshot from when the
players first entered each room (`room_starts`, saved with the heist): pause → Restart replays a
room from that snapshot (later progress is undone) or starts a new heist. Give every Level a
`title` for that list. Taken pickups are removed by path; dropped items are
saved with their position. FlagMovers and locks restore themselves from flags in `_ready`.

## Example chain (the Dining Hall)

The Dining Hall (10 × 7 m) and the butler's pantry through a doorway in its east wall, reached
from the courtyard's garden door once R.'s card in the orchid house is read
(`greenhouse_card_read`). Open from the start: the photograph, the seating plan, the telegraph,
the shadow sculpture, the gear train. The old photograph on the east wall (rendered from the room
itself) shows four things since moved (`MovedSet`, `photo_matched`) → sideboard drawer: the large
gear → the pantry's gear train, with the small gear from the pantry counter and the medium from
the mantel (`GearBoard`, `gears_turned`) → the dumbwaiter rises with the butler's notes. Her
Ladyship's seating note (mantel) + the butler's notes → the place cards (`SeatingPlan`,
`seating_done`) → the épergne's lid lifts on the starting handle. The telegraph in the pantry taps
FIPP (`Telegraph`; solo it prints a tape) and the Morse chart hangs by the fire; the clerk's pad on
the telegraph desk says R. shifts each letter one place per room he had already robbed, so four
back → BELL → the bureau's
letter lock (`Dial`s with `symbols` + `CodeLock`, `bureau_open`) → R.'s letter with the tune.
Huddle: the shadow of the brass sculpture under the pantry lamp reads 742 at one angle of its
turntable (`Swivel` in a `SwivelSet`, `shadow_aligned`) → the wine cabinet's keypad (`wine_open`)
→ the marbles. Finale: the bell engine (`BellEngine`) wants the handle and the marbles
(`ItemSocket`s, `handle_fitted`, `marbles_loaded`) and R.'s tune, owl cog lyre orchid owl (the
rooms in the order he robbed them) → `bells_rung` → the prize door on R.'s card
(`dining_card_read`). Valuables: sugar tongs, napkin ring, gilt corkscrew. Generator:
`tools/gen_dining_hall.py`; answers and knobs: `docs/DINING_HALL_REVIEW.md`.

## Example chain (greenhouse and courtyard)

The greenhouse is a walled garden (22 × 17 m, outdoors) with the glasshouse along its north side;
you come in at the iron gate in the south wall. Open from the start, spread over the garden: the
stepping stones (west lawn), the three gnomes, the hedge maze (east) and the marble maze (in the
glasshouse). Gnomes: a riddle rhyme on the potting shed (the Fisher's heart is in his pond; the
Reader mustn't have the sun in his eyes, so he faces along his own shadow; Sleepy turns his back on
the cockerel weathervane on the gazebo, `tools/convert_gnome_riddles.py`); turn all three (`Swivel`s in a
`SwivelSet`, `gnomes_minded`) and the shed door swings open on the potting bench and the planting
plan. Hedge maze: walk it while a partner on the gazebo deck calls the turns (solo: read the maze
plan on the deck's wall first); the cherub at its heart holds the pump house key → the pump house
gate's lock (`ItemSocket`, `pump_unlocked`) → the pipe panel and the valve stem. Four carved
stepping stones ring the pond, and the plaque wants "the frog, and the one he'd sooner have for
supper": both stand on the frog's and the dragonfly's at once (`plate_south` + `plate_north` →
`FlagGate`, which `forbid`s the heron's and the fish's → `pond_drained`; solo, the right ones latch
and a wrong one springs them back up via `PressurePlate.resets`) → pruning shears and the water lily's label (a `Readable` with `requires_flag`) on the pond
bed; the shears snip the briars' stem and the briars thrash: swat eight shoots in 25 seconds
(`WhackGame`, `briars_cut`) and they fall away from the morning glory's label. The marble maze (`TiltMaze`, `maze_solved`) opens a drawer on the sprinkler rose → the
marigold bed's standpipe (`rose_fitted`). The pipework (`PipeGrid`) trickles once the pump house
is open; its outlets are stamped only I and II, so the person at the panel needs a partner
watching: pipe I (`beds_flowing`, live) dribbles at the standpipe in the glasshouse, and with the
rose `FlagGate` → `beds_watered` rinses the mud off the marigold's label. Huddle: the flower
clock's rings have lost their paint; the planting plan in the shed paints which flower grows in
which ring, and the labels time each flower against another: the morning glory opens at cock-crow,
the marigold four hours after it, the lily two hours before the marigold; only the almanac says the
cockerel on the gazebo crows at five (outer morning glory V, middle marigold IX, inner water lily
VII, `tools/convert_flower_clock_chain.py`) → flower clock
(`RingStack` + `CodeLock`, `flower_clock_open`) → valve wheel → water main (`valve_fitted`, full
pressure, the grid's `solve_requires`) → route to pipe II (`pipes_connected`) → the fountain out in
the middle of the garden fills and the iron flower opens → orchid key → orchid house door
(`orchid_unlocked`). Valuables: jade frog (pond bed), gilded scarab (pump house shelf), dewdrop
pendant (orchid house). Reached from the music room's vestibule once its card is read
(`music_card_read`). The planting plan comes from `tools/gen_greenhouse_textures.py`; the
courtyard (walls, shed, gnomes, maze, gazebo) from the one-off `tools/convert_courtyard.py`, which
also draws the maze plan.

## Example chain (music room and parlour)

The music wing is two rooms: the music room and, through a wide archway in its west wall, the
parlour (fireplace, card table, drinks cabinet, portrait). Open from the start: the portrait, the
card table and mantel clock, the musical glasses, the bench, the music box (to look at). Cards: four
playing cards lie on the card table (7♥, Q♠, 3♦, 10♣), each with one pencilled clock hand; Lady
Whitlock's note is a little whist deduction (My Lord's card gives the hours, Hobbs's the minutes; she and
Hobbs held one colour, hers higher; Mrs. Pell held the highest card) → 10♣ and 3♦ → set the mantel
clock (`ClockHands`, 4:45, `tools/convert_whist_clock.py`,
`parlour_clock_set`) → its base opens on the cabinet key → cabinet keyhole (`cabinet_unlocked`) →
drawer → winding key. The portrait on the parlour wall swings open on a hinge (`Swing`, `portrait_moved`) and uncovers
the bird print. The piano bench is a memory game (`PairsGame`): three cards show a bird's shape,
three a bird's name, and only the bird print in the parlour says which shape is which
(`bench_open`): a call-out through the arch → music cylinder. Glasses: three of the six glasses on
the drinks cabinet wear ribbons (ruby, emerald, sapphire) and "each ribbon sings with the organ
key of its own colour": play the organ key, pour until the glass matches; a glass tuned to the note
being played hums along and shivers (`GlassSet.organ`, `TuneGlass.resonate`) (`TuneGlass` +
`GlassSet`, `glasses_tuned`; one at the organ, one at the glasses, or walk between them solo) → the
cabinet's cupboard opens on the needle tin → gramophone (`needle_fitted`) → Whitlock's record
(`record_heard`; only at 78 r.p.m. on its `GramophoneSpeed` knob, which starts at 45 so Whitlock drawls):
he painted the harp's song when it "settled outside my window", and no crow ever sang a note → the
painting in the parlour (`HarpSong`): birds on five wires, longest at the bottom, are the harp's five
strings on their side; a wrought-iron treble clef marks the left end as the start, so read the songbirds left to right and skip the two crows → `HarpStrings` red,
blue, silver, green, silver (`harp_solved`, `tools/convert_harp_song.py`) → the case
at the harp's foot → fallboard key → piano fallboard (`fallboard_open`). Cylinder + winding key in
the music box → its tune (`tune_heard`). The box is engraved "Whitlock's Patent Retrograde
Movement" inside the lid and its crank turns the wrong way (`MusicBox.crank_turn`): it plays the duet
last note first, so the tune as heard is a trap → turn it round → `Duet`: organ leads, piano answers,
quickly in co-op, with a `GuessGuard` against key-by-key hunting (`organ_solved`) → conservatory doors. Valuables: pearls (music box drawer), emerald brooch (organ
drawer), silver baton (on the piano). Reached by the ladder in the gadget vault once the vault
card is read (`final_card_read`). The bird textures come from `tools/gen_music_textures.py`; the
parlour, its cards and glasses from the one-off `tools/convert_music_wing.py`; the retrograde
music box from `tools/convert_music_tighten.py`.

## Example chain (gadget room)

A small single room (6.4 × 6 m): the workbench, tiles, signal lamp, telescope, star chart and
arc lamp on the south and west, the signal buttons, wall safe and vault on the north wall. The calling card points at the signal lamp over the
door: it flashes a colour sequence and the four dark buttons are across the room on the north
wall, so one watches and calls the colours while the other presses, three rounds
(`SequenceGame`, `rings_open`) → brass tube. Sliding tiles lettered W H I T L O C K, with a
"PROPERTY OF ________" tag above the frame, so the target is the owner's name (`tiles_solved`) → bench
drawer → lens (and the cufflinks), on the bench. Tube + lens → spyglass
→ telescope cradle (`telescope_ready`) → the courtyard plaque gives the founding year in planet
signs, upside down as a telescope shows it (owl_plaque.png is drawn rotated 180°; read naively it
gives 7681); the star chart puts each sign on an orbit counted out from the Sun (☿ 1, ♆ 8, ♄ 6, ♅ 7) →
the wall-safe keypad 1867 (`keypad_open`) → signet ring + jewelled
monocle. Workbench clutter hides carbon rods (pencil jar), a
reflector (dish of screws) and a battery cell (floor) → rods + reflector → arc lamp head, + battery
→ arc lamp → the empty wall lamp (`lamp_fitted`) → three mirrors steer the beam
into the vault door's eye (`eye_lit`) and the signet ring goes in the seal beside it (`seal_set`) →
`FlagGate` → `vault_open`. Valuables: pocket watch (window sill), cufflinks (bench drawer), jewelled
monocle (safe). The plaque and chart are drawn by `tools/gen_gadget_textures.py`; the narrowing
comes from the one-off `tools/convert_gadget_narrow.py`; the letters, tag and inverted plaque
from `tools/convert_gadget_tighten.py`.

## Example chain (the Study)

`scenes/levels/study.tscn`, made by `tools/gen_study.py` (textures: `tools/gen_study_minigames.py`).
Open from the start: the ringing telephone (R. taunts you), the lockbox, the switchboard, the
two paintings, the globe. The lockbox lid shows an owl, an hourglass and a teacup, "Put me
through": on the switchboard above the desk, follow their tangled patch cords to the numbered
jacks → lockbox 6-2-9 (`lockbox_open`; the curios round the room are red herrings) → clockwork
mouse + a note corner. Nest the mouse by the hole in the north wall, set junction levers A, B, C
by Whitlock's blueprint of the mouse-ways on the east wall (one reads, one pulls), wind it
(`MouseRun`): A down, B up, C down sends it to the vent, whose grille it bumps open
(`vent_open`; wrong turns meet a mousetrap, the fireplace or the pinboard ledge) → cameo + a
corner. Circle the forger's four mistakes on the west-wall copy against the original over the
fireplace (`SpotDifference`, `forgery_spotted`) → it swings open on the snuffbox + a corner.
Letter (his London watch read seven while the city's bells struck noon; each meridian is an hour) →
five lines east → `GlobeBox` to Bombay (`globe_open`, `tools/convert_globe_hours.py`) → astrolabe + a corner. Four
corners on the pinboard, turned upright (`NoteBoard`, `note_whole`) → "dial her by name:
P-E-L-L" → the letters under the dial's numbers give 7 3 5 5: the housekeeper holds the phone to
the cuckoo, which calls six times, but she says it runs an hour fast (`housekeeper_heard`) → door
clock to 5:00 (`exit_open`).

## Example chain (the toolkit sandbox)

`scenes/levels/test_room.tscn`, the previous Study. Tests and captures start here (main.gd
`SANDBOX_LEVEL`); a new heist starts in the Study. Open from the start: lockbox, globe, portrait, lantern, door clock. Lockbox code (note on the east
wall, 3-1-4) → brass gear → clock's empty axle (`gear_placed`) → compartment → brass key → desk
keyhole (`drawer_unlocked`) → drawer → lantern slide. Letter on the desk ("the city of canals") →
`GlobeBox` turned to Venice, pole pressed (`globe_open`) → riddle card ("take them down as you
would read my arms") + the Whitlock arms above the fireplace → `Bookcase` (red key, blue moon,
green star, black anchor; `shelf_open`) → oil lamp. Lamp + slide → `MagicLantern`
(`projector_lit`), focused while the partner watches the east wall (`projector_focused`) → ten to
eleven → `ClockHands` on the exit door (`exit_open`). Valuables: astrolabe (globe), cameo locket
(niche behind the `Swing` portrait), silver snuffbox (side table).

## Art

**Handwriting.** Handwritten notes (Label3D with the NothingYouCouldDo font) are rendered large and
scaled down, with an outline in the ink colour to thicken the strokes: get the numbers from
`handwriting()` in `tools/convert_handwriting.py` (it also rescales an autowrap `width`). Put them on
paper that isn't pure white (about 0.84 albedo) so the page doesn't glare.

**Lighting.** Every Level adds `PuzzleLights` (scripts/fx/puzzle_lights.gd): a soft warm pool of
light over each open puzzle (an active Hint's `spot`), placed above it and out into the room; it
fades when the puzzle is solved, so what's lit is what's left. Close-ups bring up a soft key light
on the camera (`PlayerView.key_light`, the thief's lantern); zoomed views like the telescope don't.
Keep main lights' `light_specular` low (about 0.3) to avoid white glare on polished wood.
Depth of field in close-ups was tried and dropped: it blurred the whole close-up.

**Text.** Both fonts are imported as MSDF, so Label3D text stays sharp at any size. `Level`
slightly emboldens every Label3D without an outline (an outline in its own colour, more for the thin
handwriting font). Keep in-world text at least ~1.5 cm tall (`pixel_size × font_size`), and put
lettering on a plain, clean material: the mottled `brass` texture swallows small words.

**Close-up cameras.** An Inspectable's `view_offset` should look square on at what the player reads
or presses, close enough that it fills most of the view (the inspect camera's vertical FOV is 70°,
so a 0.3 m panel wants roughly 0.45 m). Nothing that sticks out (a knob, a frame rail) may hide the
numbers. `tools/capture.sh closeups_<study|gadget|music|greenhouse>` renders every close-up of a room
to `captures/closeups/` for review. A `Dial` lights the number it is set to, so it stays readable
even when the knob hides part of the ring.

**Wallpaper.** Each room's walls use `materials/wallpaper_<room>.tres`, drawn by
`tools/gen_wallpaper.py` (Study olive stripes, workshop teal lattice, music-room burgundy with notes).

**Cartoon look.** Every solid mesh in a level (and the players) gets ink outlines: the inverted-hull
shader `shaders/toon_outline.gdshader` as its `material_overlay` (`Level.outline()`; quads, planes and
see-through materials are skipped). `Level` also brightens and saturates each room's environment
(`STYLE_*` constants). Solving a puzzle is celebrated by `scripts/fx/celebration.gd`: when a Hint's
`done_flag` turns on, both players get a "… solved!" banner, a fanfare plays and gold confetti
bursts at the Hint's `spot` node. Give every Hint a `spot`.

- **Materials** live in `materials/*.tres`, made by `tools/gen_materials.py` from Poly Haven
  textures (`tools/fetch_polyhaven.py` downloads them to `assets/textures/`). Use them by
  ext_resource; `tools/use_materials.py scene.tscn sub_id=lib ...` swaps a scene's inline
  materials for library ones. Static architecture uses the world-triplanar variants
  (`wood_world`, `floor_parquet`, `floor_tiles`, `brick`, `soil`, `grass`, walls), moving parts
  the object-triplanar ones (`wood`, `wood_polished`, `brass`, `iron`, `leather`). Plain:
  `copper`, `iron_painted`, `terracotta`, and the transparent `glass` and `water`.
- **Rooms** are written by generators (`tools/gen_music_room.py`, `tools/gen_greenhouse.py`:
  `python3 tools/gen_greenhouse.py scenes/levels/greenhouse.tscn`, then
  `python3 tools/convert_courtyard.py` for the garden around it). Re-run after editing; add
  nodes freely but never rename one in a shipped room.
- **Decor** (furniture, clutter) is in `scenes/decor/`: wrappers around Sketchfab models in
  `assets/models/`, scaled to real size, facing +Z, base centre at the origin, big ones with a
  box collider on layer 1. Add one: `python3 tools/sketchfab.py search "victorian clock"`, then
  `get <uid> <folder>` (refuses anything but CC0 / CC-BY and adds the credit to CREDITS.md),
  `python3 tools/shrink_glb.py --max 1024 assets/models/<folder>/*.glb`, read its bounds with
  `godot --headless --path . --script tools/model_bounds.gd`, add a line to `DECOR` in
  `tools/gen_decor.py` and run it, then `python3 tools/fix_imports.py` so a fresh clone imports
  its textures in one pass (commit the .import files it updates). `tools/model_lineup.gd` renders all models side by side to
  check facing. `NO_SHADOW` there is for models that wrap a light (chandelier) or lie flat.
- **Prop kit:** `BevelBoxMesh` (scripts/art/) is a box with chamfered edges, usable anywhere a
  BoxMesh is (`tools/bevel_boxes.py scene.tscn` converts a scene's boxes). Generated textures
  (clock dial, aged paper) come from `tools/gen_textures.py`. Notes use the handwriting font
  (`assets/fonts/NothingYouCouldDo-Regular.ttf`), engraved signs LibreBaskerville. Each room has a
  ReflectionProbe (box projection, interior) so brass and glass reflect the room.
  `PanelFrame` (Node3D: size, width, depth, material) puts a bevelled moulding round any flat
  panel; `Rivets` (MultiMesh: size, spacing, radius) studs a rectangle's edge. Rule of thumb: no
  bare flat board or plain cylinder in view: give it a frame, rim, collar or plinth, and use
  brass / polished wood for anything the players handle.
- **Player bodies (the two thieves):** `scenes/player/thief_man.tscn` (P1, flat cap) and
  `thief_woman.tscn` (P2), both `PlayerAvatar`. Models are imported with Godot humanoid
  retargeting: each `.glb.import` points at a `bone_map.tres` next to the model and renames the
  skeleton `GeneralSkeleton`, so all thieves share bone names and animations. The woman borrows the
  man's idle / walk / run (`anim_source`). The avatar fits its "Model" child to `head_height` from
  the idle pose, picks idle / walk / run from ground speed and tilts the head with the player's
  pitch. Each body renders only on its player's layer (11/12), so you never see your own. To add
  a thief: import the rigged model, write a BoneMap (profile `SkeletonProfileHumanoid`) and set it
  in the import like the others. Capture scenarios: `crew`, `crew_walk`, `crew_look`.
  Retargeting uses `fix_silhouette` off: with it on, the woman stood on tiptoe with bent knees.
  Her T-pose rig holds borrowed A-pose animations with arms out, so she sets `arm_drop`.
  The man's red mohawk is flattened in the mesh (under the cap) and his hair and forearms
  repainted in `thief_man_0.jpg`; `tools/glb_replace_image.py` writes such a repainted texture
  back into the .glb so a fresh import keeps it.
- **FX:** `FlickerLight` (firelight / candles), `scenes/fx/dust.tscn` (motes in the air),
  `Glint` (added automatically to loot pickups), `Highlight` (rim glow in the player's colour on
  whatever they aim at, also in close-ups; automatic).
