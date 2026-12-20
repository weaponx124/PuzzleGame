# Difficulty audit

Playtest note: "the puzzles are a bit too obvious ... the K for hour and J for minute required literally
no solving at all." Every puzzle in the heist, rated by how much thinking its clue asks for:

- **Given away**: the clue states the answer; you only carry it over.
- **One step**: one small inference or lookup.
- **Real solve**: deduction, cross-referencing, a skill game, or an "aha".

The three "given away" puzzles are fixed (✔). The "one step" ones are candidates for later.

## Fixed

| Room | Puzzle | Before | Now |
|---|---|---|---|
| Parlour | Mantel clock | "The King keeps the hours; the Jack minds the minutes": read two cards. | ✔ **Whist deduction.** Four plain cards (7♥, Q♠, 3♦, 10♣), each with a pencilled hand. Lady W.'s note: My Lord's card gives the hours, Hobbs's the minutes; Hobbs and she held one colour, hers higher; Mrs. Pell held the highest card. So Pell has Q♠, the reds are Lady W.'s 7♥ and Hobbs's 3♦, and My Lord has the 10♣ → 4:45. Unique; the script brute-forces it (`tools/convert_whist_clock.py`). |
| Study | Globe | "The city of canals" = Venice. | ✔ **Time zones.** Whitlock's watch, still on London time, read 7 a.m. while the city's bells struck noon, and "each line from pole to pole is one hour of the sun's road". The city is 5 h ahead → 5 meridians **east** of London → Bombay. Counting west lands on New York, the trap (`tools/convert_globe_hours.py`). |
| Courtyard | Gnomes | The rhyme named each target. | ✔ **Riddles.** The Fisher's heart is in his pond (the easy one). The Reader mustn't have the sun in his eyes: he faces the way his own shadow falls (the sun now shines due west). Sleepy can't abide the cockerel: he turns his back on the new weathervane on the gazebo roof (`tools/convert_gnome_riddles.py`). |

## Ratings for the rest

| Room | Puzzle | Rating | Notes / possible tightening |
|---|---|---|---|
| Study | Switchboard cords → lockbox | One step | Tracing is a small game. Could add a cord that crosses behind the board. |
| Study | Mouse levers | Real solve | Maze-tracing on the blueprint, with a reader and a puller. |
| Study | Spot the forgery | Real solve | |
| Study | Torn note → dial P-E-L-L | Real solve | The letters under the dial are a nice aha. |
| Study | Door clock (cuckoo calls five) | One step | It's the payoff of the phone call; fine as a finale beat. |
| Gadget | Signal lamp (Simon) | Real solve | Skill and memory. |
| Gadget | Sliding tiles | Real solve | |
| Gadget | Planet signs → orbit numbers → safe | Real solve | |
| Gadget | Arc lamp + mirrors | Real solve | |
| Music | Bird memory cards | Real solve | |
| Music | Glasses by ear | Real solve | The card says which pipe goes with which glass; the work is matching pitch. |
| Music | Harp from the record | One step | Pitch-matching by ear. Could make the record hum in a different octave. |
| Music | Organ/piano duet | Real solve | |
| Courtyard | Stepping stones | One step | A co-op beat, not a puzzle. |
| Courtyard | Hedge maze with a caller | Real solve | |
| Greenhouse | Marble maze | Real solve | |
| Greenhouse | Briars (whack game) | Action | |
| Greenhouse | Pipes I / II | Real solve | |
| Greenhouse | Flower clock (plan → labels → rings) | Real solve | Three-way cross-reference. |
| Dining | Photograph (moved things) | Real solve | |
| Dining | Gear train | Real solve | |
| Dining | Seating plan | Real solve | Logic grid. |
| Dining | Telegraph Morse → bureau | Real solve | |
| Dining | Shadow sculpture | Real solve | |
| Dining | Bell engine tune | Real solve | Order of the rooms robbed. |

Hints: the first tier of each fixed puzzle points at the clue, not the answer, and the last tier gives
the answer, as before.
