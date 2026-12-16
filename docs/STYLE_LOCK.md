---
type: style-lock
game: Clockwork Rebellion
frozen_on: 2026-12-15
approved_by: Kiril
---

# Bell collar in Dusk

Kiril chose “Bell collar · 20 px, warm highlights” on 15 December 2026. This freezes the lead, the echo and the Dusk look for the tower. A change to that choice would also affect saved memories, the figure behind the glass and the final reveal. Only Kiril can reopen it.

- **Frame.** Fixed side camera at 320×180, 1280×720 default window, viewport stretch with aspect kept and integer scaling. Use nearest filtering and whole art pixels. Three simulation units map to one pixel. Keep full precision in the simulation.
- **Scale.** The resting cat is 20 px high. A cell is 40×40 with feet at (20, 37). Platform masonry repeats every 10 px with separate end caps. Keep a single pixel grid for lettering, scenery, mechanisms and sprites.
- **Art.** [OboroPixel’s free cat](https://oboropixel.itch.io/character-animations) allows edits and game use. Keep the pack out of standalone distributions. Use the top strip of [the cat master](../tests/runner_study/sources/costumes.png). Match the original ears, amber brows, cream muzzle and alternating four-paw stride when filling a gap. [Conversion and source credits](pixel-sources.md).
- **Inks.** Outline `#0d0e21`. Masonry `#15132d #28264c #424374 #52618b`. Distant roofs and glass `#385e75 #598591 #86b99f`. Leather and brass `#6d3748 #b45b47 #ef9046 #fde18d`. Cream fur and door light `#fff5c3`, collar and final seconds `#ff4351`. Recordings, powered circuits and solid echo ledges `#1cc7cd #a6ffed`.
- **Light and motion.** Warm foreground against a cool dusk skyline. One dark outside pixel, material colours inside. Hard light steps and opaque pixels. A short gold trail and thin rewind rim yield to reduced motion. Keep the camera steady. The clock moves in time with the puzzle.
- **Interface.** [Daniel Linssen’s m5x7](https://managore.itch.io/m5x7) at 16 px without smoothing. Top bar for room name, lap state, echo count and the current hint key. Gold pointers name the live cat and its next action. Mint dots trace the saved route. A dashed bar predicts a landing, a solid bar supports the cat. One instruction below the platforms. Keep it through takeoff so the text never sends an airborne cat back to the start. Frame the pause and options panels with a brass rule. Keep all instructions in the same face.
- **Composition.** An enormous working dial between two windows. Keep the entire route readable in the room. No separate timing editor. Use the exact same cat for the player, stored helpers and the winder.
- **Boundaries.** Kiril rejected the standalone dial on 14 December (“am very confused by whatever this is”) and inconsistent runners on 15 December (“the art isnt consistent at all with each other”, “its too AI!!”). Avoid different pixel sizes, generated animation sheets, soft outlines, a simulated ribbon over the sprite and enlarged replacement leads.
- **[Opening and ending](decisions.md#the-same-clock--15-december-2026).** Kiril chose A on 15 December. Frame the clock with stone ledges and an open arch. Use m5x7 at 32 px for the gold title. The same view comes back with empty ledges when the tower falls silent.

## Six doors per floor · 16 December 2026

Kiril selected the [gallery, controls and later rooms](decisions.md#six-doors-per-floor--16-december-2026). Kiril’s “B + A” pick puts six arches on symmetrical clock stairs. Frame the numbers in brass. Keep the mint hand level with the upper steps at both ends and the echo directly below the second jump. Leave the gold story marker over its door and light both sides of the arch in reach of Enter. Show the floor count and room name there, movement hints between arches. Test by echo jumping from Three High to Backwards Bell and riding across to The Echo Ladder. Late chains, pin lights and the silhouette stay behind the platforms, leaving the clock hands and solid mint caps readable.

## Godot reference frames

[Standing](bell-collar/standing.png) · [Running](bell-collar/running.png) · [Crossing the dial](bell-collar/crossing.png)
