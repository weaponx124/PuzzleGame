# Puzzle types: what we have, and what to add

A catalogue for planning the next rooms. Priorities, in order: **fun** (a little game you play,
not a lock you feed), **challenge** (there's something to work out), **thought-provoking** (an
"aha", not trial and error) and **satisfying to solve** (a visible, audible pay-off).

Inspiration: the Escape Academy walkthroughs (all 13 levels of the first game on gameranx.com,
and the full Escape Academy 2: Back 2 School walkthrough on gamespew.com), plus co-op design
notes from We Were Here and Keep Talking and Nobody Explodes. We take the *kind* of thinking a
puzzle asks for and build our own version in the Whitlock mansion, never a copy of their puzzle.

## Constraints every new puzzle meets

- **Rules, not map, change for solo.** The room is the same with one or two players; only how a
  puzzle behaves changes (latching levers, lit buttons, a printed tape instead of a partner's
  call). A barrier solo players just walk through is dead weight.
- **One shared speaker.** Split-screen players hear the same sound, so a clue only one player may
  know must be *visual* (what they see from where they stand). Sound can be a clue for both.
- **Controller first.** Every part works by drag and by `nudge()` steps.
- **Forgiving aim.** No pixel hunting; a slightly-off placement still counts.
- **No mechanic twice in an area**, and few "read a number, set the dials" locks.

---

## Part 1. What we have (24 types)

| Kind of thinking | Puzzle (part) | Where |
|---|---|---|
| **Trace / follow** | Patch cords tangled to numbered jacks | Study switchboard |
| **Spot / observe** | Spot the forger's four mistakes (`SpotDifference`) | Study |
| | Count curios round the room (red herrings now) | Study |
| **Route / program** | Set junction levers, wind the clockwork mouse (`MouseRun`) | Study |
| | Pipe tiles to route water (`PipeGrid`) | Greenhouse |
| | Hedge maze walked while a partner calls turns from the gazebo | Courtyard |
| | Marble maze, tilt the board (`TiltMaze`) | Greenhouse |
| | Three mirrors steer a light beam (`Mirror`, `LightEmitter`) | Gadget Room |
| **Word / letter** | Dial a name on the phone (letters under the numbers) | Study |
| | Torn note: pin the pieces, turn them upright (`NoteBoard`) | Study |
| **Geography / reference** | Count meridians east by the time difference, turn the globe there (`GlobeBox`) | Study |
| | Planet signs counted out as orbits → safe code (star chart) | Gadget Room |
| **Memory** | Signal lamp Simon-says, one watches and calls (`SequenceGame`) | Gadget Room |
| | Bird memory cards matched to a print (`PairsGame`) | Music Room |
| **Music / sound** | Tune the glasses to the organ (`TuneGlass`) | Parlour |
| | Read birds on wires as the harp's strings (`HarpStrings`) | Music Room |
| | Organ-and-piano duet (`Duet`) | Music Room |
| **Time / dials** | Whist deduction: whose card sets the clock (`ClockHands`) | Parlour, Study door |
| | Ring stack painted by a planting plan (`RingStack`) | Greenhouse |
| **Spatial / sliding** | Sliding tiles picture (`SlidingTiles`) | Gadget Room |
| | Turn the gnomes by a riddle: pond, own shadow, back to the cockerel (`Swivel`) | Courtyard |
| **Action** | Snip-the-creepers whack-a-mole (`WhackGame`) | Greenhouse |
| | Stand on two plates at once (`PressurePlate`) | Courtyard |
| **Assembly** | Combine items (tube + lens → spyglass), sockets, keys, hidden pickups | Everywhere |

**What's thin or missing**, compared with Escape Academy's spread:
- Pure **logic / deduction** (a grid of clues that narrows to one answer): we have none.
- **Reveal tools** (a lens, filter, light or heat that makes a blank thing readable): none.
- **Light and shadow as the puzzle itself**: only the beam.
- **Mechanical building** (gears, ramps, contraptions): an inventor's house with no gear-train
  puzzle!
- **Physical comedy and cause-and-effect** (fishing a key out, luring the cat): none.
- **Real asymmetric roles** (one has the manual, one has the machine): only light versions.
- **Meta-puzzle**: nothing ties the whole heist together at the end.

---

## Part 2. New puzzle types to add

