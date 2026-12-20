# Room sizes and layouts

Playtest note (2026-12-20): every room so far is one box of 7 to 9 m with about eight puzzles, so
the heist feels like room after room of the same scope. Each area should have its own shape and
size: a small single room, a cramped split room, an open floor plan with several connected areas,
an outdoor courtyard. Each space gets enough puzzles to feel full for its size, and the bigger
ones make you cross from one area to another.

| # | Area | Shape | Size | Puzzles | Feel |
|---|---|---|---|---|---|
| 1 | The Study | One cozy room | 7 × 6 m | 8 | The opener: learn the controls, everything within a few steps |
| 2 | The Gadget Room | Small, split by a glass partition with a pass-through hatch | 6.4 × 6 m | 6, dense | Cramped and busy; split up for the first half, talking through the glass |
| 3 | The Music Wing | Open floor plan: music room + parlour through a wide archway, vestibule beyond | 8.4 × 8.8 m + 5 × 7 m | 10 | Roaming: clues and objects in one room solve things in the other |
| 4 | The Courtyard | Outdoors: a walled garden around the glasshouse | 22 × 17 m garden + glasshouse | 13 | Big and airy, open sky, long walks, calling across the garden |

The rules in docs/ROOM_REDESIGN.md still hold: an open web, both players busy, trades, a huddle
puzzle with its hint elsewhere, a finale, no mechanic twice in an area, solo completable, three
valuables, a tiered hint per puzzle, props never block a route. Node names of surviving puzzles
stay the same (saves key on them); they move to their new places.

---

## 1. The Study: keep as is

Already the right size for an opener. No change.

## 2. The Gadget Room: smaller, and split in two (built)

