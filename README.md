# Clockwork Rebellion

Hold left until the second bell. Release, then run right. A blue cat repeats your walk and opens the door for you. In the next room you can jump on its back. Four floors, six rooms each. One player, keyboard, local progress.

Open `project.godot` in Godot 4.7.2. Press F5 for the story. Space or a click opens the tower at the last saved room. Press Tab to explore the tower. Run up to an arch and press Enter. Climb the stairs or jump again in midair to spring off your echo. Step onto the mint end of the clock hand and ride it to the opposite stair. Press S or Down to drop. Run off either edge to reach another floor. You can also click a floor arrow or a door. A gold marker shows the story checkpoint. Mint thresholds show the rooms you’ve cleared.

Picking another door holds the current story lap in memory, even mid-jump. Clear the practice room to return to the gallery, then press Esc to resume the story. To leave a practice room early, choose **Back to story** on the pause menu. Quitting resumes the story from its last checkpoint.

For a separate practice save, open [Rescue](scenes/rescue.tscn) to catch a falling cat, [Three High](scenes/three_high.tscn) to ride two stacked echoes, or [Three Bells](scenes/three_bells.tscn) for a three-room run. Press F6 to play the selected scene. Each route keeps its own save. The clock waits for your first move on each lap.

| Input | Action |
| --- | --- |
| A / D or arrows | Move. If you hold both directions, the last one wins. |
| Space, W or Up | Tap for a short jump or hold for up to 0.2 seconds for more height. |
| R / Backspace | Retry the lap with echoes intact / remove the newest echo. Both work from pause. |
| H | Freeze the lap to read a clue. Press H for more or to close. Moving or jumping resumes play. |
| Esc | Pause, go back or resume. Choose **Restart room** to clear its echoes. |
| Tab | Open or close Rooms. In the hall, press Jump twice to echo jump or S / Down to drop through a platform. |
| Q / E or Page Up / Page Down | Change floors in Rooms, even during a jump. |
| Enter | Enter a door in the hall. In a puzzle, just run through the lit door. Enter or Space selects items in other menus. |
| M / T / V | Toggle sound, quieter ticking or reduced motion |
| F11 or Alt + Enter | Toggle fullscreen where the host permits |

**Options** adjusts music, bells and ticking independently. Open **Controls**, select an action and press a key. Assigning a key that is already in use swaps the two bindings. Esc cancels. The arrows and W remain available as alternatives unless reassigned. Controls, volume, mute, quiet ticking and motion preferences save immediately.

After a fall, move or jump to cut the rewind short. Hold a direction and press R to start running immediately. A fall or a bell waits for a new press, so you can keep holding the direction and tap jump when you’re ready.

A gold bell records. Its dots count the strikes. Jump from the arrow marks, or stay on flat gold until the last toll. A wired plate without a bell only works while a cat stands on it. Stripes show a preview. A solid mint bar can carry you. The tower lights up and the ticking gains a new part as you climb. After the last room, wait for the ticking to return. Space or a click starts another climb.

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
