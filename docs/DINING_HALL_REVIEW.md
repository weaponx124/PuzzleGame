# The Dining Hall: review list

The six top picks from `docs/PUZZLE_IDEAS.md`, built as a fifth area: the **Dining Hall** and the
**butler's pantry** beside it. You reach it from the courtyard: once R.'s card in the orchid
house is read, the new **garden door** in the courtyard's east wall leads in.

This page is for you to look through: what each puzzle is, its answer, how co-op and solo differ,
the knobs to turn if you want it easier, harder or different, and ideas I didn't build. Every
knob names the file and the setting. Most live in the room generator,
`tools/gen_dining_hall.py`; re-run it after a change:

```bash
python3 tools/gen_dining_hall.py scenes/levels/dining_hall.tscn
```

The generator checks its own answers: it refuses to write the room if the seating rules stop
having exactly one answer, or the gear train gets a second one.

## The web at a glance

Open from the start, so both players have work straight away: the photograph, the seating plan
(half its rules), the telegraph, the shadow sculpture and the gear train (one gear short).

```
photograph ──► sideboard drawer: LARGE GEAR ─┐
mantel: medium gear, pantry: small gear ─────┴─► gear train ──► dumbwaiter: butler's notes ─┐
mantel: her Ladyship's note ─────────────────────────────────────────────────────────────────┴─► seating ──► épergne: STARTING HANDLE ─┐
telegraph (pantry) + Morse chart + clerk's pad ──► bureau letter lock ──► R.'s letter: THE TUNE ───────────────────────────────────────┤
shadow sculpture (pantry) ──► wine cabinet keypad ──► MARBLES ─────────────────────────────────────────────────────────────────────────┴─► bell engine (finale)
```

Valuables: silver sugar tongs (sideboard drawer), jewelled napkin ring (dumbwaiter), gilt
corkscrew (wine cabinet).

---

## 1. "What's been moved?": the photograph

**Where:** an old sepia photograph hangs on the east wall by the pantry door, taken from about
where you stand. Four things have moved since: the **candlestick** (table → windowsill), a
**chair** turned to face the wall (north side, middle), the **mantel clock** (mantel → sideboard)
and the **vase** (sideboard → floor). Click each one and it glides home. Clicking something that
hasn't moved says "That looks just as it does in the photograph." Every object shows the same
prompt, so hovering gives nothing away.

**Reward:** the sideboard drawer slides open: the large gear and the sugar tongs.

**Co-op / solo:** the same. Co-op naturally splits: one at the photo calling out, one walking.

**Knobs:**
- Which things moved, and to where: `gen_dining_hall.py`, the `Moved` set. Each `MovedObject`
  has `moved = True` and a `home_position` / `home_rotation` (where the photo shows it).
  Decoys are the same script with `moved` left false (the other chairs, the twin candlestick,
  the teacup).
- The photograph itself is **rendered from the room**, so it always matches. After moving
  anything, re-shoot it:
  ```bash
  tools/capture.sh dining_photo
  ```
  ```bash
  python3 tools/gen_dining_textures.py --photo captures/dining_photo_raw.png
  ```
  The camera spot is in `tests/scenarios.gd` ("dining_photo").
- Harder: more decoys, subtler moves (a picture hung a little crooked, a book upside down). Easier:
  fewer things, or a count on the frame ("Hobbs counts four things out of place").

**Ideas:** count wrong clicks and have Hobbs' voice tut; a second photo of the pantry later.

## 2. The gear train (dumbwaiter)

**Where:** the pantry's north wall, over a counter. A board of five pegs: the first carries the
crank's medium gear, the last a small gear on the dumbwaiter's drive. The three between are bare.
Gears turn each other only when their teeth just meet: too big and they **jam** (a shudder and a
clunk), too small and the next one **spins free**. A brass plate: "Teeth must just meet."

**Answer:** large, small, medium (from the crank's end). Gears: small on the pantry counter,
medium on the dining room's mantel, large in the sideboard drawer (the photo's reward).

**Reward:** the dumbwaiter car rises out of its cupboard with the **butler's notes** (half the
seating rules) and the napkin ring.

**Co-op / solo:** the same. Trying gears is quick: click a peg holding a gear to swap it for
the one in your hand, or with empty hands to take it back.

**Knobs:**
- Gear sizes: `scripts/puzzles/gear_peg.gd`, `gear_radius()` (small 0.04, medium 0.06,
  large 0.08 m).
