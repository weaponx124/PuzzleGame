# Design — working doc

Local co-op (2 players, one PC) first-person escape-room puzzle game, also fully playable solo.
Touchstones: **Escape Academy** (split-screen co-op, everyone always has a job) and
**The Room** (tactile close-up puzzle boxes, mechanisms hiding mechanisms).
Target: PC / Steam. Engine: Godot 4.7.2, GDScript.

Full step-by-step plan (story, puzzles, rewards, art, sound, features, milestones):
[ROADMAP.md](ROADMAP.md).

## Pillars

1. **Two pairs of hands, always busy.** Most rooms have 2–3 *parallel puzzle threads*
   so each player can work their own thing, swap when stuck, or team up on a tough one.
2. **Tactile.** Close-up inspection of objects with satisfying moving parts: dials, drawers,
   gears, levers, hidden compartments. Every interaction has motion and sound.
3. **Talk to each other.** Clues often live on the *other* thread's side of the room, and a few
   set-pieces deliberately split the players so they must communicate.
4. **Pick up and play.** Either player can use a controller or keyboard & mouse, and switch any time.

## Co-op structure

Each room mixes three kinds of puzzles:

| Kind | Share of a room | What it looks like |
|---|---|---|
| **Parallel** | most | Independent threads; either player can do any of them. Threads cross-feed clues and items, so players naturally check in, hand things over, or help. |
| **Together** | 1–2 per room | Needs both at once: one holds a lever while the other turns a crank, two keys turned together, one reads a gauge while the other adjusts valves. |
| **Separated** | ~1 set-piece per room or chapter | Players end up in different spaces (a vault, a dumbwaiter shaft, either side of a glass wall). Each sees half the information, so they have to talk. |

Rules of thumb:
- Never let one player stand idle with nothing to do for more than a minute.
- Each puzzle can be solved by either player (no player-locked roles), except separated set-pieces.
- Inspecting is one player per object; the partner can walk up and watch and sees "Your partner is using this".

## Solo play

Solo is a first-class mode, not an afterthought. **Every room must be completable by one player.**

- **Parallel threads** need nothing special: a solo player just works through them one after another.
- **Together puzzles** each get a solo variant, switched on by `GameState.solo`. Typical tricks:
  the lever has a ratchet or can be wedged with a found item, a weight holds the pressure plate, or a
  timer gives one person long enough to run between the two controls.
- **Separated set-pieces** let a solo player do both halves in turn: both spaces stay reachable and
  whatever was seen or set on one side stays that way.
- Clues that rely on "your partner is across the room" work the same: you walk over and look.

