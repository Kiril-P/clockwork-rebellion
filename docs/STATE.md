# Clockwork Rebellion · 0.2.0

Play as [Bell collar in Dusk](STYLE_LOCK.md) in all eight rooms. Open `project.godot` in Godot 4.7.2 and press F5. The clock starts on your first move. At the left switch press E, then jump right on the next lap. [Controls and checks](../README.md) · [Playthrough with spoilers](design.md).

## Campaign · 15 December 2026

The 20 px cat, cyan helpers and figure inside the glass share an animation grid. The game saves the first successful helper’s movements, including facing, landings and blinks. Older version 1 saves keep their original routes.

All 14 kit tests passed after a fresh macOS import. Keyboard runs on macOS and Linux cleared all eight rooms, reloaded a saved echo and preferences and restarted after the ending. Seven reference poses matched the chosen study exactly. The 49 campaign frames and 88 jump frames used only the 16 tower colours.

Use the source project for this playtest. Previous standalone Mac and Web exports predate the change. The next playtest needs a new player to try the lift, the first solid echo and the moving clock hand without coaching.

## Art workshop

Open [A pair of hands](../tests/runner_study/compare.tscn) in Godot and press F6. Tab changes the cat and both recordings. B switches the light. The workshop shares the campaign renderer and keeps its progress in memory. [See the jump](decisions.md#play-the-same-jump) · [Rebuild the art](pixel-sources.md).

Private playtest. AI-assisted implementation and art are excluded by [GWJ #100](https://itch.io/jam/godot-wild-jam-100).
