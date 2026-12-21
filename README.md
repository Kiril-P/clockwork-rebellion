# Clockwork Rebellion

A puzzle game about a cat that can stand on its own past.

![In Rescue, the cat jumps from the lower ledge. On the next lap its blue echo catches it in midair.](docs/gameplay/rescue.gif)

*Rescue, room 8. Make the jump from below. Then leap from the balcony and catch yourself.*

The clock turns once every ten seconds. When the last bell rings, you’re back at the start. Move, and a blue cat repeats your run, down to the pauses between steps.

At first you need a second pair of paws to hold a switch. By the top of the tower, you’ll be riding your reflection and playing a fall backwards. Somewhere inside, someone is still winding the clock.

## Play

[Download the source](https://github.com/Kiril-P/clockwork-rebellion/archive/refs/heads/main.zip), unzip it and import [project.godot](project.godot) in **Godot 4.7.2**. Press **F5**, then **Space**. Use **A** and **D** to run and **Space** to jump.

Press **Tab** to visit any of the 24 rooms across four floors. Your progress and settings save locally.

<details>
<summary>Keyboard controls</summary>

| Action | Keyboard |
| --- | --- |
| Run | **A** / **D** or **←** / **→** |
| Jump | **Space**, **W** or **↑** · Hold for height |
| Retry with your echoes | **R** |
| Remove the last echo | **Backspace** |
| Pause for a clue | **H** |
| Explore the tower | **Tab** · **Enter** at a door |
| Pause and options | **Esc** |

</details>

<details>
<summary>First room, bells and retries</summary>

Hold left through two bells. Let go, then run right. Your echo walks left to open the door for you.

- The dots over a gold bell count its tolls. Stay on flat gold or jump from the arrows. A silver plate without a bell only works while a cat stands on it.
- A striped cat previews your route. A solid mint bar is a surface you can land on. Keep holding your direction to balance, then jump or steer again to leave.
- After a fall, move or jump to cut the rewind short. **R** retries immediately. **Restart room** in the pause menu clears all echoes.
- **H** freezes the clock. Press it again for another clue or move to resume.

</details>

<details>
<summary>Room picker, practice and settings</summary>

In the hall, jump twice to spring off an echo, ride the clock hand or press **S** / **↓** to drop. Run off either edge or use **Q** / **E** to change floors. You can also click a door. Gold marks your story checkpoint and mint marks completed rooms.

Visit another room and the game holds your story lap in memory, even mid-jump. After a clear, press **Esc** in the hall to resume. To leave early, choose **Back to story** from pause.

**Options** lets you remap keys and mix the music, bells and ticking separately. **M** toggles sound, **T** softens the ticking, **V** reduces motion and **F11** toggles fullscreen.

</details>

## Inside the tower

| Three High | Through Glass |
| :---: | :---: |
| ![Two blue cats stack beneath the rider and spring up to the high door.](docs/gameplay/three-high.gif) | ![A reflection retraces the cat’s turn in the opposite direction, carrying it across the gap.](docs/gameplay/through-glass.gif) |
| Ride an echo riding an echo. | Walk away from the gap to send your reflection across. |
| **The Long Hand** | **The Belfry** |
| ![The cat rides a clock hand while its echo holds the switch below.](docs/gameplay/long-hand.png) | ![Six numbered arches surround the rideable clock hand in the second-floor hall.](docs/gameplay/rooms.png) |
| Catch the hand at six o’clock. Jump off at nine. | Pick a door from the clock stairs. |

To practise a single trick, open [Rescue](scenes/rescue.tscn) or [Three High](scenes/three_high.tscn) in Godot and press **F6**. [Three Bells](scenes/three_bells.tscn) strings together three puzzles from different floors. Each scene keeps its own save.

## Run checks and export

<details>
<summary>Godot 4.7.2 · Python 3.10+ · Web and macOS builds</summary>

Run from the project root. If Godot is on your path, use `export GODOT=godot`. For the standard macOS installation, use `export GODOT=/Applications/Godot.app/Contents/MacOS/Godot`.

```sh
"$GODOT" --headless --import
python3 addons/kit/cli/kit.py test --full --shards 1
```

With matching Godot export templates installed, choose the preset for your platform.

```sh
mkdir -p build/web
touch build/.gdignore
"$GODOT" --headless --export-release Web
"$GODOT" --headless --export-release macOS
```

Serve `build/web` over HTTP to play in a browser. The macOS preset produces a locally signed app.

</details>

## Credits

The cat is adapted from [OboroPixel’s Free Cat Character Animations](https://oboropixel.itch.io/character-animations). [Daniel Linssen](https://managore.itch.io/m5x7) made the m5x7 font. The soundtrack pairs original bells and music with sounds from [Kenney](https://kenney.nl/assets/impact-sounds).

OpenAI Codex assisted with design, code, writing and testing. The scenery, platforms and machinery use artwork generated with OpenAI ImageGen and adapted to a 16-colour palette.

[Credits and asset terms](assets/credits.txt) · [Pixel art workshop](docs/pixel-sources.md) · [Room designs and solutions](docs/design.md) · [Visual decisions](docs/decisions.md)