**Testing two-person puzzles alone (debug builds only).** In a solo game press **F2** (or the
controller's **Back/View** button) to add a *test partner*: a second body with its own half of the
split screen. **F3 / Back** swaps which body you control. The body you leave stays exactly where it
is, so it can keep holding a lever, standing on a plate or sitting at a close-up while you go do the
other half. F2 again removes it. This lets one person test the co-op version of any puzzle.

## Controls

The same actions work on both devices. Every interaction supports **drag** (mouse or stick) and
**discrete steps** (scroll wheel / LB-RB / d-pad), so a controller is never worse than a mouse.

| Action | Keyboard & mouse | Controller |
|---|---|---|
| Move / look | WASD / mouse | Left stick / right stick |
| Interact, grab, drag | E or left click (hold to drag) | A (hold to drag) |
| Back / leave close-up | Q or right click | B |
| Step a dial etc. | Scroll wheel, ← → | LB / RB, d-pad |
| Pockets (inventory panel) | Tab | Y |
| Pick an item in the panel | Mouse / scroll / WASD | Left stick / LB RB |
| Examine it (turn it over) | E / click in the panel | A in the panel |
| Combine it with a matching item | C in the panel | X in the panel |
| Drop it (deliberately) | Hold Q in the panel | Hold B in the panel |
| Switch held item while walking | Scroll wheel | LB / RB |
| Give held item | Look at partner + E | Look at partner + A |
| Crouch / stand (toggle) | Ctrl | R3 (click right stick) |
| Ping a spot for your partner | F or middle click | D-pad ↑ |
| Journal (shared clues) | J | D-pad ↓ |
| Pause (hints, settings) | Esc | Start |

Settings (pause menu): hold-to-toggle for levers, invert look, look sensitivity.

Devices:
- **Lobby:** each player presses any button on their device to join.
- **Solo:** if only player 1 joins, Enter/Start begins a solo game. Player 1 listens to *all*
  devices at once, so you can switch between pad and mouse freely. For testing,
  `godot --path . -- --solo` skips the lobby.
- **Co-op:** each player owns one device; **Pause → "Switch my input device"** and press a button
  on the new one. A device owned by the partner can't be stolen.

## Vertical slice — "The Inventor's Study" (working title)

Goal: one polished room, 5–6 linked puzzles, proving the look and the co-op loop.

Story frame: **The Inventor's Heist**: two thieves break into a paranoid inventor's mansion
where every room is a security contraption built to stop one burglar (see ROADMAP.md §1).

Setting: the inventor's lamplit study, the first room of the break-in. Warm practical lights,
dark wood, brass.

The room as built (a puzzle web; see ROOM_REDESIGN.md):
- **Open from the start:** the 3-dial lockbox (code on the east wall note), the globe puzzle box
  (turn it to the city in the letter on the desk, press the pole), the swinging portrait (loot),
  and the magic lantern and door clock to puzzle over.
- **Things travel:** lockbox → brass gear → wall clock → brass key → desk drawer → lantern slide.
  Globe → riddle card → bookcase. Bookcase cupboard → oil lamp. Slide and lamp, from the two
  branches, both go into the magic lantern.
- **Huddle:** the riddle card ("take them down as you would read my arms") only makes sense with
  the Whitlock coat of arms above the fireplace: four quarters, each a colour and a sign.
- **Together:** the person at the lantern's focus wheel can't see the wall; the other calls out
  "sharper" or "worse", then reads the projected clock (ten to eleven) for the door's clock.
  Solo: step back and look between turns.

## Status

- [x] Split-screen 2 players, solo mode, lobby join, pause menu
- [x] Solo test partner (F2 / F3) for testing two-person puzzles alone
- [x] Per-player input routing, controller and keyboard & mouse, device switching
- [x] Walk / focus / close-up inspect, virtual cursor, drag + step interactions
- [x] Dial part, combination lockbox puzzle, global puzzle flags
- [x] Graybox test room with lighting pass
- [x] Automated tests and headless screenshot capture
- [x] Inventory, examine items in hand, give to partner, drop and pick up
- [x] Part types: dial, button (momentary/toggle), lever (normal/spring/solo latch), drawer/slider,
      item socket, pickup; flag-driven reveals (FlagMover); two-person lock. See docs/TOOLKIT.md
- [x] Interaction audio hooks with synthesized placeholder sounds
- [x] Cartoon look (ink outlines, brighter grade, solve banner + confetti) and mini-game parts
      (telephone, screws, spot the difference, torn note) in the rebuilt Study; the other rooms
      follow after playtesting it
- [x] Study twists in the spirit of Escape Academy's variety: trace tangled switchboard cords for the
      lockbox code, steer a clockwork mouse through the walls with levers read off a blueprint
      across the room, dial the housekeeper by name with the letters on the dial
- [x] Toolkit 2: ping, shared journal and readables, tiered hints, item combining, loot/take,
      settings, keypad, ring lock, sliding tiles, mirrors and light beams, room exits, save and continue
- [x] Second room (gadget room), a puzzle web: rings + tiles → spyglass → telescope plaque +
      star chart → safe → signet ring; workbench parts → arc lamp → mirrors → vault eye; eye + seal
      open the vault
- [x] Third room (music room), a puzzle web: portrait → cabinet → winding key; programme + bird
      print → bench → cylinder; gramophone record → harp → piano fallboard; music box tune → organ
      and piano duet → conservatory
- [x] Fourth room (greenhouse), a puzzle web: stepping stones (together) → pond → shears →
      briars, plant labels; marble maze → sprinkler rose; pipework routed by call-outs → marigold
      bed sprinkler; planting plan → flower clock → valve wheel → full pressure to the fountain →
      the iron flower → orchid house
- [x] Fifth area (dining hall and butler's pantry), a puzzle web: the old photograph → large gear
      → gear train → dumbwaiter → butler's notes + her Ladyship's note → seating plan → starting
      handle; telegraph + Morse chart → bureau → R.'s letter; shadow sculpture → wine cabinet →
      marbles; handle + marbles + the tune → bell engine
- [ ] Slice room layout and art pass (Poly Haven / Sketchfab / generated props)
- [ ] Steam export preset
