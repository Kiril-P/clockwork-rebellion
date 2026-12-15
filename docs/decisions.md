# Clockwork Rebellion

## 2026-12-14 · Kiril’s picks

- Idea 5. A side-on puzzle platformer in a clock tower. Each ten-second revolution can leave a recording of your route. The next lap plays alongside it.
- “i love the puzzle aspect.” Keep the test of skill in working out the solution. A steady tick should make you want another revolution.
- “Eerie mystery. You discover who has been winding the clock from inside.”
- “try out different things and we can playtest and try and zoom in on 1.” The separate dial exercise was confusing. Keep the runner and the effect of every action visible in one room.
- “Push it closer to #5 with a larger runner and flowing scarf.” The larger silhouette still matters. The first runner and both later scarf designs were rejected.

## Pixel workshop · 15 December 2026

Kiril rejected the previous study as “too AI”. Test a consistent room before applying anything to the campaign.

1. Use [Can It Code?’s 16-colour process](https://www.youtube.com/watch?v=cr_1P_t2SoI&t=61s), with one palette shared by the room, characters and UI.
2. Keep the giant working clock from idea 5. Separate the hands from the glass.
3. Look for GODFARM’s chunky silhouettes in [rvros’s Adventurer](https://rvros.itch.io/animated-pixel-hero) and [OboroPixel’s free cat](https://oboropixel.itch.io/character-animations).
4. Use ONE MORE HIT’s Night Steel as a reference for quiet shadow shapes behind the runner.
5. Compose at 320×180. One pixel equals three world units. Never resample a moving sprite.
6. Reserve bright gold for the live runner and cyan for echoes and powered circuits.
7. Keep the artist’s animation, including the scarf. Align by the floor line, never by a changing outline.
8. Keep one bitmap face and a fixed side camera. Use whole positions for art, full precision for collisions.
9. Test two switches, two recordings and a jump across the dial in *A pair of hands*.
10. Reject fringes, stray colours, drifting features, noisy edges and uneven outlines.

### Play the same jump

Open [A pair of hands](../tests/runner_study/compare.tscn) in Godot 4.7.2 and press F6. Tab swaps the runner and both echoes on the current animation frame. B switches between Dusk and Sunset. Settings and room progress live in memory during the study.

Move with A and D. Go left and press E on the floor switch. On the next lap, jump up to the middle step with Space, go left to the balcony and press E again. On the third lap jump to the right while the two echoes hold the door open. R retries the current lap. Backspace removes the last recording.

![Apprentice running through the two recorded routes in Dusk](runner-study.gif)

| Choice | What to watch |
| --- | --- |
| Wind-up apprentice | [rvros’s Adventurer](https://rvros.itch.io/animated-pixel-hero) with a brass key fitted to the strap. It slips behind the scarf on the way down. |
| Tower cat | [OboroPixel’s cat](https://oboropixel.itch.io/character-animations) has a pale silhouette, a long tail and a low run. Watch the change in height between standing and jumping. |
| Dusk | The clear arches leave a band of sky behind the upper switch. |
| Sunset | Ivy, lanterns and a roofline frame the same jump. |

The drawings are adapted from the artists’ animation packs. [Source paintings, prompts, credits and conversion](pixel-sources.md) record the inputs and the steps for the next room. The campaign needs an approved frame before adopting a look.

## First playtest · Superseded

The rejected first pass used the following settings.

- **Frame.** Fixed side view, 960 × 540 canvas, 1280 × 720 window, aspect kept, nearest filtering. The runner is about 82 canvas pixels tall. A recorded hood is a landing surface only when its cyan edge is visible.
- **Art.** Hooded Wanderer Lite in `assets/art/wanderer.png` under the [included license](../assets/art/wanderer-license.txt). Preserve the pack’s one-pixel outline and running poses. Wardrobe recolours both casts and stitches the deeper cowl into each pose. The scarf follows fifteen prior shoulder positions. The large painted clock and atlases sit behind the actors.
- **Light.** Ink #071229, gold #FFB51C for the player, #76FCFF for recordings and active circuits. Motes and the rewind flash disappear under reduced motion. The silhouette behind the glass strengthens on each floor.
- **HUD.** Jersey 10 lettering, room at left, seconds over the clock, echoes at right. One changing line below the platforms. Movement controls the replay, waiting controls timing and the last room reverses a route. The rejected standalone dial has no role in play.

## Art brief for the first room

1. Read the chamber from one fixed camera like [Braid](https://braid-game.com/). Borrow the clarity of cause and effect from [ElecHead](https://namatakahashi.itch.io/elechead) and the sense of performing beside yourself from [The Last Clockwinder](https://blog.playstation.com/2023/01/19/the-last-clockwinder-brings-clever-automation-puzzles-to-ps-vr-2/).
2. Start with one free side-view character pack with run, jump and landing frames. Verify its licence against the actual download. Build echoes from those same frames.
3. Match ONE MORE HIT’s readable chunky silhouettes and Night Steel’s consistent light. The gold scarf has to read when the hero turns.
4. Avoid glossy concept art in the game, mixed pixel scales, disconnected platforms, generic UI panels and particles hiding foot contacts.
5. Use the higher resolution for the clock numerals, hood and mechanical silhouette. Keep all landing edges aligned to their collision surfaces.
6. Moonlight silhouettes the iron tower. Tarnished brass belongs to the mechanism, warm gold to the live actor, translucent cyan with broken outlines to a recording.
7. Inked clock marks, tiny bells and exposed brass teeth form the interface. One matching bitmap font for prompts. No coins, lives or inventory.
8. Trace each plate to its machine. Use sound, light and physical motion to communicate an active contact.
9. The signature frame has two echoes holding switches as the living player rides the hand past the figure inside the glass.
10. Compare the live runner and echo with idea 5. Only freeze a final frame after Kiril approves it.

## Release boundary

Private Godot build. The design target is [Godot Wild Jam #100](https://itch.io/jam/godot-wild-jam-100), Revolution, 20 December 2026 at 21:00 UTC. Its rules exclude AI-coded games and AI content on the project page. This project uses AI assistance. Keep authorship accurate and get explicit permission before any release or submission.
