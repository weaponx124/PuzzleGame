# Room redesign: the puzzle web

Status: **being built, room by room.** The Study is rebuilt (the projector reads a clock face; the
portrait swings on a hinge; the snuffbox stays on the side table instead of under the desk).
The Gadget Room is rebuilt too, with three changes from the plan below: the keypad keeps its
digits and the plaque's planet signs are translated by a star chart on the east wall (count the
orbits out from the Sun) instead of a cipher on the telescope collar; the mirror relay keeps its
three mirrors; the sliding tiles keep their numbers.
The Music Room is rebuilt: the huddle moved from the portrait to a bird print (the bench shows
only silhouettes), the harp gives the piano's fallboard key rather than opening the organ drawer,
and the duet keeps both players at their instruments with a time limit between notes instead of a
player roll (solo: no limit). The bellows lever is gone.
The Greenhouse is rebuilt, simpler than the plan: the pipework has two outlets, stamped I and II
(the marigold bed's sprinkler and the fountain), not four; the maze's drawer gives the sprinkler
rose rather than a seed packet; the briars cover the morning glory's label on the trellis instead
of a mister vent; the huddle is the flower clock (its rings lost their paint, and the planting plan
over the potting bench shows which flower is which ring). The marble moves cell by cell rather than
with physics. All four rooms are now puzzle webs.
After the playtest ("make the puzzles feel like little games"), each room's driest lock became a
mini-game: the Study got a telephone, screws, spot-the-difference and a torn note; the Gadget
Room's ring lock is now a signal lamp (Simon says, one watches and one presses); the Music Room's
bench dials are a memory-card game; the Greenhouse's briars thrash and both players swat shoots.
The tables below are the earlier plan.

The four rooms so far are mostly single chains with one "hold this while I press that" moment.
This plan rebuilds them around how a pair actually plays an escape room together.

## The feel we're after

You walk in and both start searching. One of you finds a puzzle; the other finds an object and
goes looking for where it belongs. You don't enjoy that kind of puzzle, so you swap: she hands
you the object and takes the puzzle. The object opens something new for you. A box you open holds
the very item she needs next. She's stuck, so you walk over and the two of you puzzle it out,
re-search the room, and one of you spots that the painting held the pattern. Together you crack it,
the door opens, and the room ends on a satisfying beat before the next one.

Not a formula: a feeling. Every room should produce moments like those.

## Rules every room must pass

1. **An open web, not two tracks.** From the start, two or three things can be found and worked on.
   At every stage after that, at least two puzzles are workable, so nobody waits, and either player
   can take any puzzle.
2. **Things travel.** Found objects must be matched to where they belong ("what does this go to?").
   Rewards from one puzzle feed a different puzzle, often one the other player is working on.
   Handing items over (look at your partner, interact) is already in the game.
3. **One huddle per room.** A harder puzzle built to be talked over: a pattern, a bit of logic or
   arithmetic, a riddle. Its hint is hidden somewhere else in the room (a painting, a book, an
   engraving), so being stuck sends both of you back to re-search with fresh eyes.
4. **Sometimes you need each other.** At most one forced "together" moment per room, and in it
   both people actually play: one reads and the other acts, both steer at once, or one hears and
   the other plays. Never just holding a lever.
5. **Variety.** No mechanic type twice in one room, and at most one "find a number, set the dials"
   lock per room. Draw from: riddles, puzzle boxes, mazes, spatial (pipes, tiles, mirrors), sound and
   music, observation (hidden things, spot the difference), logic and weights, item hunts and
   combining, light timing, and talking puzzles (one sees, one does).
6. **Fun first.** Tactile toys, a visible and audible payoff on every solve, humour from the
   inventor's recorded warnings and the rival's cards. Fair and physical: every answer is in the room.
7. **A real finale.** Each room ends on a set piece that uses results from across the room, then a
   "job done" beat (stamp, loot tally, a card) before moving on.
8. **Solo still works.** One player can do everything; together moments keep a solo variant.

Legend below: **[keep]** existing puzzle kept, **[rework]** existing puzzle changed, **[new]** new.
"Open" counts how many puzzles are workable at that stage.

---

## 1. The Study (teaches the game)

**Rebuilt again after playtesting (mini-games):** the puzzles felt like dry locks, so the Study is
now a set of little games in the Escape Academy spirit: a telephone that rings with the rival on
the line, a room-wide hunt to count owls, hourglasses and teacups for the lockbox, unscrewing a
vent, spot the difference between a painting and its forgery (one player calls out the original
while the other circles), the globe, piecing a torn note together on a pinboard, ringing the
number on it and counting the cuckoo, and setting the door clock to that hour. Brighter light,
ink outlines and a cheer when anything is solved. See docs/TOOLKIT.md "Example chain (the Study)".
The plan below is the previous version (still in `test_room.tscn`, now the toolkit sandbox).

Gentle, three short branches that braid together, so new players learn searching, items, trading
and a huddle.

| Stage | Open | Puzzles |
|---|---|---|
| Start | 3 | **Lockbox** [keep] (3 dials; the code is hidden in the room). **Wall clock** [rework], stopped, a gear missing. **Globe** [new puzzle box]: turn it to the city named in the inventor's letter on the desk, and its hemisphere lifts. |
| Middle | 3 | Lockbox gives the **brass gear** → whoever finds the clock fits it; the clock strikes and a panel opens: a **lantern slide**. The globe gives a **riddle card** for the bookshelf. **Bookshelf** [new, the huddle]: pull four books in an order the riddle describes by colour and symbol. The order makes sense only after spotting the matching motif in the **portrait** above the fireplace. |
| Finale | 2 | Bookshelf opens a cabinet: the **lantern**. Lantern + slide → **projector** [new]: one aims and focuses it while the other reads the projected clock face on the far wall. The **exit door**: set the door's clock hands to the projected time. |

Trades and dependencies: the gear and the slide come from different branches; the riddle needs the
portrait. Loot: inside the globe, behind the portrait, taped under the desk.

## 2. The Gadget Room (optics)

| Stage | Open | Puzzles |
|---|---|---|
| Start | 3 | **Ring lock** [keep] (O-W-L from the crest and the calling card). **Sliding tiles** [rework]: no longer optional; the finished picture shows a lens drawer. **Workbench** [new, observation]: a cluttered bench where three loose parts hide in plain sight. |
| Middle | 3 | Rings give the **brass tube**, tiles give the **lens**: whoever holds one needs the other's (a trade). **Combine** → spyglass. Bench parts build a **lamp** [new item combine]. **Telescope** [rework, talking]: one looks through it at the courtyard plaque, which shows symbols, not numbers, and calls them out; the other enters them on the **safe keypad** across the room, which only has symbols. Solo: walk between. |
| Finale | 2 | The safe gives the **signet ring**. Lamp on → **mirror relay** [rework, both steer]: four mirrors in two halves of the room. Each of you turns your own pair and says where the beam lands; it's blocked by bodies, so you have to keep out of each other's way. Beam on the vault's eye + signet in the seal → vault opens. |

Huddle: the plaque's symbols map to keypad symbols through a cipher engraved on the telescope's
brass collar, hard to see until someone thinks to inspect the telescope itself.

## 3. The Music Room

| Stage | Open | Puzzles |
|---|---|---|
| Start | 3 | **Concert programme + piano bench** [keep] (bird dials). **Portrait** [keep] slides aside. **Gramophone** [new]: a record with no needle; the needle is in the music stand's drawer. |
| Middle | 3 | Portrait gives the **cabinet key** → cabinet → **winding key**. Bench gives the **music cylinder**. Gramophone plays a scratchy recording of the inventor: a warning, and a clue that the bench's bird order is "the order they roost in my portrait" (the huddle: the birds are painted in the portrait's background). **Harp** [new, sound]: pluck strings to match a phrase the gramophone hums; it opens the organ drawer. |
| Finale | 2 | **Music box** [keep] plays the jewel tune. **Duet** [rework, both play]: the tune alternates between the organ and the piano across the room, so you take turns note by note, calling "you" and "me". Solo: the piano has a player roll you set once, then it plays its half. |

