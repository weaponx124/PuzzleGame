# Roadmap

From today's graybox toolkit to a finished game on Steam. Each milestone ends with something
you can play and a check-in before the next one starts. Design rules live in
[DESIGN.md](DESIGN.md); the building blocks in [TOOLKIT.md](TOOLKIT.md).

Open decisions are marked **⟶ Decide**.

---

## 1. The game in one paragraph: The Inventor's Heist

Two small-time thieves have heard that a famously paranoid inventor keeps his greatest
creation, the **Perpetual Engine**, somewhere inside his mansion. Every room of the house is a
security contraption he designed to stop *exactly one* burglar. Good thing there are two of
you. You break in room by room, layer by layer, from the garden gate down to the vault, while
a rival thief always seems to be one room ahead.

Tone: **playful, light caper.** Banter, charm and clever contraptions; no violence, no guards
to fight. The inventor is never met in person until late. He's a presence through his
security systems, his smug recorded warnings and his notes to himself.

Why this frame works:
- **Every room is a security contraption.** Puzzles feel like part of the world, and "built to
  stop one burglar" is a reason, inside the story, why rooms need two people.
- **It fits the look we already have:** warm lamplight, brass, dark wood, glass and clockwork.
- **Natural escalation:** each chapter is a deeper layer of security, so difficulty and
  stakes rise together.
- **Built-in personality:**
  - The inventor's recorded warnings: *"If you can hear this, you have made a grave error."*
  - The rival's taunting calling cards left in rooms you haven't reached yet.
  - The two thieves' own lines.
- **Rewards fit naturally:** you're thieves, so the collectibles are loot (§4).

### Story beats (draft)

| Part | Beat |
|---|---|
| Opening | The two of you slip in through the study window. The window locks behind you. Only way out is through. |
| Chapters 1–3 | Each layer of security gets more elaborate. Calling cards from the rival appear ahead of you; the inventor's recordings get more rattled. |
| Midpoint twist | You catch up with the rival, who is trapped in a one-person room they couldn't solve alone. Or the rival turns out to be the inventor's estranged former apprentice, and the Engine was theirs first. |
| Finale | The vault: the biggest two-person contraption in the game. What's inside is not quite what everyone expected. |

### Chapters = layers of security (draft)

1. **The Study & Library:** clocks, locks and hidden compartments (the vertical slice).
2. **The Gallery of Optics:** lenses, mirrors, light beams, a camera obscura.
3. **The Music Room & Conservatory:** music boxes, tuned pipes, a mechanical orchestra.
4. **The Greenhouse & Gardens:** water, valves, the hedge maze seen from the observatory.
5. **The Automaton Workshop & Vault:** clockwork guards to outwit, then the Engine.

### Characters (to develop)

- **The two thieves.** Distinct silhouettes and personalities (e.g. one cautious planner, one
  reckless charmer). Names TBD. Each player picks one.
- **The inventor.** Paranoid, vain, brilliant. Voice in recordings and notes.
- **The rival.** Always a step ahead. Calling cards with a signature symbol.

**⟶ Decide later:** title (working title "PuzzleGame" for now; candidates with no existing
game found: *The Tinker's Will* (fits the old frame less now), *Tick & Tumbler*, *Two Turns
of the Key*). Thieves' names and personalities.

---

## 2. Structure

| Layer | What it is |
|---|---|
| **Room** | 20–40 minutes, 5–8 linked puzzles, 2–3 parallel threads, 1 "together" moment |
| **Chapter** | 3–4 rooms in one wing of the house, ending in a bigger set-piece room |
| **Hub** | The thieves' hideout between rooms: loot shelf, gear, the heist board (room select), replay |
| **Game** | 4–5 chapters (about 15–20 rooms, 8–12 hours) for launch, scoped after the slice |

Rooms save automatically at each solved puzzle, so a couch session can stop anywhere.

---

## 3. Puzzles

