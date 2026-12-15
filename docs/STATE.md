# Clockwork Rebellion · 0.2.0

Kiril chose idea 5, the eerie winder reveal, and a larger runner. He rejected the hood and scarf designs. See [visual decisions](decisions.md) and [the eight-room route](design.md).

The playable build starts in the first room and runs through the final bell. Subsequent visits continue at a saved doorway. Open the project in Godot 4.7.2 or run an exported Mac or Web build. [Controls and checks](../README.md).

The full kit suite passed all 14 cases. An input-driven run crossed all eight rooms and restarted. Chromium checks covered the opening at 812×375, 1366×768 and 1920×1080, a reload after the first door, and saved preferences. The macOS export passed local signature verification and headless startup.

## Runner study · 15 December

[Compare Chime, Brass and Nell](decisions.md#character-casting--15-december-2026). Open `tests/runner_study/compare.tscn` in Godot 4.7.2 and press F6. Tab changes the live character and all recordings together. The study keeps progress in memory.

All three characters use the same 800×450 room. The input check covers changing the cast mid-jump, preserving an echo through a rewind and landing on the first frame of platform contact. The campaign uses the first playtest art until Kiril chooses a lead.

Private playtest. AI-assisted implementation and art are excluded by [GWJ #100](https://itch.io/jam/godot-wild-jam-100).