## 4. The Greenhouse

The plumber and the gardener, but anyone can be either, and they swap.

| Stage | Open | Puzzles |
|---|---|---|
| Start | 3 | **Stepping stones** [keep, together]: stand on both at once to drain the pond (shears and a jade frog on its bed). **Pump house pipe panel** [rework]: now open from the start, with more outlets: pond sluice, fountain, flower-bed sprinklers, orchid misters. The panel can't see where water comes out. **Tilt maze** [new, maze]: a topiary planter with a marble maze in its lid; roll the marble out to free a seed packet. |
| Middle | 3 | **Talking puzzle**: the person at the panel routes water; the person in the glasshouse sees which outlet sprays and calls it out. Watering a flower bed makes its flowers open, revealing the hours. **Flower clock** [keep] uses those hours; the almanac says which ring is which. Shears cut the **briars** [keep] on the orchid house vent, which the misters need. |
| Finale | 2 | The flower clock gives the **valve wheel**, which turns the panel from trickle to full pressure. Route full pressure to the fountain → the **iron flower** [keep] opens on the orchid key, while the other person closes the sprinklers in the beds so the pressure holds. Orchid house: last loot and the card. |

Huddle: the seed packet from the maze lists which beds hold which flowers; which outlet waters
which bed is only clear from the planting plan painted on the potting bench's back board.

---

## New parts this needs

- **Puzzle box**: a nested box whose layers open by different moves (globe, harp drawer).
- **Tilt maze**: tilt with the stick or by dragging; the marble rolls with physics.
- **Projector**: aim and focus a beam onto a wall (reuses the light beam).
- **Outlets for the pipe grid**: several sinks, each setting its own flag.
- **Duet keys**: two instruments sharing one tune, taking turns.
- **Workbench clutter**: hidden-object finds.

## Order of work (proposed)

1. The Greenhouse, since it's freshest and shows the model best.
2. The Study, the first room every player sees.
3. The Music Room, then the Gadget Room.

Each rebuilt room keeps its current node names where puzzles survive (saves key on them), keeps
three valuables and a tiered hint per puzzle, and gets tests in both two-player and solo modes.