### Principles

1. **Physical and fair.** Every answer is in the room. No outside knowledge, no moon logic.
2. **Two hands, two heads.** Clues for one thread live on the other thread's side of the room.
3. **Never colour alone.** Colour clues always pair with a shape or symbol (colour-blind safe).
4. **Satisfying "click".** Each solve gets a sound, a motion and something new opening.
5. **Escalate inside a room.** Early puzzles teach a mechanic, later ones twist it.
6. **Every puzzle has a solo version** and an automated test that solves it.

### Puzzle catalogue

Ideas to draw from across chapters. **P** = parallel (either player), **T** = together
(both at once), **S** = separated (players apart, must talk). Each T/S idea lists its solo
version.

**Clockwork & mechanisms**
- **Gear train (P).** Fit gears of different sizes on axles so the output turns at the right
  speed or direction. A clock hand must sweep exactly once per pendulum swing.
- **Nested puzzle box (P).** A box inside a box inside a box. Each layer uses a different
  mechanism (sliding panels, hidden button, rotating lid, magnetic catch).
- **Escapement timing (T).** One player releases the pendulum while the other must insert a
  pin at the right moment. *Solo:* a slow-motion lever slows the pendulum.
- **Counterweight lift (T).** One holds a winch so a platform stays up while the other
  retrieves something. *Solo:* a ratchet pawl holds it.
- **Automaton (P).** A clockwork figure performs a sequence. Reproduce it on a control panel,
  or fix it so it finishes its routine and hands you something.

**Light & optics**
- **Shadow sculpture (P).** Rotate odd objects on a turntable until their shadow on the wall
  forms a symbol.
- **Mirror relay (S).** One player turns mirrors along a corridor; only the other player,
  at the far end, can see where the beam lands. *Solo:* a periscope lets you see the target.
- **Lantern slides (P).** Insert glass slides and focus a projector to reveal a hidden image.
  Layering two slides combines into the real clue.
- **Anamorphic painting (P).** Scattered painted lines on walls and furniture only line up
  into a word from one exact spot.
- **Invisible ink (T).** One holds the UV lamp steady on a page while the other reads and acts
  on what it reveals. *Solo:* a lamp stand.
- **Camera obscura (S).** A dark room shows an upside-down live view of the garden. The player
  inside describes what the statue is pointing at; the other turns the statue.

**Sound & music**
- **Music box drum (P).** Place pins in a drum so it plays a melody heard elsewhere in the room.
- **Tuned pipes (S).** One player strikes pipes behind a wall; the other matches the notes on
  a keyboard by ear and by a sheet of symbols. *Solo:* a speaking tube carries the sound.
- **Hollow panel (P).** Knock on panels; the one that sounds different hides a compartment.
- **Echo phone (S).** Two candlestick phones connect two rooms. Each player has half of a
  cipher wheel.

**Logic & codes**
- **Cipher wheel (S).** Each player has one ring of a two-ring cipher; they read off pairs.
- **Weighing scale (P).** Balance a scale with odd weights to find which one is hollow.
- **Pressure plates (T).** Stand on plates in the right combination; tiles show symbols only
  while weighted. *Solo:* movable weights.
- **Spot the difference (S).** Two near-identical rooms on either side of a wall. Talk through
  the differences to find what changed.
- **Telegraph (S).** Tap Morse code on a key; the other player's lamp flashes it out.
  Codebook on one side only. *Solo:* a paper tape records the flashes.

**Space & movement**
- **Dumbwaiter (S).** Send items between floors in a little lift. One player upstairs, one
  downstairs, each with what the other needs.
- **Rotating room (T).** One player cranks the room's floor round while the other watches
  which doorway lines up with which corridor. *Solo:* a crank-side viewing window.
- **Hedge maze from above (S).** One player is up in the observatory with a telescope and the
  maze map; the other walks the maze. *Solo:* a periscope on a pole.