As built: 6.4 × 6 m (the side walls came in a little; after a playtest felt claustrophobic, the
glass was made clearer and the partition stops at 2.3 m, open above; the vault wall stayed put so the vault and its
ladder didn't move), split at z = -0.3. The telescope stays on the workshop side, so the spyglass
is put together there: the tube comes through the hatch from the observatory.

The room shrinks from 7.4 × 7.4 m to 5.6 × 5 m, and a glass partition with a brass frame runs
across it east to west. The players climb in from the Study on the south (workshop) side, and the
north (observatory) side is reached through a door in the partition that stays shut until the
middle of the room. Each player spawns on one side. Solo (one body): the partition door starts
open, so you walk round, and the signal buttons flash along with the lamp as they do now.

| Side | Puzzles |
|---|---|
| Workshop (south) | Signal panel buttons, sliding tiles, workbench clutter, wall-safe keypad |
| Observatory (north) | Signal lamp, telescope at the window, star chart, vault door |

- **Start, split:** the signal lamp flashes on the observatory side; its buttons are on the
  workshop side, so one calls through the glass while the other presses (`rings_open`). The tube
  it gives and the lens from the tiles drawer meet through the **pass-through hatch** (a small
  sliding window in the glass: drop an item in, the other side takes it).
- **Middle:** the spyglass goes to the observatory player, who reads the courtyard plaque and the
  star chart, and calls the code; the workshop player types it on the safe (`keypad_open`). The
  safe opens the **partition door**: the room is one again.
- **Finale:** the arc lamp from the workbench parts; its beam crosses the glass, bouncing off three
  mirrors into the vault's eye, with the signet ring in the seal.

New: `PassHatch` (two sockets, one each side, that hand an item across), the partition and its
door (`FlagMover`).

## 3. The Music Wing: open floor plan (built)

The music room keeps its size; a wide archway in its west wall opens onto a new **parlour**
(5 × 7 m) with a fireplace, a card table, a drinks cabinet and the bird print. The vestibule to
the courtyard stays north-east. Puzzles move between the two rooms so you keep crossing the arch.

| Area | Puzzles |
|---|---|
| Music room | Organ (duet finale), piano + fallboard, harp, music box, gramophone, piano bench cards |
| Parlour | Portrait (moves here), card table + mantel clock [new], musical glasses [new], bird print (moves here), needle tin |

- **Musical glasses [new]:** six crystal glasses on the drinks cabinet. Drag (or step) to pour
  water in and out; the more water, the lower the note when you tap it. Three are marked with
  ribbons (ruby, emerald, sapphire); tune each to the organ pipe of its colour, by ear, across the
  arch (as built: the organ rather than the music box, so the glasses are open from the start). Tuned: the cabinet's
  lower door swings open on the gramophone needle tin. Solo and co-op the same.
- **Card table + mantel clock [new]:** four playing cards are dealt face up, each with a pencilled
  arrow; the hands of the parlour clock are set by the cards (the king is the hour hand, the jack
  the minute hand: "my wife sets the clock by the deal", says a note). Set the clock → it chimes
  and its pendulum door opens on the cabinet key (was behind the portrait).
- **Portrait** moves to the parlour; behind it now hangs the **bird print**, so the bench memory
  game in the music room needs someone looking at the parlour wall: a cross-room call-out.
- The rest of the chain is unchanged (gramophone → harp → fallboard → piano; music box tune →
  duet → conservatory doors).

New: `TuneGlass` + `GlassSet` (pour by drag or steps, pitch from level), a parlour `ClockHands`
(already a part), cards as readables.

## 4. The Courtyard: outdoors (built)

The greenhouse becomes the **glasshouse** at the north end of a walled garden. You come in through
the iron gate in the south wall. Open sky, sun, gravel paths and lawn.

| Area | Where | Puzzles |
|---|---|---|
| South lawn | By the gate | Arrival; garden gnomes [new]; the potting shed [new building] |
| West lawn | | The pond and its stepping stones (moved outdoors) |
| Centre | | The fountain and the iron flower (moved outdoors): the finale |
| East | | The hedge maze [new] with a cherub at its heart |
| South-east | | The gazebo on a mound [new]: you see over the hedges from it |
| Glasshouse (north) | | Pump house + pipe panel, flower clock, briars, orchid house, marigold bed, marble maze |

- **Garden gnomes [new, spatial]:** three gnomes on swivel plinths round the lawn. A rhyme on the
  shed door: the fisherman watches his pond, the reader his book in the gazebo, the sleepy one the
  sundial-shadowed shed... Turn each to face the right place (click or step). All three right →
  the potting shed unlocks. Inside: the potting bench and the **planting plan** (the huddle hint
  for the flower clock, now outside the glasshouse) and the shed's valuable.
- **The hedge maze [new, walk + guide]:** a real maze of 2 m hedges to walk. From the gazebo on
  its mound you can see over the hedges, so one player guides ("left, now right") while the other
  walks. At the heart the cherub holds the **pump house key**. Solo: look from the gazebo first
  (a painted plan of the maze sits there too), then walk it.
- **Pump house** (in the glasshouse) is now locked by that key, so the pipework starts in the
  middle of the room, not at the start.
- **The call-out across the garden:** the pipe panel's outlets are stamped only I and II. Pipe I
  dribbles at the marigold bed's standpipe inside the glasshouse; pipe II feeds the fountain
  outside, out in the middle of the garden.
- **Unchanged:** stepping stones drain the pond (shears, lily label); the shears start the briars
  game (morning glory label); the marble maze gives the sprinkler rose; labels + planting plan →
  flower clock → valve wheel → full pressure → fountain → iron flower → orchid key → orchid house.

Start: stepping stones, gnomes, hedge maze, marble maze are open (four, spread over the garden).

New: `Swivel` + `SwivelSet` (turn in steps; all on target sets a flag), the hedge maze (built by
the generator, deterministic), the gazebo, the shed, outdoor ground, garden walls, a gate. The
walkability test learns each room's size (the courtyard is too big for its fixed 9 m span).

---

## Order of work

1. This plan.
2. The Courtyard (biggest change; new outdoor pieces show up early).
3. The Music Wing.
4. The Gadget Room.
5. Each with tests in co-op and solo, captures, hints, docs; commit and push after each.
