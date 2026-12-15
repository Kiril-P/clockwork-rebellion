# Clockwork Rebellion · The playable route

Every ten seconds you can leave a cat behind. The player runs, jumps and records right in the room. One revolution lasts 600 physics frames, with twelve audible beats at 72 BPM. Walking or jumping starts the hand. Waiting at the beginning costs nothing.

[Three Bells](../scenes/three_bells.tscn) plays rooms 2, 5 and 7 in sequence. The short run saves separately, remembers the first trip to the switch and ends on the fourth bell. The full campaign resolves the mystery.

**Spoilers for all eight rooms.**

| Room | Discovery |
| --- | --- |
| The first echo | Stand on the left switch and press E. While the recording runs left, Bell collar can jump right. |
| The counterweight | A replay can release something. Lower the lift, step off and keep that route. Start the echo and board the lift as it comes down. |
| A pair of hands | Use the middle step to reach the upper switch. Leave one echo on each switch. |
| On your shoulders | A cyan line marks a solid echo. Leave one near the right edge, land on the line above its ears and jump again. |
| The echo ladder | Record a jump near the left edge. Land and press E, or fall and press E before moving. Jump onto the echo as it approaches. Let its jump carry you up and leap left. Two stationary cats fall short. |
| The long hand | Leave the switch powered. Stand below the dial, jump as the hand descends, ride it up the left side and jump to the door. |
| The last chime | Record the run to the low switch. Climb that cat to record the high switch. On lap three, jump onto a running cat and leap to the waiting clock hand. When both switches light up, it swings up to the exit. |
| The winder | The first helper has been winding the clock. Hold the opposite switch to pull its original route backwards. When it reaches the arch, the mechanism stops. Follow it. |

## What survives a rewind

- Store the position, signed pose and switch contacts at every step. Replaying a memory reads these samples directly so a changed lift cannot alter the recorded path. The last sample holds after an early keep.
- A valid first lap can become an echo at the bell. Later recordings require E. A fall or R retries the current lap with the existing echoes. In the two rooms with solid echoes and no switches, a missed jump remains available until the first movement of the next lap. Keeping it replays the fall too. Backspace removes the newest echo. Esc then R clears the room.
- Only a door crossing saves progress. The figure inside the glass repeats the first helper’s route up to its last switch contact before the crossing. Save it locally with the next room. A missing or malformed memory has a playable substitute.
- Reversing the last route depends on the player staying on the switch. Letting go pauses the rescue. At the end the music and machinery stop. After two seconds, one tick breaks the silence.

## Playtest questions

Give a fresh player the controls and let them try Three Bells before showing a solution. After a miss, watch for a change to the recording. Repeating the same inputs with slightly different timing can mean they see the solution but struggle to execute it.

- Does leaving the switch make the player look over at the lift?
- When E offers to keep a fall, does the player see how the missed jump could help?
- Can the player explain why the same cat is useful on its way to a switch and once it gets there?

Note which clue, if any, unlocked each room. Ask which moment they would show another player. In the full story, wait for the player to name the figure behind the glass.
