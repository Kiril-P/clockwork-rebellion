# Clockwork Rebellion

The tower rings when you step on a switch or jump from the gold marks. The last toll turns your route into an echo. Move again and the two of you play the next lap together. Ten rooms, one keyboard, local progress.

Open `project.godot` in Godot 4.7.2. Press F5 for the story. Space or a click opens the tower at the last saved room. For practice, open [Rescue](scenes/rescue.tscn) to catch a falling cat, [Three High](scenes/three_high.tscn) to ride two stacked echoes, or [Three Bells](scenes/three_bells.tscn) for a three-room run. Press F6 to play the selected scene. Each route keeps its own save. The clock waits for your first move on each lap.

| Input | Action |
| --- | --- |
| A / D or arrows | Move. If you hold both directions, the last one wins. |
| Space, W or Up | Tap for a short jump or hold for up to 0.2 seconds for more height. |
| R / Backspace | Retry instantly with echoes intact / remove the last echo |
| H | Reveal one of three clues in any room. Press again after the third to hide them. |
| Esc | Pause or resume. R while paused resets the entire room. |
| M / T / V | Toggle sound, quieter ticking or reduced motion |
| F11 or Alt + Enter | Toggle fullscreen where the host permits |

After a fall, move or jump to cut the rewind short. Hold a direction and press R to start running immediately. A fall or a bell waits for a new press, so you can keep holding the direction and tap jump when you’re ready.

The dial counts in gold. Blue means the tower caught your echo. While the clock waits, you can see where the bell caught each cat. In Three High you see their starting positions so you can plan how to board. Progress saves at each door. Audio and motion preferences save immediately. After the last room, wait for the ticking to return. Space or a click starts another climb.

## Run checks and export

Use Python 3.10 or later for the test runner and Godot with matching export templates. Set `GODOT` to its path. Run from the project root.

```sh
python3 addons/kit/cli/kit.py test --full --shards 1
mkdir -p build/web
touch build/.gdignore
"$GODOT" --headless --export-release Web
"$GODOT" --headless --export-release macOS
```

Serve `build/web` over HTTP to play locally. For [itch.io](https://itch.io/docs/creators/html5), zip the contents with `index.html` at the root, include the [credits](assets/credits.txt) and [Godot notices](https://godotengine.org/license), and mark the ZIP for browser play. The build is single-threaded. Use a 960×540 embed with the fullscreen button and a keyboard. The local macOS export uses ad hoc signing.

[Design and spoilers](docs/design.md) · [Visual direction](docs/decisions.md) · [Credits and asset licenses](assets/credits.txt)

Private playtest. AI-assisted code and artwork make it ineligible for [Godot Wild Jam #100](https://itch.io/jam/godot-wild-jam-100).
