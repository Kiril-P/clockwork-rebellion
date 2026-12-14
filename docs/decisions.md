# Clockwork Rebellion

## 2026-12-14 · Kiril’s picks

- Idea 5. A side-on puzzle platformer in a clock tower. Each ten-second revolution can leave a recording of your route. The next lap plays alongside it.
- “i love the puzzle aspect.” Keep the test of skill in working out the solution. A steady tick should make you want another revolution.
- “Eerie mystery. You discover who has been winding the clock from inside.”
- “try out different things and we can playtest and try and zoom in on 1.” The separate dial exercise was confusing. Keep the runner and the effect of every action visible in one room.
- “Push it closer to #5 with a larger runner and flowing scarf.” Keep the deep gold hood, two bright eyes and a trailing scarf on both the live runner and the cyan echoes.

## Art review · 15 December 2026

Kiril rejected the first playtest’s inconsistent art and the runner and scarf. The 3.2× sprite, separate vector ribbon and fine painted stone use competing pixel sizes. Both studies below use the same jump in *A pair of hands*. The campaign awaits a pick.

| A · Courier | B · Warden |
| --- | --- |
| 640×360. Low sprint, raised knee, amber glass. | 480×270. Upright run, pleated cloak, moonlit glass. |

![A and B in motion, with the same inputs](runner-study.gif)

Open [the study scene](../tests/runner_study/compare.tscn) in Godot and press F6, or open the standalone Mac study. Tab changes the look in place, even mid-jump. E saves an echo for the lap. The study keeps progress in memory.

1. Courier adapts the run from [STAEL’s Adventurer Hero](https://stael-l.itch.io/adventurer-hero) and boots from [AU_pixel’s HEROES99](https://au-pixel.itch.io/heroes99-demochar).
2. Warden adapts the cloak and movement from [Oliveira’s Dark Hooded Warrior](https://oliveiramiro2.itch.io/dark-hooded-warrior-pixel-art-player-character-free-2d-sprite).
3. Start with the #5 silhouette. Give the hood a clean contour and keep the face in shadow.
4. Anchor cloth at the collar, with shaded folds, a forked end and visible follow-through.
5. Keep the hero and echoes on the same poses. Compare against ONE MORE HIT’s bold silhouette.
6. Rasterize the entire room to a single native grid per option. Use nearest scaling on the final scene.
7. Cluster the stone in indigo and push the tower back like Little Necromancer.
8. Keep brass below hero gold in brightness. Use cyan for the replay and its circuit.
9. Match dark silhouette edges, top-left light and a shared palette across every object. Avoid a gridded substitute face or a drawn-on stripe.
10. Inspect identical side-view play at rest, sprint, turn, jump and landing with one consistent HUD. Wait for Kiril to choose the runner and clock glass before applying the look to the campaign.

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