Each one: how it plays, the aha, co-op, solo, and the effort (S, M, L), with ★ on my top picks.

### Light, shadow and perception

1. ★ **Shadow play** (M). A lamp on the floor and a turntable crowded with Whitlock's odd brass
   bits. Turn the turntable and slide the lamp until the jumble's shadow on the wall becomes a
   clear shape (a key, a bird, a number). *Aha:* the mess is a sculpture seen from the one right
   angle. *Co-op:* one turns, the other stands back and says "warmer". *Solo:* step back and look.
   Godot's real shadows do the work.
2. ★ **The anamorphic mural** (S-M). A smeared, stretched painting along a corridor reads
   properly only from one spot, or reflected in a polished brass cylinder set on a mark. *Aha:*
   "it's not damaged, I'm standing in the wrong place." Satisfying click when it snaps into a
   picture.
3. **Coloured glass decoder** (M). A letter overprinted in red and green scribble; looking at it
   through the ruby lens of a lantern hides the red and shows the hidden lines. A second lens
   (green) shows a different message. *Co-op:* the lens holder reads aloud. Toggles a shader
   uniform while the lens is held.
4. **Lemon-juice letter** (S). A blank sheet in a desk, and a candle. Hold it over the flame and
   brown writing appears. *Aha:* "why would anyone keep a blank page?" Item + socket + a
   texture reveal.
5. **Glass-plate negatives** (M). Two photographic plates, each half a picture. Slot them into a
   viewer together, flip and turn one until the halves line up into a hidden code.
   *Co-op:* the plates are found in different areas.

### Logic and deduction (our biggest gap)

6. ★ **The dinner-party seating plan** (M). Eight place cards and the dining table. Gossipy
   letters give the rules: "the Colonel won't sit beside anyone in green", "Lady W. faces the
   window". Place the cards so every rule holds and the wine glasses ring together (or the
   centrepiece opens). *Co-op:* the clues are split between two letters in two rooms, so you
   pool them. Classic logic grid, but you're laying a table, not filling a form.
7. ★ **Find the counterfeit sovereign** (M). Nine gold coins, one a fake and lighter, and a
   brass balance you may use only three times (a counter on it). *Aha:* weigh three against three.
   Pure thinking; a lovely "click" when the fake rocks the pan.
8. **Mate in one** (S-M). A chess game left mid-play in the library, with a note "white to move
   and win". Move the right piece and the board's square drops a key. Chess clue-free alternative:
   the knight's tour over a tiled floor.
9. **Whitlock's ledger** (M). An accounts book with one entry falsified; cross-check it against
   receipts, the cellar's wine count and the stables' feed bill to find which line lies.
   Deduction across the room.
10. **The family tree** (M). Portraits with names missing; a genealogy in the Bible gives
    birth years and "she had her mother's eyes" hints. Hang the right name plates.

### Mechanical building (the inventor's own thing)

11. ★ **Gear train** (M-L). A wall board of pegs, a crank on one side, a bell (or a door) on the
    other, and a box of gears of different sizes. Build a train that turns the output the right
    way at the right speed (a dial shows its turns). *Aha:* an odd number of gears flips the
    direction; big-to-small speeds up. Wonderful to watch run.
12. ★ **Marble contraption finale** (L). A Rube Goldberg cabinet: set ramps, flippers and a
    see-saw so one marble rings five bells in a tune, knocks the domino line and trips the vault.
    *Co-op:* each sets half of the board, then both watch it run. Built from Godot physics;
    great as a whole-heist finale.
13. **Punch-card automaton** (M). Whitlock's tin butler walks a chequered floor following a
    punched card (forward, left, right, lift). Punch the card so it fetches the decanter without
    falling down the stairs. Programming as play. Different from the mouse run (which sets
    junctions on a fixed track).
14. **Measure exactly** (S). The chemistry set needs exactly 4 measures, and you only have a
    3 jug and a 5 jug. Reuses `TuneGlass` pouring. Small but a proper "aha".

### Asymmetric roles and communication

15. ★ **The telegraph** (M). A Morse key in one room flashes a lamp in another; the Morse card is
    pinned by the lamp. One taps a word they found, the other decodes, or the reverse.
    *Solo:* the key also prints a ticker tape, so you carry the dots and dashes to the card.
