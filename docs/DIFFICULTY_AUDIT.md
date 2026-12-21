# Difficulty audit

Playtest note: "the puzzles are a bit too obvious ... the K for hour and J for minute required literally
no solving at all." Every puzzle in the heist, rated by how much thinking its clue asks for:

- **Given away**: the clue states the answer; you only carry it over.
- **One step**: one small inference or lookup.
- **Real solve**: deduction, cross-referencing, a skill game, or an "aha".

All three "given away" puzzles and three of the four "one step" ones are now fixed (✔).

## The difficulty curve

Playtest note: easy is fine for the first room, but the heist must get harder room by room or it
gets boring. Every room has a `tier` on its Level node, and new rooms are planned against it:

| Tier | Room | What its puzzles ask | Free wrong tries before a jam |
|---|---|---|---|
| 1 | Study | One inference each, clues close to their lock, lots of feedback. Teaches the verbs: trace, compare, dial, turn. | 3 |
| 2 | Gadget Room | Two-step chains (find parts → assemble → use), light co-op calling (Simon, the beam). | 3 |
| 3 | Music Wing | Deduction (whist), "something's wrong" noticing (gramophone speed), ear skill, clues in the other room. | 2 |
| 4 | Courtyard & Greenhouse | Riddles with traps (gnomes, pond stones), cross-references three deep (flower clock), clues spread over a big outdoor map, partner-only views (maze, pipes). | 2 |
| 5 | Dining Hall | Logic grid (seating), decoding (Morse), spatial (shadow, gears), a meta-puzzle drawing on the whole heist (the bells). | 2 |

Rules for climbing the curve:
- **More steps between clue and lock** in later rooms: a clue that needs another clue to read it.
- **Clues further away**: same object (tier 1), same room (2), the other half of the area (3-4),
  earlier rooms or the whole heist (5).
- **Traps**: from tier 3 on, a riddle should have a tempting wrong answer (the heron, New York).
- **Less hand-holding text**: early notes say what to do; later ones only hint.
- The Gadget Room was the room nearest the floor of its tier, so it was tightened: the telescope
  shows the plaque upside down (read naively the signs give 7 6 8 1, not 1867), and the sliding
  tiles carry letters with no picture to match. The tag above them says "PROPERTY OF ________",
  so players must work out that the eight letters spell WHITLOCK.
- The Music Wing was tightened next: the music box used to play the duet exactly as it had to be
  played. Now it has a "patent retrograde movement" (engraved in its lid, crank turning the wrong
  way) and plays the tune last note first. Copied as heard, the duet fails on its first note.
- Courtyard & Greenhouse: the gnomes and pond stones were already riddles with traps. The flower
  clock's labels used to print each hour; now they time each flower against another, and the
  anchor (the gazebo cockerel crows at five) is only in the almanac: plan → labels → almanac.