**Item puzzles**
- **Combine items (P).** Key bow plus key shaft makes a key. Lens plus tube makes a spyglass.
- **The right tool (P).** A magnet on a string fishes a key out of a grate; tongs take a coal.
- **Trade between threads (P).** Thread A's reward is what thread B needs, and vice versa.

### Vertical slice: "The Inventor's Study" puzzle chain

The break-in starts here: you climb in through the study window and it locks behind you.

Rebuilt with mini-games after playtesting (scenes/levels/study.tscn):

| # | Puzzle | Needs | Gives |
|---|---|---|---|
| 1 | Telephone rings: answer it | — | R.'s taunt (and the idea of the phone) |
| 2 | Lockbox: owl / hourglass / teacup, "Put me through" | Tracing their tangled cords on the switchboard | Clockwork mouse + note corner |
| 3 | Clockwork mouse: set levers A/B/C by the blueprint, wind it into the vent | Mouse; the blueprint across the room | Cameo + note corner |
| 4 | Spot the difference (huddle): the forgery vs the original | Both paintings | Snuffbox + note corner |
| 5 | Globe: spin to the city, press the pole | The letter ("the city of canals") | Astrolabe + note corner |
| 6 | Torn note on the pinboard: pin and turn four corners | 2–5 | "Dial her by name: P-E-L-L" |
| 7 | Dial P-E-L-L (7355) by the dial's letters: the housekeeper and the cuckoo | 6 | Five o'clock |
| 8 | Exit door clock | 7 | Door opens |

The previous chain, kept in the toolkit sandbox (test_room.tscn):

Rebuilt as a puzzle web (docs/ROOM_REDESIGN.md). Two branches braid together at the lantern.

| # | Puzzle | Needs | Gives |
|---|---|---|---|
| 1 | Lockbox: three dials | Code on the east wall note | Brass gear |
| 2 | Wall clock: fit the missing gear | Brass gear | Compartment opens → brass key |
| 3 | Desk drawer | Brass key | Lantern slide |
| 4 | Globe puzzle box: spin to the city, press the pole | The letter on the desk ("the city of canals") | Riddle card + astrolabe |
| 5 | Bookcase (huddle): pull four books | Riddle card + the coat of arms above the fireplace | Cupboard opens → oil lamp |
| 6 | Magic lantern (together): lamp + slide, then focus while the partner watches the wall | Lamp (5) + slide (3) | A clock face on the wall: ten to eleven |
| 7 | Exit door clock: set the hands | The projected time | Door opens |

Plus **3 hidden valuables**: behind the portrait, inside the globe, on the side table (see §4).
And the first of the rival's calling cards, tucked in the lockbox: *"Two of you? Cute."*

### The Gadget Room puzzle web

Up the stairs from the study: the inventor's optics workshop and his club's vault. Three
branches braid together at the vault door.

| # | Puzzle | Needs | Gives |
|---|---|---|---|
| 1 | Signal panel (talking): Simon says; the lamp flashes across the room, the buttons stay dark | The calling card | Brass tube |
| 2 | Sliding tiles | — | Bench drawer → lens + cufflinks |
| 3 | Workbench search: three parts in the clutter, combined twice | — | Arc lamp |
| 4 | Telescope (talking): fit the spyglass, read the courtyard plaque | Tube (1) + lens (2) | Four planet signs |
| 5 | Wall safe (huddle): keypad | The signs (4) + the star chart's orbit count | Signet ring + monocle |
| 6 | Mirror relay (together): fit the lamp, steer the beam into the vault eye; bodies block it | Arc lamp (3) | Eye lit |
| 7 | Vault seal | Signet ring (5) + eye lit (6) | Vault opens |

### The Music Room puzzle web

Up the ladder from the vault. Three branches meet at the duet.