16. **Whitlock's infernal music box** (L). Keep Talking-style: a contraption with four little
    modules (wires, dials, levers, a lid) and the inventor's manual in a book across the room.
    One reads, one does. Gentle timer in co-op, none solo.
17. **The dumbwaiter** (S-M). Two floors linked by a dumbwaiter shaft. Send items up and down by
    rope; ring the bell when it's loaded. A natural trade point between areas that doesn't wall
    anyone off (solo players take the stairs; the dumbwaiter is just quicker).
18. **Guide the blind safecracker** (M). One wears the stethoscope and sees a quivering needle
    only in their own close-up view; the other turns the dial on the far side of the safe and
    feels the "clicks" (controller rumble). Visual, not audio, because both share one speaker.

### Physical, cause-and-effect and comedy

19. ★ **Fish it out** (S). A key glinting in a grate or the well. Combine string + hook (or a
    magnet + string) into a fishing line, lower it, steer it with the stick. Silly and satisfying.
20. **Lure the cat** (S-M). Whitlock's cat sleeps on the key. Pour milk at the far side of the
    room (or wind the clockwork mouse past her) and she trots off. A living obstacle.
21. **Freeze and thaw** (M). A key frozen in the ice house block, or a seal of wax: carry the
    block to the stove, or a candle to the wax. State change carried across the map.
22. **Stack to reach** (M). Books or crates stacked into steps to reach a high shelf or the
    skylight. Needs carryable physics props; a good first use of them.

### Observation and memory

23. ★ **"What's been moved?"** (S-M). A photograph of the room taken last week. Walk the real
    room and find the four things that have moved since. Spot-the-difference, but the room itself
    is the second picture. *Co-op:* split the room.
24. **The bell board** (S). The servants' bell board in the kitchen jangles when a room's
    rope is pulled. Pull ropes around the house in the order a note gives, and the board's
    flags spell a word. Cross-house walking, a shared sound clue for both players.
25. **The cipher wheel** (S-M). Two brass rings of letters; set the key letter and read the
    message off the wheel. A tactile Caesar cipher (Escape Academy 2 opens with a B-to-A shift).

### Structure ideas (not puzzles but shapes)

- ★ **A running case file.** Each room yields one symbol or letter for the vault in the final
  room, so the last puzzle needs the whole heist. (Both games end rooms on a recap like this.)
- **A puzzle box room.** One big object with puzzles on every face, each opening the next
  (Escape Academy 2's golden chest). A good huddle room for two.
- **One timed finale per act**, used rarely: a flooding cellar that buys time per lever pulled.

---

## Suggested first picks

Built (December 2026) in the Dining Hall: see `docs/DINING_HALL_REVIEW.md` for how each turned out
and what to tweak. The running case file is only partly there: the finale's tune comes from the
rooms you played through, not from evidence collected in each.

For the next room (or to refresh weaker puzzles in existing ones):
1. **Gear train** (inventor's workshop: it fits the Gadget Room or a new cellar workshop).
2. **Dinner-party seating plan** (a dining room: our first real logic puzzle).
3. **Shadow play** (any room with a lamp; spectacular for little cost).
4. **Telegraph with ticker tape** (two rooms that are far apart; solo-friendly by design).
5. **"What's been moved?" photograph** (any finished room; cheap and charming).
6. **Marble contraption** as the whole heist's finale, fed by the **running case file**.

## Sources

- Escape Academy walkthroughs, parts 1-13, gameranx.com (e.g.
  https://gameranx.com/features/id/330416/article/escape-academy-how-to-complete-entrance-exam-walkthrough-pt-2/)
- Escape Academy 2: Back 2 School walkthrough, gamespew.com:
  https://www.gamespew.com/2026/11/escape-academy-2-back-2-school-walkthrough/
- We Were Here Too review, PC Gamer: https://www.pcgamer.com/au/two-players-co-operate-to-solve-linked-escape-rooms-in-we-were-here-too
- Co-op puzzle design for We Were Here Forever, Xbox Wire: https://news.xbox.com/en-us/?p=190237
- Design of co-op games: https://oldmario.itch.io/game-design-coop
- Asymmetry of information in co-op games, Reis et al.: https://techandpeople.github.io/downloads/AsymmetryOfInformation_Reis_et_al.pdf
- The most common escape room puzzle ideas: https://basementescaperoom.com/blog/the-most-common-escape-room-puzzle-ideas/