- Dining Hall: the telegraph tapped the bureau's word in plain Morse. Now R. shifts every letter one
  place per room he had already robbed (the clerk's pad gives the rule, not the count): the wire is
  FIPP, and four rooms back it's BELL. Two layers of decoding, and the key is the whole heist.

## Guessing and spamming

Playtest note: "several puzzles can be solved by guessing": try every city on the globe, or click
all over the forgery until the differences select. Finishing the last few options by elimination is
fine; trying everything is not. The fix is `GuessGuard` (scripts/core/guess_guard.gd):

- A part takes an **attempt** only on a deliberate commit (press the globe's pole, the clock's
  crown, wind the mouse, step on a stone, click the canvas). Clocks no longer open by themselves
  when the hands pass the right time: you press the crown to set it.
- A few wrong attempts in a row are free (3 in tiers 1-2, then 2). The next one **jams** the
  mechanism for 10 s, then 20, 40, 60. A right answer gives one free try back.
- Guarded now: the globe, both clocks (door, mantel), the forgery's canvas, the mouse's runs, the
  dining-room photograph's objects, the pond's wrong stones (the sluice jams), the duet (a wrong note
  mid-tune counts).
- Not guarded, because the answer space is too big to brute-force (or the trying is the game):
  number and letter locks (1000+ combinations), the seating plan, the gnomes (512, no per-gnome
  feedback), pairs and Simon (memory games), the pipes, mirrors, tiles and gears (live feedback is
  the puzzle), the harp (a 5-note window over 5 strings, 3125 songs).
- **New puzzles**: if the answer has fewer than about a hundred options, or wrong clicks are free,
  give it a commit step and a GuessGuard.

## Fixed

| Room | Puzzle | Before | Now |
|---|---|---|---|
| Parlour | Mantel clock | "The King keeps the hours; the Jack minds the minutes": read two cards. | ✔ **Whist deduction.** Four plain cards (7♥, Q♠, 3♦, 10♣), each with a pencilled hand. Lady W.'s note: My Lord's card gives the hours, Hobbs's the minutes; Hobbs and she held one colour, hers higher; Mrs. Pell held the highest card. So Pell has Q♠, the reds are Lady W.'s 7♥ and Hobbs's 3♦, and My Lord has the 10♣ → 4:45. Unique; the script brute-forces it (`tools/convert_whist_clock.py`). |
| Study | Globe | "The city of canals" = Venice. | ✔ **Time zones.** Whitlock's watch, still on London time, read 7 a.m. while the city's bells struck noon, and "each line from pole to pole is one hour of the sun's road". The city is 5 h ahead → 5 meridians **east** of London → Bombay. Counting west lands on New York, the trap (`tools/convert_globe_hours.py`). |
| Courtyard | Gnomes | The rhyme named each target. | ✔ **Riddles.** The Fisher's heart is in his pond (the easy one). The Reader mustn't have the sun in his eyes: he faces the way his own shadow falls (the sun now shines due west). Sleepy can't abide the cockerel: he turns his back on the new weathervane on the gazebo roof (`tools/convert_gnome_riddles.py`). |

### Second pass: the "one step" puzzles

| Room | Puzzle | Before | Now |
|---|---|---|---|
| Study | Door clock | The cuckoo called five: set 5:00. | ✔ **The cuckoo is an hour fast.** It calls six, and Mrs. Pell mentions it has run an hour fast ever since Whitlock took it apart. Door still 5:00. |
| Music | Harp from the record | Hum four notes, pluck them by ear. | ✔ **Wrong speed.** A speed knob on the gramophone (33 / 45 / 78) starts at 45, so Whitlock drawls like a foghorn and the notes sag below the harp's range. The record's label says 78; only at 78 does the tune match and `record_heard` set (`GramophoneSpeed`, `tools/convert_gramophone_speed.py`). |
| Music | Harp (third pass) | Match a hummed tune by ear. | ✔ **Birds on the wires.** The record now only talks: the song settled outside the window and Whitlock painted it. Three things to link: painting = harp on its side, birds = notes, crows don't count (`tools/convert_harp_song.py`). |
| Courtyard | Stepping stones | Both stand on the two stones. | ✔ **A riddle.** Four stones are carved with a frog, a dragonfly, a heron and a fish. The pond drains for "the frog, and the one he'd sooner have for supper": frog and dragonfly. The heron (which would eat the frog) and the fish are traps. Anyone on a wrong stone holds the sluice shut (`FlagGate.forbid`); solo, a wrong stone lets the latched ones spring up (`PressurePlate.resets`, `tools/convert_pond_stones.py`). |
| Study | Switchboard cords | Kept | Tracing six identical tangled cords is already a small game, not a clue that names the answer. |

## Ratings for the rest

| Room | Puzzle | Rating | Notes / possible tightening |
|---|---|---|---|
| Study | Switchboard cords → lockbox | One step | Tracing is a small game. Could add a cord that crosses behind the board. |
| Study | Mouse levers | Real solve | Maze-tracing on the blueprint, with a reader and a puller. |
| Study | Spot the forgery | Real solve | |
| Study | Torn note → dial P-E-L-L | Real solve | The letters under the dial are a nice aha. |
| Study | Door clock (cuckoo) | Real solve | ✔ Second pass. |
| Gadget | Signal lamp (Simon) | Real solve | Skill and memory. |
| Gadget | Sliding tiles | Real solve | Letters, no target shown: the tag implies WHITLOCK. |
| Gadget | Planet signs → orbit numbers → safe | Real solve | The eyepiece inverts the plaque: the naive read is 7681. |
| Gadget | Arc lamp + mirrors | Real solve | |
| Music | Bird memory cards | Real solve | |
| Music | Glasses by ear | Real solve | The card says which pipe goes with which glass; the work is matching pitch. |
| Music | Harp from the painting | Real solve | ✔ Third pass. Playtest: "hard to make out the tone and it doesn't feel like solving anything". No longer by ear: birds on five wires (longest at the bottom) are the notes, and the record says to ignore the crows. |
| Music | Organ/piano duet | Real solve | The box plays it backwards (retrograde): reverse, then split organ/piano. Guarded. |
| Courtyard | Stepping stones | Real solve | ✔ Second pass. |
| Courtyard | Hedge maze with a caller | Real solve | |
| Greenhouse | Marble maze | Real solve | |
| Greenhouse | Briars (whack game) | Action | |
| Greenhouse | Pipes I / II | Real solve | |
| Greenhouse | Flower clock (plan → labels → almanac → rings) | Real solve | Labels give relative hours (cock-crow, +4 h, −2 h); the almanac anchors cock-crow at five. |
| Dining | Photograph (moved things) | Real solve | |
| Dining | Gear train | Real solve | |
| Dining | Seating plan | Real solve | Logic grid. |
| Dining | Telegraph Morse → shift by rooms robbed → bureau | Real solve | FIPP → BELL; counting five rooms gives a K the wheels lack. |
| Dining | Shadow sculpture | Real solve | |
| Dining | Bell engine tune | Real solve | Order of the rooms robbed. |

Hints: the first tier of each fixed puzzle points at the clue, not the answer, and the last tier gives
the answer, as before.