| # | Puzzle | Needs | Gives |
|---|---|---|---|
| 1 | Sliding portrait | — | Cabinet key → cabinet drawer → winding key |
| 2 | Piano bench (huddle): a memory game pairing bird shapes with bird names | The bird print naming each shape | Music cylinder |
| 3 | Gramophone: fit the needles, play the record | Needle tin from the mantelpiece | Whitlock hums the harp's phrase |
| 4 | Harp (by ear): pluck the phrase on the coloured strings | The record (3) | Fallboard key → piano keys |
| 5 | Music box | Cylinder (2) + winding key (1) | The jewel tune |
| 6 | Duet (together): organ leads, piano answers, quickly | Tune (5) + piano open (4) | Conservatory doors |

### The Greenhouse puzzle web

Through the conservatory doors. The plumber and the gardener, but anyone can be either.

| # | Puzzle | Needs | Gives |
|---|---|---|---|
| 1 | Stepping stones (together): stand on both at once | — | Pond drains: shears, jade frog, the water lily's label |
| 2 | Marble maze: tilt it until the marble drops in the hole | — | Sprinkler rose |
| 3 | Thrashing briars (together): snip the stem, then swat eight shoots in 25 s | Shears (1) | The morning glory's label |
| 4 | Pipework (talking): outlets stamped only I and II; the partner watches where water comes out | — | Pipe I feeds the marigold bed |
| 5 | Marigold sprinkler | Rose (2) + pipe I (4) | Mud washed off the marigold's label |
| 6 | Flower clock (huddle): the rings lost their paint | Planting plan + the three labels (1, 3, 5) | Valve wheel |
| 7 | Full pressure to the fountain | Valve wheel (6) + pipe II (4) | Iron flower opens: orchid key → orchid house |

---

## 4. Rewards & currency

Puzzle games reward through the puzzles themselves. Currency should add **curiosity and
replay**, never grind and never pay-to-skip.

### Loot (secrets)

- Each room hides **3 valuables** in optional, clever spots: a jewelled pocket watch in a false
  book spine, a gold snuffbox in a clock that only opens at one time, a cameo behind a painting
  that swings out.
- Loot is shared by the pair (no fighting over it).
- On the heist board (room select): "2/3 valuables". Replaying a room to find the last one is
  the main replay hook.
- Loot has a value; your hideout tracks the **take** (total value), which is what you spend.
- Missed loot sometimes turns up later with the rival's calling card attached: "*Too slow.*"

### Room ratings: "the job sheet"

After each room, three stamps: **Clean job** (finished), **No help** (no hints), **Cleaned out**
(all loot). Optional speed time ("in and out in 18:42").

### What the take buys (in the hideout)

| Spend on | Examples | Why it's good |
|---|---|---|
| **Disguises & outfits** | Hats, masks, goggles, gloves (visible in close-ups), coats, colour schemes | Visible on your partner's screen: shared fun |
| **Gadget skins** | Fancy lockpick set, engraved magnifier, glowing lantern (cosmetic only) | Seen constantly in close-ups |
| **Hideout decor** | Every valuable you steal goes on display; buy furniture, a safe, a cat | The hideout fills up as you progress |
| **Bonus jobs** | Short "safe-cracking" challenges: single tricky puzzle boxes, The Room style | Extra content for puzzle fans |
| **Intel** | The inventor's private notes, blueprints of each room's mechanism, rival dossiers | Rewards curious players with story |
| **Gallery** | Concept art and "how it was built" notes | Nice extra for fans |

Not for sale: hints (always free), progress, or anything bought with real money.

### Partner report card

At the end of each room, a playful summary of how you played together:
"*Gear Whisperer*: placed 4 gears", "*Butterfingers*: dropped the key 6 times",
"*The Hand*: held the lever for 47 seconds". Low effort, high charm, very couch-friendly.

### Achievements (Steam)

Per chapter, plus fun ones: finish a room with no hints, find every valuable, solve the lockbox in
under 30 seconds, hand items back and forth 20 times, finish the game solo.

