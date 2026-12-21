# Clockwork Rebellion · pixel workshop

Open [the study](../tests/runner_study/compare.tscn) in Godot 4.7.2 and press F6. Tab changes the runner and both echoes in place. B changes the room. Run the same jump across the dial in both settings. [The motion study](decisions.md#play-the-same-jump) shows Bell collar at twice native size.

## Rebuild the eight textures and game icon

The campaign loads [Bell collar, the figure behind the glass, Dusk and the mechanisms](../assets/art). The [other four textures](../tests/runner_study/art) are for comparison. To remake them, put the original `FreeCatCharacterAnimations.zip` from [OboroPixel](https://oboropixel.itch.io/character-animations) in a directory outside the project. Keep the ZIP intact. The example uses the Downloads folder. Run these commands at the project root.

```sh
godot --headless --script tests/runner_study/press.gd -- "$HOME/Downloads"
godot --headless --import
godot res://tests/runner_study/compare.tscn
```

[press.gd](../tests/runner_study/press.gd) reads the three original paintings, converts the rooms and six props, then packs four versions of the cat with matching echoes. Bell collar also supplies the silhouette inside the clock. The game icon combines the first idle drawing with the brass dial from Dusk. The source folder has a `.gdignore` so Godot imports only the finished textures. The [layout](../game/clock_layout.gd) defines the 320×180 grid, all 16 inks, the prop rectangles and the shared foot position. Daniel Linssen’s [m5x7](https://managore.itch.io/m5x7) supplies the lettering. The font has no smoothing at the displayed size.

## Change a drawing

[The cat master](../tests/runner_study/sources/costumes.png) holds the three pixel edits at their final resolution. Each 320×160 strip contains four rows of eight 40×40 cells. The top strip is Bell collar, the middle is Watchmaker and the last is Red scarf. The foot anchor is (20, 37) in each cell. The original is converted directly from the artist’s ZIP.

| Cells, starting at zero | Motion |
| --- | --- |
| 0–7 | Tail sweep and rest |
| 8–17 | Two halves of a running stride |
| 18–21 | Takeoff and tuck |
| 22–25 | Fall |
| 26–27 | Contact and recovery for the two larger cats |
| 28 | Blink once in four tail sweeps |

Bell collar lands using cells 19, 18 and 0. The signed pose in the saved recording selects the drawing and facing direction.

Edit a cell using the shared palette and binary alpha. Rebuild to refresh both the live version and its echo from the same pixels. Keep the master and the adapted sheets with the game. [OboroPixel](https://oboropixel.itch.io/character-animations) permits modification and game use and prohibits redistribution as a standalone pack.

## How to make another room match

1. **Start from one painting.** Use the [same reference for each batch](https://www.youtube.com/watch?v=cr_1P_t2SoI&t=270s). Keep scenery, characters, collision surfaces and working parts separate. Leave a transparent gutter around every prop. In this room the bright arch uses the closed door’s stonework so the jamb stays still as the door opens.
2. **Freeze the palette.** Follow the [palette and sampling pass](https://www.youtube.com/watch?v=cr_1P_t2SoI&t=90s). Keep twelve chosen inks and sample four from the original Hall. In top-left image coordinates these are `#15132d` at (267, 73), `#28264c` at (401, 74), `#fde18d` at (850, 169) and `#86b99f` at (237, 295). Keep that set fixed across rooms, lettering, live sprites and echoes.
3. **Recover the grid per object.** Find the opaque bounds inside each sheet slot. Divide those bounds by the target width and height independently. For each cell sample the central 60% on each axis, keeping pixels at least half opaque. If fewer than half qualify, leave the cell clear. Otherwise take the median of each RGB channel and pick the closest ink by squared RGB distance. Clean isolated flecks on the scenery. Keep a single pivot for the etched dial and moving hands.
4. **Preserve the drawings.** Use the [pose reference principle](https://www.youtube.com/watch?v=cr_1P_t2SoI&t=431s) with OboroPixel’s cat as the motion guide. Map fur, cloth, brass and boots by material. Keep the amber brows readable and separate the tail and scarf throughout the run. Add one dark pixel of outline. Give each echo the exact same silhouette. Store progress through the stride or jump to let Tab change drawings without restarting the action.
5. **Judge the overlap.** Compare a run, a landing and a jump past the four o’clock mark with two echoes active. Check for cropped feet, blinking props, stair edges that look walkable, text covering the ears and hands that merge with the runner. Test at integer scale, first at 2× and then at 4× and 6×. A palette check catches soft edges. Only motion shows whether the pose reads.

## Static source images

The [tutorial](https://www.youtube.com/watch?v=cr_1P_t2SoI&t=143s) used Nano Banana 3 through Higgsfield. This study used built-in ImageGen for the three source paintings below. Regenerate the game art from these saved inputs to reproduce the textures exactly. New generations can change the layout and will need new crop checks.

| File | Input | Background |
| --- | --- | --- |
| [hall.png](../tests/runner_study/sources/hall.png) | Text | Opaque |
| [hardware.png](../tests/runner_study/sources/hardware.png) | hall.png | Transparent |
| [belfry.png](../tests/runner_study/sources/belfry.png) | hall.png | Opaque |

<details>
<summary>Hall prompt</summary>

```text
Use case: stylized-concept. A single flat 16:9 horizontal PIXEL ART BACKGROUND LAYER for an original side-view clocktower puzzle platformer called Clockwork Rebellion. No titles. Design on a true 320 by 180 retro console pixel grid enlarged with nearest-neighbor. Extremely deliberate, crisp chunky 16-colour hand-placed square pixel clusters, big economical shapes. Each step of a diagonal must be an obvious square of identically sized pixels. Something a veteran pixel artist could place by hand. Restrained lush art direction. No smooth gradient, no anti-aliasing, no brushwork, no fake bevels, no dithering haze, no star sprinkles, no glow, no noise or fine texture. No outlines narrower than one chunky pixel. No variety of line widths.
Scene: high inside a disused gothic clock house hanging above an old city, seen dead straight on. In deep blue twilight. In the exact horizontal center, one huge, striking, perfectly ROUND tarnished brass circular clock window. Its center is at 50% x, 34% y of image, outside diameter 52% of image height. Obvious bright pale honey glass, bold hour batons made of thick dark inset rectangular ticks, art deco frame, two concentric bands, simple four-point ornaments at 12 and 6. Bare empty face with NO HANDS AT ALL, NO NUMBERS OR LETTERS, no center dot; I will add animated hands. Keep the disk clean, luminous and readable. Leave enough room over the rim for the HUD. A pair of soaring arched open windows to either side with distant layered rooftops and bell spires against a muted blue-green sky; one long bank of low clouds, tile silhouettes. Massive indigo piers of stone, implied rivets, a few climbing drooping ivy leaves, deep cutout shadows and two hanging copper bell shapes at opposite edges. Compose the luminous focal point against rich deep indigo, cool twilight falls towards near black under the dial. Tiny asymmetric story details on the outer edges only. Strong negative space. Lower 40 percent of scene is mostly flat dark indigo shadow and extremely subtle oversized dark gear silhouettes at the bottom corners. Keep it dark and quiet behind play. Do not draw any gameplay: no flooring, no platforms, no ledges, no doors, no HUD, no UI, no lettering, no typography, no characters, no light rays, no perspective. Top 8 percent almost black. Whole canvas, edge to edge, no border. Palette references only: 101127 201e3d 34345c 46547b 37657a 589598 91c5ae 6e3d50 b16047 e99b50 ffd772 fff2c2. Separate these colours in crisp flat shapes. Actual retro level artwork, emphatically NOT an illustration or a detailed painting.
```

</details>

<details>
<summary>Hardware prompt</summary>

```text
Use case: stylized-concept. The provided game background is the STYLE REFERENCE ONLY. Reuse its hand-placed square pixel art, line thickness and materials exactly. Draw a completely separate transparent hardware SPRITE SHEET for the same 320x180 side-scrolling clocktower platform game. Widescreen. 3 columns by 2 rows, SIX separated objects, same-scale. One isolated standalone object centered in each equal rectangular cell. No background, no cast shadows, leave at least one-sixth of each cell as clear transparent padding on ALL sides. ANTIALIASING OFF, a VERY low-resolution, VERY chunky grid. Bold stair steps, big deliberately grouped colour clusters, dark indigo outline, flat colours, one hard-edged shadow and one highlight per material. Like each cell originally drawn as only 56×48 square pixels, enlarged nearest-neighbor. No gradients. Direct orthographic FRONT view. No isometric, no lettering or labels, no digits, no gridlines or dividers, no other objects. Precisely these six:
Row 1 LEFT: one closed gothic round-top belfry exit door. Warm amber oak wooden planks, small brass diamond lock; a thick indigo cut stone arch with a brass keystone at the crown. Flat base. Readable simple bold 32x40 pixel shape.
Row 1 MIDDLE: one OPEN version of that IDENTICAL arch, same size and same blocks. A simple empty warm pale yellow glowing opening. NO DETAIL INSIDE, NO STEPS, bright light fills the cutout.
Row 1 RIGHT: one large front-facing perfectly circular aged bronze cogwheel with 12 big square gear teeth, six broad spokes, empty holes, little bright highlights on the tops, dark outline.
Row 2 LEFT: one wide horizontal floating platform, 4 times wider than tall. Aristocratic gothic bridge: flat, flush level bright warm brass walking surface over thick cool blue-grey indigo stone blocks, iron corner brackets, short stone corbels under both ends. Darkest indigo outline. Clean simple repeatable center blocks. No plants.
Row 2 MIDDLE: one chunky brass floor button, wide and short like a pressure switch seen directly from the side. Central long bright golden flat push surface raised slightly above the stepped dark metal foot.
Row 2 RIGHT: one dangling bunch of ivy hanging down on one side from a horizontal lip. Dark teal and turquoise sage leaves, deliberate clusters, no tiny detail.
Grounded in design of the attached image. No clock illustration on this sheet. Gold light from upper left. Palette only 101127 201e3d 34345c 46547b 37657a 589598 91c5ae 6e3d50 b16047 e99b50 ffd772 fff2c2. The background around and between the objects must be true transparent alpha. No antialias, no texture, no glows.
```

</details>

<details>
<summary>Belfry prompt</summary>

```text
Use case: style-transfer. This is the background layer of an original side-scrolling pixel-art puzzle game Clockwork Rebellion. Keep exactly this wide 16:9 crop and the precise circular CLOCK DIAL of the supplied reference: identical position centered (50%,35.55%), radius 26.4% of picture height, amber ivory diffuse face, same twelve readable chunky dark tick marks. Keep the dial blank: no hands or letters. A second variation for comparison in the same room: the forgotten overgrown ASTRONOMER'S BELFRY. Give the WORLD a much more artisanal hand-built old 16-bit pixel art treatment. Dense, carefully designed little discoveries in LARGE crisp grouped blocks of pixels. The medieval clock tower has been abandoned for centuries: asymmetrical creeping wild turquoise ivy among stone blocks and crooked round brass lanterns on chains. Replace orderly side windows with two asymmetrical open lancet arches, the left with a length of torn rust red silk and windblown leaves; the right full of countless distant layered tiled roofs with chimney silhouettes, amber-lit tiny square windows, a sunset with large mint-green and muted teal stair-stepped cloud banks across the skyline. A few dark eaves and wooden supports frame the scene. The massive clock frame has exposed brass escapement gears tucked around its left edge and inset tiny celestial star inlays. Architectural silhouettes of giant machinery barely visible in the lower shadows, the lower third remains dark flat indigo with very little contrast so I can place gameplay there. Small areas of rustic copper colour, warm straw-colored highlights, deep dusky blue slate and dark velvet plum. Include just a little wabi-sabi irregularity. Moody, secret, handcrafted. Use a single 320x180 DOS pixel artist grid enlarged with nearest-neighbor and approximating ONLY these flat colors 0d0e21 15132d 28264c 424374 52618b 385e75 598591 86b999 6d3748 b45b47 ef9046 fde18d fff5c3 ff4351 1cc7cd a6ffed. Bold clusters, clean lines, meaningful breaks in repetitive shapes. Each step on a diagonal is a deliberate crisp square. One strong shadow colour per material. Entirely FLAT cel pixel: no spray, no gradients, no paint texture, no speckling, no tiny noise, no soft glow or airbrush, no fine lines. Strict 2D straight elevation. No actors, no ground, no game UI, no numbers, no lettering, no floor platforms, no doors, no vignettes or borders. Entire edge to edge game level layer.
```

</details>
