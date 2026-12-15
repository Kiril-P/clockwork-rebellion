# Clockwork Rebellion · 0.2.0

Play as [Bell collar in Dusk](STYLE_LOCK.md) in all eight rooms. Open `project.godot` in Godot 4.7.2 and press F5. The clock starts on your first move. Wait on the left switch for two bells, then jump right on the next lap. [Controls and checks](../README.md) · [Playthrough with spoilers](design.md).

## Three Bells · 15 December 2026

Open [Three Bells](../scenes/three_bells.tscn) and press F6 to try the redesigned Counterweight, Echo Ladder and Last Chime together. The rooms now record automatically. A gold count leads to a blue handoff. The lift, the jump and the two final switches each have their own rhythm. Progress is separate from the eight-room campaign. Press H for a clue, then again for a stronger one. A new player should try the rooms before reading the solutions.

The [fun audit](fun-audit.md) tested the earlier route. In the revised rooms, all three recorded solutions cleared with moving echoes. Replaying the same inputs with the echoes fixed at their final positions cleared zero. This checks those specific routes. A fresh player still needs to judge whether each discovery feels fair.

All 17 kit tests passed after a clean Godot 4.7.2 import on Linux. Keyboard runs cleared the short and full routes, reloaded a saved echo and preferences and restarted after the ending. Both a running jump and a vertical jump worked in the ladder room. Holding a direction through the handoff left the new lap waiting. All 50 frames from the three rooms stayed inside the 16-colour palette. Window checks covered 812×375, 1920×1080 and 1366×768.

## Campaign · 15 December 2026

The 20 px cat, cyan helpers and figure inside the glass share an animation grid. The game saves the first successful helper’s movements, including facing, landings and blinks. Older version 1 saves keep their original routes.

Seven reference poses matched the chosen study exactly in the art pass. The original 49 campaign frames and 88 jump frames used only the 16 tower colours.

Use the source project for this playtest. Previous standalone Mac and Web exports predate the change.

## Art workshop

Open [A pair of hands](../tests/runner_study/compare.tscn) in Godot and press F6. Tab changes the cat and both recordings. B switches the light. The workshop shares the campaign renderer and keeps its progress in memory. [See the jump](decisions.md#play-the-same-jump) · [Rebuild the art](pixel-sources.md).

Private playtest. AI-assisted implementation and art are excluded by [GWJ #100](https://itch.io/jam/godot-wild-jam-100).