**⟶ Decide:** loot system yes/no; which spend categories; whether bonus jobs are in scope for launch.

---

## 5. Graphics

### Art direction

**Warm, tactile, slightly stylized realism.** Think lamplight in a cluttered workshop:
brass, dark wood, aged paper, glass, a little dust in the air. Stylized enough that a small
team can build it; real enough that a gear *feels* heavy.

- **Palette per chapter.** Study: amber and walnut. Optics wing: cool blues with brass.
  Greenhouse: green glass and morning light. Observatory: deep night blues and star points.
- **Lighting carries the mood.** Practical light sources everywhere (lamps, candles, windows,
  glowing dials), baked global illumination for richness, dynamic lights for puzzle reveals.
- **Close-ups are hero shots.** Depth of field, a soft key light, rich materials.

### Sources

| Need | Source | Notes |
|---|---|---|
| Textures, HDRIs, some props | **Poly Haven** | CC0, free, no attribution needed |
| Furniture, decor, clutter | **Sketchfab** (already connected here) | Check every model's licence; track credits in `CREDITS.md` |
| Filler props | **Kenney**, **Quaternius** | CC0 |
| Puzzle mechanisms (gears, clocks, locks, lenses) | **Generated by me** in Blender with Python scripts | Exactly fit each puzzle; easy to change |
| Player characters | Stylized CC0 base (Quaternius) to start, or a commission later | See decision below |
| UI | Hand-built in Godot: brass-and-paper style | Fonts from Google Fonts (OFL) |

### Steps

Status: steps 1, 2 and 4 done for the Study (waiting for your approval of the look); 5 and 6
partly done (SSIL, firelight flicker, aim glow, dust, loot glint). Tools: docs/TOOLKIT.md "Art".

1. **Style frame.** One corner of the Study fully dressed and lit. You approve the look.
2. **Material library.** Wood, brass, iron, paper, glass, leather, plaster: shared everywhere.
3. **Mechanism kit.** Script-generated gears, dials, levers, hinges, locks, clock parts.
4. **Prop kit.** Furniture and clutter sourced and converted to the material library.
5. **Lighting pass.** Done in real time: a reflection probe and volumetric fog per room, glare
   tamed, firelight flicker, pools of light on open puzzles, a soft key light in close-ups.
   Not done: baked lighting (needs lightmap UVs on every mesh and a GPU bake; worth it only once
   the rooms are final) and depth of field (blurred the whole close-up in split screen).
6. **Feedback visuals.** Hover outline, solved-puzzle glow, dust particles, glint on hidden loot.
7. **Characters.** Two thieves with distinct silhouettes, plus first-person hands in close-ups.
   Started: P1 is a working-class burglar in a flat cap and waistcoat, P2 an adventuress in a
   leather corset and riding boots (both Sketchfab, CC BY), with idle / walk / run and head tilt.
   Names, personalities, character select and first-person hands still to do.
8. **Performance.** Target 60 fps in split screen at 1080p on a mid-range PC and Steam Deck.

**⟶ Decide:** visible player bodies (the two thieves) vs. a simpler floating-hands
look; whether to budget for a commissioned artist later for characters and key art.

---

## 6. Sound

| Layer | Approach |
|---|---|
| **Mechanical foley** | The heart of the game. Layered clicks, ratchets, slides and clunks, with random pitch and variations so nothing repeats exactly. Sources: Sonniss GDC bundles (royalty-free), CC0 Freesound clips, plus recordings you could make of real objects. |
| **Room ambience** | Ticking clocks, rain on windows, a crackling fire, creaking wood: one bed per room. |
| **Music** | Calm, adaptive: a quiet base track per room, with an extra layer that fades in as you progress and a short sting on each solve. Needs a composer or a licensed library. |
| **Voice** | Text notes at first. Later: the inventor's smug recorded security warnings on wax cylinders and gramophones, and short lines for the two thieves. |
| **Split-screen mix** | Your own interactions are always clear and centred; your partner's are quieter and positional. |