- The answer: `gen_dining_hall.py`, `ANSWER = ["L", "S", "M"]`. Peg spacing is worked out
  from it, and the generator checks no other order fits.
- How exact "just meet" is: `gear_board.gd`, `MESH_SLACK` (4 mm).
- Harder: a fourth bare peg, or a decoy gear size (e.g. an extra-large). Easier: number the
  pegs' spacing on the plate.

**Ideas:** gears with different tooth counts that must make the last gear turn a set number
of times (a ratio puzzle); a gear the players have to *build* from two halves.

## 3. The dinner-party seating plan

**Where:** eight place cards on the table, all in the wrong seats. Click a card to pick it up,
click another to swap them (or nudge to shift a card one seat round, on a controller). It
works while walking round the table.

**The rules are split over two notes:**
- **Her Ladyship's note** (on the mantel, from the start): his Lordship at the head nearest the
  fire, she at the foot facing him; Professor Hale beside his Lordship on the window side; the
  Vicar directly across from Miss Finch; Colonel Bly and the Countess never side by side.
- **The butler's notes** (come up in the dumbwaiter): Mr. Rook beside her Ladyship on the
  sideboard side; Miss Finch next to the Professor; the Colonel on the window side.

The room's geography does the rest: the fire is west, the windows south, the sideboard north.

**Answer:** head (fire end) Lord Whitlock; sideboard side from the fire: Countess Vane, the
Vicar, Mr. Rook; foot Lady Whitlock; window side from her Ladyship: Colonel Bly, Miss Finch,
Professor Hale.

**Reward:** the silver épergne's lid lifts: the **starting handle**.

**Story beat:** Mr. Rook is "R.". His letter in the bureau says he dined at Whitlock's table that night.

**Co-op / solo:** the same. Co-op: one reads, one moves cards.

**Knobs:**
- Guests, rules and the start order: `gen_dining_hall.py`, `GUESTS`, `rules_a`, `rules_b`,
  `START`. Change the notes' text to match (`SeatingLetter`, `ButlerNotes`). The generator
  refuses to write the room unless the two notes together give exactly one answer and neither
  alone does.
- Harder: ten guests, or rules about what guests wear (a colour on each card). Easier: print the
  compass points on the tablecloth.

**Ideas:** a third note hidden elsewhere that *overrides* one rule ("Hobbs, the Countess has
cried off: seat her niece instead"), the wine glasses chiming as each guest sits right.

## 4. The telegraph and the Morse chart

**Where:** the telegraph is on a desk in the pantry ("Wire from R."); the Morse chart hangs by
the fireplace in the dining room. Pull the lever and it taps a word twice: the sounder clicks
short and long, and a lamp flashes with each. The word goes into the **bureau's letter lock**
(four wheels, "The wired word").

**The twist:** R. never wires plain. The telegraph taps **FIPP**. The clerk's pad on the telegraph
desk says each letter "moves on down the alphabet, one place for each of Whitlock's rooms I have
already emptied": the Study, the Gadget Room, the Music Wing and the garden, so four places. Counting
the Dining Hall as well gives ADKK, and the wheels carry no K, so the trap corrects itself. FIPP is
also undiallable (no F or P), which tells players the raw wire isn't the word.

**Answer:** BELL. The wire is FIPP (· · − · / · · / · − − · / · − − ·).

**Reward:** the bureau's flap drops: **R.'s letter**, with the finale's tune ("Ring my bells in
the order I robbed you, and finish where we began").

**Co-op:** one watches the lamp and calls "long, short, short, short"; the other reads the chart.
The sound reaches both players, so a pair can also decode by ear.
**Solo:** the telegraph also prints a **ticker tape** you can carry to the chart (one at a time).

**Knobs:**
- The word: the `Telegraph` node's `message`, and `WORD` (plus the letters on the wheels,
  `LETTERS`) in `gen_dining_hall.py`.
- Speed: `telegraph.gd`, `dot` (0.28 s; a dash is three dots) and `repeats` (2).
- Print the tape in co-op too: the `Telegraph` node's `always_print`.

**Ideas:** a reply key, so players tap a word *back* (R. answers only the right one); a second,
longer wire later in the game.

## 5. Shadow play

