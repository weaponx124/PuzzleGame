# Design — working doc

Local co-op (2 players, one PC) first-person escape-room puzzle game.
Touchstones: **Escape Academy** (split-screen co-op, everyone always has a job) and
**The Room** (tactile close-up puzzle boxes, mechanisms hiding mechanisms).
Target: PC / Steam. Engine: Godot 4.8, GDScript.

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

## Controls

The same actions work on both devices. Every interaction supports **drag** (mouse or stick) and
**discrete steps** (scroll wheel / LB-RB / d-pad), so a controller is never worse than a mouse.

| Action | Keyboard & mouse | Controller |
|---|---|---|
| Move / look | WASD / mouse | Left stick / right stick |
| Interact, grab, drag | E or left click (hold to drag) | A (hold to drag) |
| Back / leave close-up | Q or right click | B |
| Step a dial etc. | Scroll wheel, ← → | LB / RB, d-pad |
| Inventory | Tab | Y |
| Pause | Esc | Start |

Devices:
- **Lobby:** each player presses any button on their device to join.
- **Solo:** player 1 listens to *all* devices at once, so you can switch between pad and mouse freely.
- **Co-op:** each player owns one device; **Pause → "Switch my input device"** and press a button
  on the new one. A device owned by the partner can't be stolen.

## Vertical slice — "The Clockmaker's Study" (working title)

Goal: one polished room, 5–6 linked puzzles, proving the look and the co-op loop.

Setting: a lamplit study of a reclusive clockmaker. Warm practical lights, dark wood, brass.

Threads (draft):
- **A — Desk:** 3-dial lockbox (code clue is on the far wall, i.e. the B side) → brass gear →
  fit into the wall clock's gear train → clock strikes, a hidden panel opens.
- **B — Bookshelf:** pull books in the order a poem describes (poem is in a desk drawer, A side) →
  cabinet with a lantern slide → project it onto the wall to reveal symbols.
- **Together:** the exit door has a two-person mechanism — one player holds the counterweight
  lever while the other sets the time on the clock's hands to the projected symbols.
- **Separated (stretch):** a dumbwaiter carries one player to a cramped workshop above;
  they read gauges and describe them while the other adjusts valves below.

## Status

- [x] Split-screen 2 players, solo mode, lobby join, pause menu
- [x] Per-player input routing, controller and keyboard & mouse, device switching
- [x] Walk / focus / close-up inspect, virtual cursor, drag + step interactions
- [x] Dial part, combination lockbox puzzle, global puzzle flags
- [x] Graybox test room with lighting pass
- [x] Automated tests and headless screenshot capture
- [ ] Inventory and item hand-off between players
- [ ] More part types: button, lever, drawer, slider, socket (place an item)
- [ ] Interaction audio
- [ ] Slice room layout and art pass (Poly Haven / Sketchfab / generated props)
- [ ] Steam export preset
