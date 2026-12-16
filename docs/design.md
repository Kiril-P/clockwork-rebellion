# Clockwork Rebellion · The playable route

Walking or jumping starts a ten-second lap. A plate or a strip of gold starts a sequence of bells. The clock marks each note in gold. The final toll saves the route automatically. The cat returns to the start, and a dotted mint trail shows the actual playback, including any reversal or reflection. A dashed bar marks a future foothold. A solid one can carry you now. Release the old key and move or jump to begin. The pendulum keeps ticking at 72 BPM while the lap waits for input.

[Three Bells](../scenes/three_bells.tscn) plays rooms 3, 7 and 23 in sequence. The short run saves separately, remembers the first trip to the switch and ends on the fourth bell. The full campaign resolves the mystery.

[Rescue](../scenes/rescue.tscn) and [Three High](../scenes/three_high.tscn) let you practice rooms 8 and 10 with separate saves. Press Space after the ending to try another route.

**Spoilers for all 24 rooms.**

## The Gatehouse

| Room | Discovery |
| --- | --- |
| 1. The first echo | Stand on the left switch for two bells. While the recording runs left, Bell collar can jump right. |
| 2. On your shoulders | A cyan line marks a solid echo. Wait between the gold marks for two bells, land on the blue line and jump again. |
| 3. The counterweight | Stand on the left switch. On the second toll, the lift hits the floor and kicks the cat off the switch. The third catches it in the air. Board the lift as the echo lowers it. Its jump releases the lift. |
| 4. A pair of hands | Hold each switch for two bells. Take the middle step to the upper switch. |
| 5. The relay | Record one cat on each switch. From the middle, jump left onto the first cat. Leap again to the arch. |
| 6. Step by step | Use the low cat as a stair to the middle switch. The second recording repeats that climb. Follow it up, then use its back as the last missing step. |

## The Belfry

| Room | Discovery |
| --- | --- |
| 7. The echo ladder | Jump from the gold marks. The first bell sounds on takeoff and the second catches the cat at the top. Jump onto the moving echo before it rises. Hold left to stay aboard, then leap left again. |
| 8. Rescue | Run right on the lower ledge and jump from the gold strip. The bells put you on the balcony. Jump right from the edge. Your echo becomes solid as it rises. Ride it, then jump again to reach the door. |
| 9. Long jump | Keep running as you jump from the gold strip. On the next lap, catch the cat before it leaves the ledge. Jump off its back over the gap. |
| 10. Three high | Run right and jump from the gold spring. On the next lap, release right and jump straight up. The runner catches you. Ride it through takeoff to record the second echo. From the balcony, run and jump onto the higher cat. The spring fires when all three reach it together. At the high note, jump right. |
| 11. Leapfrog | Record a jump on the lower strip. Ride it to the middle ledge and make another running jump from gold. On the last lap, transfer from the rising cat to the runner on the second ledge. |
| 12. Backwards bell | Walk off the left edge onto the low switch. Your fall runs backwards. Jump straight up when the bell hands control back, then ride up and jump right. |

## The Orrery

| Room | Discovery |
| --- | --- |
| 13. The long hand | Stay on the right switch until the second bell. Stand below the dial, jump as the hand descends, ride it up the left side and jump to the door. |
| 14. Night ferry | The left switch sends the ferry out. Let the recording run to it while you jump aboard. Leap off the moving stone to the right. |
| 15. Two strokes | Take the ferry across to the second switch. Repeat the trip, jump onto the cat that made the crossing and leap left to the high middle door. |
| 16. The escapement | The hand turns the other way. Record a running jump on gold. Ride it up, jump onto the hand under the dial and take it to the right. |
| 17. Undertow | The switch calls the ferry in, then the second bell kicks the cat off it. On replay, meet the incoming ferry and let the release send you across. |
| 18. High tide | Leave a cat on each switch. Hop onto the right cat and jump from it to the rising hand. Ride to three o’clock and jump right. |

## The Glassworks

| Room | Discovery |
| --- | --- |
| 19. Through glass | Stand on gold. The clock reflects the recording across the room, leaving a foothold over the gap. Jump onto it from the edge. |
| 20. Countermarch | Run and jump right from gold. The reflected cat runs left. Follow it left, board before the jump, then leap off towards the door. |
| 21. Second wind | Jump from the left ledge to the lower switch on the right. Board the backwards recording and jump right at the top of its arc. |
| 22. The crossing | Drop left onto the switch. Your recording plays backwards on the opposite side. Jump straight up to ride it to the high ledge and leap left to the door. |
| 23. The last chime | The lower switch takes one toll. Climb that cat and wait for two tolls at the upper switch. On lap three, jump onto a running cat and leap to the waiting clock hand. When both switches light up, it swings up to the exit. |
| 24. The winder | The first helper has been winding the clock. Hold the opposite switch to pull its original route backwards. When it reaches the arch, the mechanism stops. Follow it. |

## What survives a rewind

- Store the position, signed pose and switch contacts at every step. Replaying a memory reads these samples directly so a changed lift cannot alter the recorded path. The last pose holds at the end of the run. A cat caught at the top of a jump stays in the air. In Three High, the loaded spring moves both recorded paths by the same amount, so the two footholds stay aligned. Retry clears the spring stroke and reuses the original recordings.
- Leaving a plate or marked ledge too soon cancels the count. Once the tower catches a jumping cat, the next lap can use it as a moving platform. A fall, the end of an unfinished ten-second lap or R retries with the existing echoes. Backspace removes the newest echo. R also keeps every echo from pause. Choose Restart room to clear them all.
- Keep holding the direction that landed you on an echo and the cat balances at the front of the foothold. Jump or steer again to leave. Three High centres the riders over the spring.
- After a fall or timeout, the view briefly replays the failed route backwards while the next lap waits at its start. The first movement or jump interrupts the rewind. R and Backspace skip the rewind. A bell, fall or undo waits for a fresh press. R with a direction held starts moving on the next physics step.
- A story door saves the next room by name. Practice stamps a door without moving the checkpoint. While the game stays open, returning from practice resumes the exact story lap. The figure inside the glass repeats the first helper’s route up to its last switch contact before the crossing. Save it locally with the next room. A missing or malformed memory has a playable substitute.
- Reversing the last route depends on the player staying on the switch. Letting go pauses the rescue. At the end the music and machinery stop. After you follow the echo through the door, one tick breaks the silence on the empty title screen.

## Playtest questions

Give a fresh player the controls and let them try Three Bells before showing a solution. After a miss, watch for a change to the recording. Repeating the same inputs with slightly different timing can mean they see the solution but struggle to execute it.

- Do players connect the bounce on the second strike with the lift rising under them on the next lap?
- Can they predict what the tower will do when they jump from the gold marks?
- Can the player explain why the same cat is useful on its way to a switch and once it gets there?

In Rescue, watch where the player looks on the balcony. Do they expect the cat below to catch them? After a miss, can they tell when to change the upper jump and when to record a new lower jump?

Note which clue, if any, unlocked each room. Ask which moment they would show another player. In the full story, wait for the player to name the figure behind the glass.
