# Clockwork Rebellion · 0.7.0

Play as [Bell collar in Dusk](STYLE_LOCK.md) in all 24 rooms. Open `project.godot` in Godot 4.7.2 and press F5. Press Space or click to enter or continue. The clock starts on your first move. Hold left for two bells, release, then walk right. The first jump comes in room two. [Controls and checks](../README.md) · [Playthrough with spoilers](design.md).

## Reading the room · 17 December 2026

The gold bell shows where a recording ends. Follow its dots. A striped cat shows the route, and a solid mint bar supports a rider. H stops the clock to read a clue. The Relay, Undertow and Through glass reward different routes through the same room. [Solutions](design.md) include a solo ferry crossing and a ride on a moving reflection.

All 30 checks passed after a clean import. A keyboard run through the Mac export cleared all 24 rooms, including the original recording at the last door. The 11,570 captured story frames used the 16 tower colours. A second run resumed with custom bindings after 12 rooms. The web build kept its checkpoint and rebound jump through a reload.

## Reading the bells · 16 December 2026

[Gold labels](decisions.md#reading-the-bells--16-december-2026) show what starts the bells. On the first lap you can hold left to the wall. The last toll saves a mint route. The next lap waits for a new movement or jump. Hold the direction you landed with to balance on an echo. H gives a clue for the current lap. R keeps the echoes even from pause.

## Four floors · 16 December 2026

Press Tab for [six doors per floor](decisions.md#six-doors-per-floor--16-december-2026). Ride the hand from stair to stair. Press Jump again in the air for one extra leap in the hall. S drops through a platform. Enter opens the arch at your feet. Run off an edge or use Q and E to change floors. The gold marker is your story checkpoint. Practice another room and leave through its door or choose Back to story to return to the same attempt. Options includes key bindings, three volume controls, motion and fullscreen.

The new rooms introduce transfers between runners, a ferry controlled by a recording, reversed falls and reflected jumps. Three High is now door 10. The Winder remains last. Older saves resume by room name. Saves from a finished earlier story can only identify the start of the next climb.

All 27 automated tests passed on a clean Godot 4.7.2 import. A keyboard run through the Mac pack used remapped keys, closed after door 12, and reloaded the original first recording in The Winder. The local browser build kept its bindings and checkpoint through a reload. The captured story used the 16 tower colours. A separate keyboard pass entered all 24 doors and resumed a midair story visit with its original velocity and bell count.

## Three High · 16 December 2026

Open [Three High](../scenes/three_high.tscn) and press F6 for the spring puzzle alone. It was room seven in 0.3.0. Existing saves from either earlier version resume in the same room. Players already past Rescue can use the practice scene to try the new ride.

All 22 tests passed on Godot 4.7.2. A keyboard run closed after Rescue, resumed at Three High and carried the exact first recording through The Winder. The Web export also resumed at Three High, cleared the spring and reloaded at The Long Hand. The local universal Mac app passed signature verification.

## Browser and Mac playtest · 15 December 2026

The opening and ending now share the same clock. Press H for up to three clues in every room. An old story save resumes at the named room. The two practice scenes still start directly.

The 21 checks passed on Godot 4.7.2 on macOS. A scripted keyboard run played the nine rooms in a local browser embed, then restarted. A save from before the title screen resumed at The Winder. The Web ZIP puts `index.html` at its root. The local Mac app uses ad hoc signing. See the [build instructions](../README.md#run-checks-and-export).

For a blind playtest, watch where the player first reaches for H and whether they change the upper jump after missing the catch in Rescue.

## Controls · 15 December 2026

Try [Rescue](../scenes/rescue.tscn) with F6. Miss a catch, then press R while holding right. A fall retraces your route until you act. R starts you running immediately. Try a short tap and a full jump from the same spot.

All 21 tests passed after a clean Godot 4.7.2 import on Linux. Scripted keyboard runs cleared the story, Three Bells and Rescue. At full speed, releasing a direction now carries the cat 0.82 pixels instead of 2.18. Reversing direction moves the cat back on the next physics step. The new catch worked across 1,175 of 1,242 scripted takeoff combinations, including 21 that missed before the first frame of the rising echo was included. These are input combinations, not a player success rate.

## Rescue · 15 December 2026

Play the sixth room directly with [Rescue](../scenes/rescue.tscn) and F6. It has a separate save. A missed catch returns you to the balcony. Backspace takes you down to record another jump. Story saves from version 1 resume in the same room, even if you had already climbed past Echo Ladder.

Reloading at Rescue preserved the first helper’s route through the ending. All 42 Rescue captures stayed within the 16-colour palette at 812×375, 1920×1080 and 1366×768.

## Three Bells · 15 December 2026

Open [Three Bells](../scenes/three_bells.tscn) and press F6 to try the redesigned Counterweight, Echo Ladder and Last Chime together. The rooms now record automatically. A gold count leads to a blue handoff. The lift, the jump and the two final switches each have their own rhythm. Progress is separate from the campaign. Press H for a clue, then again for a stronger one. A new player should try the rooms before reading the solutions.

The [fun audit](fun-audit.md) tested the earlier route. In the revised rooms, all three recorded solutions cleared with moving echoes. Replaying the same inputs with the echoes fixed at their final positions cleared zero. This checks those specific routes. A fresh player still needs to judge whether each discovery feels fair.

Both a running jump and a vertical jump worked in the ladder room. Holding a direction through the handoff left the new lap waiting. All 50 frames from the three rooms stayed inside the 16-colour palette. Window checks covered 812×375, 1920×1080 and 1366×768.

## Campaign · 15 December 2026

The 20 px cat, cyan helpers and figure inside the glass share an animation grid. The game saves the first successful helper’s movements, including facing, landings and blinks.

Seven reference poses matched the chosen study exactly in the art pass. The original 49 campaign frames and 88 jump frames used only the 16 tower colours.

## Art workshop

Open [A pair of hands](../tests/runner_study/compare.tscn) in Godot and press F6. Tab changes the cat and both recordings. B switches the light. The workshop shares the campaign renderer and keeps its progress in memory. [See the jump](decisions.md#play-the-same-jump) · [Rebuild the art](pixel-sources.md).

Private playtest. AI-assisted implementation and art are excluded by [GWJ #100](https://itch.io/jam/godot-wild-jam-100).
