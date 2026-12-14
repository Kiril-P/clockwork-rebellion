# Clockwork Rebellion · 0.2.0

Kiril chose idea 5, the eerie winder reveal, and a larger runner with a flowing scarf. See [visual decisions](decisions.md) and [the eight-room route](design.md).

The playable build starts in the first room and runs through the final bell. Subsequent visits continue at a saved doorway. Open the project in Godot 4.7.2 or run an exported Mac or Web build. [Controls and checks](../README.md).

The full kit suite passed all 14 cases. An input-driven run crossed all eight rooms and restarted. Chromium checks covered the opening at 812×375, 1366×768 and 1920×1080, a reload after the first door, and saved preferences. The macOS export passed local signature verification and headless startup.

## Runner study · 15 December

Kiril reopened the character and scenery direction. [Compare the two runners in motion](decisions.md#art-review--15-december-2026). The standalone Mac study runs one room with Tab switching between Courier and Warden. A change during a jump keeps the position, clock and live recording. The study passed the input check on the exported game data. Both looks were checked at all three window sizes. To compare in the editor, open `tests/runner_study/compare.tscn` and press F6.

The eight-room campaign still uses the previous art. Choose a runner and glass colour from the real game captures before applying the look to the other rooms.

Private playtest. AI-assisted implementation and art are excluded by [GWJ #100](https://itch.io/jam/godot-wild-jam-100).