**Where:** the pantry. A lamp on the west wall throws the shadow of a brass sculpture (a spray
of bars on a turntable) onto the bare east wall. Turned at random it's a jumble; at one angle
the bars line up into three digits. The wine cabinet's keypad says "Three figures. Ask the lamp."

**Answer:** 742. The turntable has 24 steps; the shadow comes right at step 9.

**Reward:** the **wine cabinet** opens: the **bag of marbles** and the gilt corkscrew.

**Co-op / solo:** the same. Co-op: one turns, the other stands back and reads.

**Knobs:**
- The digits: `SHADOW_CODE` in `gen_dining_hall.py` (any digits; the bars are built from a
  seven-segment font).
- Which angle: `SH_STEPS` and `SH_TARGET`.
- How jumbled it looks off-angle: the random depth spread, `random.uniform(-0.1, 0.1)` (bigger
  is more of a mess).
- Lamp brightness: the `Spot` light under `ShadowLamp` (`light_energy` 4.5).

**Ideas:** a second sculpture that casts a *picture* instead of digits (Whitlock's profile,
pointing at a portrait); making the lamp movable too, so two things must be right.

## 6. The bell engine (finale)

**Where:** the dining room's north wall. Whitlock's bell engine: a hopper at the top, three
flip gates (A at the top; B on the left, C on the right) and four bells, each with an enamel
plaque: **cog, orchid, owl, lyre** (left to right). Fit the **starting handle**, load the
**marbles**, crank it, and the marbles drop one by one. Each falls through gate A, then B or C,
and rings a bell. Flip the gates *between* marbles to steer each one.

**The tune:** R.'s letter: the order he robbed the house, then back to the start. The plaques
stand for the rooms: owl = the Study, cog = the Gadget Room, lyre = the Music Wing, orchid =
the Greenhouse. So: **owl, cog, lyre, orchid, owl.**

**Gates for each note:** owl = A right, C left; cog = A left, B left; lyre = A right, C right;
orchid = A left, B right.

A wrong bell clanks a buzzer and the run stops; lamps along the base show how far you got.
**Reward:** the prize door under the bells opens on R.'s calling card (the end of the current build).

**Co-op:** one at gate A, one minding B and C: marbles come every 2.6 s, so you have to call
the next note. **Solo:** marbles come every 4.2 s, enough for one person to flip both gates.

**Knobs:**
- Timing: the `BellEngine` node's `interval` (2.6 s co-op), `solo_interval` (4.2 s) and
  `fall_time` (1.5 s).
- The tune: `HEIST` in `gen_dining_hall.py`. The bell order (which plaque hangs where) is
  `BELLS`, which must match `BELL_SYMBOLS` in `tools/gen_dining_textures.py`.
- More notes = harder. You could also let a wrong bell only lose one note instead of the run.

**Ideas, and what's missing:** the "running case file" from the ideas list is only partly here.
The tune comes from the rooms you've played through, not from evidence collected room by room.
A fuller version: each earlier room leaves one torn page of R.'s ledger (with a symbol and a
time), and the engine's tune is the ledger's order. That would need a small item added to each
of the four earlier rooms.

---

## Things I'd look at first when you playtest

- **Readability of the place cards** from standing height (names are handwritten, ~3 cm tall).
- **The bell engine's pace** in co-op: 2.6 s between marbles may be too tight or too easy.
- **Shadow play:** whether it's obvious that the sculpture turns (it says "Turn the sculpture"
  on hover).
- **Art:** chairs, table, sideboard, bureau, wine cabinet and the engine are built from simple
  shapes. If you want them nicer, they're good candidates for downloaded models.

## Files

| What | Where |
|---|---|
| Room generator | `tools/gen_dining_hall.py` |
| Textures (Morse chart, bell plaques, photograph) | `tools/gen_dining_textures.py` |
| Items (gears, handle, marbles, tape, valuables) | `tools/gen_dining_items.py` |
| Greenhouse garden door (one-off) | `tools/convert_dining_exit.py` |
| New parts | `scripts/puzzles/` `gear_board`, `gear_peg`, `gear_crank`, `seating_plan`, `place_card`, `moved_set`, `moved_object`, `telegraph`, `bell_engine`, `bell_gate`, `engine_start`; `scripts/art/gear_visual.gd` |
| Tests | `tests/test_dining_hall.gd` |
| Screenshots | `tools/capture.sh dining`, `dining_east`, `dining_pantry`, `dining_shadow`, `dining_solved`, `closeups_dining` |