Steps: replace placeholder sounds part by part → ambience per room → music direction (pick
references together) → composer or library → final mix pass.

**⟶ Decide:** music budget: commission a composer (best and unique), license a library
(cheaper), or keep it ambient-only for the slice.

---

## 7. Other features that make it appealing

**Co-op quality of life**
- **Ping.** Point at anything and press a button: a marker appears on your partner's screen.
  Great even on a couch ("this one!").
- **Journal.** Automatically keeps every clue you've seen: notes, symbols, codes. Shared between
  the two players, so nobody has to walk back across the room.
- **Hints.** Three levels per puzzle (a nudge, a direction, the answer), always free and
  per player.
- **Hold-to-toggle** option for two-person holds (accessibility and comfort).

**Online via Steam Remote Play Together.** Local co-op games can be played online with a friend
through Steam, free, with no networking code. A big selling point we get almost for nothing.
We'll test it.

**Platform**
- **Steam Deck:** controller-first already; add a top/bottom split option for the small screen.
- **Steam:** achievements, cloud saves, rich presence ("Breaking into the Inventor's Study").

**Accessibility**
- Colour-blind-safe clues, subtitles for all audio clues, text size, remappable controls,
  sensitivity and invert, head-bob and motion-blur off, field of view slider.

**Replay & extras**
- Heist board with loot counts and job stamps; photo mode; speedrun timer; chapter select.

**Later, if the game does well:** daily or weekly puzzle box, user-made puzzle boxes
built from the toolkit, extra chapters as free updates.

---

## 8. Step-by-step plan

Each milestone ends with a check-in with you. "Me" = Claude, "You" = you.

| # | Milestone | What's in it | You |
|---|---|---|---|
| ✅ 1 | **Foundation** | Split screen, devices, inspect, lockbox, tests, screenshots | Playtested |
| ✅ 2 | **Puzzle toolkit** | Items, inventory, parts, two-person lock, sound hooks | Playtesting now |
| 3 | **Toolkit 2** | Ping, journal, hints, save/checkpoints, item combining, keypad, rotating rings, sliding tiles, light beam/mirror, hold-to-toggle | Quick playtest |
| 4 | **Study, graybox** | The full slice puzzle chain (§3) with solo variants, 3 valuables, a test that plays the whole room in both modes | **Playtest with your girlfriend: is it fun?** |
| 5 | **Fixes from playtest** | Tune difficulty, clues, pacing | Re-check |
| 6 | **Style frame** | One fully dressed and lit corner of the Study | **Approve the look** |
| 7 | **Art & sound pass** | The whole Study at final quality: props, materials, lighting, characters, foley, ambience | Review |
| 8 | **Game shell** | Main menu, settings, hub v1, room select, save slots, loot and report card | Review |
| 9 | **Slice polish** | Bug fixing, performance, Steam Deck check, Remote Play Together test | **Is this a demo?** |
| 10 | **Chapter 1** | Three more rooms plus the chapter finale, using the toolkit | Playtest each room |
| 11 | **Steam page** | Capsule art, trailer captures, store text, demo for Steam Next Fest | Approve and publish |
| 12 | **Chapters 2–4** | Production, about 3–4 weeks of my work per chapter including art | Playtest each room |
| 13 | **Launch prep** | Achievements, cloud saves, localization pass, credits, beta testers | Price, date, launch |

### Things only you can decide or do
- Story frame, title, art approval and music budget (the **⟶ Decide** items above).
- Playtesting, especially as a pair: whether something is *fun* is your call.
- A Steamworks account and the store fee, when we get to milestone 11.
- Any money spent: composer, artist, asset packs.

### Next up
Milestone 3 (Toolkit 2), after your playtest feedback on the current toolkit.
