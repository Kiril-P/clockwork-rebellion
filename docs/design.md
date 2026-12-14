# Clockwork Rebellion

**Break into a clock tower with the selves you left behind.** Every ten seconds a hand sweeps back to twelve. You can spend a lap doing a job for your next self. You can even turn the dial and change when the job happens.

A compact, eerie, browser-first Godot puzzle platformer. The first playtest should take around three minutes. Aim for 12–18 minutes for the complete story. The distinguishing shot is a gold figure riding a clock hand while two cyan copies operate different mechanisms and a fourth silhouette turns the key behind the glass.

## The first thirty seconds

Start on the playable title screen. A little bird outside the window falls upwards through the rain. One interaction starts the audio and drops the title into shadow. No loading corridor or briefing.

- **First lap.** The player can take either stair. A rope hangs at each end. Stepping on the treadle pulls a rope, lights one half of the door and plays the low or high note of a chord. You can see the other rope is too far away to hold both.
- **The cut.** The last two teeth of the dial catch. The mechanism inhales, the hand snaps back and a cyan copy runs your route. Already standing on a working treadle? One press can finish the recording early, with the remaining frames holding that pose.
- **Second lap.** Run the other way. Both ropes move at once and their notes resolve. The lock stays open. Walk through at your own pace. If you follow the echo instead, both feet on the same treadle still light only half the lock.
- **One wrong sound.** After the door opens, a chain moves once more behind the clock. Its shadow tugs the rope in exactly the way the player did. Never make a plot clue necessary to solve a puzzle.

The first visit records the successful helper's exact route, including hesitations and unnecessary jumps. Keep this small, local piece of the save until the ending. It is the payoff.

## What we are testing

The [bell test](bell-test.html) is a short listening and alignment exercise. Use its three tabs to try the rules. The production test uses the same side-view chamber, player speed, door, lamps, sound palette and two staircases in all three versions. Change the constraint, then ask which moment felt clever.

| Trial | What the player does in the room | What could make it fail |
| --- | --- | --- |
| A · Duet | Walk one stair to leave a helper, then take the other. Next, leave a plate to let the counterweight fall. | If everyone just parks a copy and walks, keep A for onboarding. |
| B · Conductor | The stair carriages pass bells at different times. Record one path and move its phase by a tick at a time until both bells ring together. Watch the room answer immediately. | If testers spin until everything goes green, make them reason about a second event on that route. |
| C · Backwards | The two carriages encounter three differently shaped bells in opposing orders. Moving a ring never changes order. Reverse the recording, then line it up. | If the reversed contact feels arbitrary, show the footprints sliding back through the bells as the player turns the crown. |

My starting bet is A to teach, B as the main toy and C as the late surprise. If playtesters enjoy designing routes more than turning the ring, make recording the main puzzle. Keep only the transforms that produce a distinct insight.

## The rules the player can trust

- Twelve beats in ten seconds, 72 BPM. Movement is continuous and forgiving. The machine quantizes bell contacts to the nearest visible tooth. Keep a treadle down for its actual occupied interval. A missed jump should cost one jump.
- Move with A/D or arrows. Jump with Space. Tap E to keep a useful lap early when grounded. R retries the live lap. Hold R with a filling rewind indicator to reset the room. Escape pauses, including audio. Remap inputs, allow a button instead of a hold and keep every action keyboard accessible.
- A clean first recording becomes an echo automatically at the turn. Empty and fallen laps add nothing. A second recording needs an explicit keep. Maximum two. Leave pinned work alone on failure. Show the selected echo's outline and a short footprint trail. Undo the last keep in one action.
- At the start of a new lap the clock waits for movement. You may study the room. In later chambers, Tab pauses for the dial. Cycle the selected echo, turn one tooth with left/right, flip with a single labelled action when available, and return to the start with the new arrangement. Provide an instant rehearsal of the selected moment before committing. Touch and controller controls should mirror those actions if shipped.
- A recording is a memory. Its path, poses and contacts are fixed. It can affect a live machine. A live machine cannot rewrite it. No collision between actors. Only the living player can leave, until the final rescue. Use a single luminous seam to show where a recording loops. Keep phase editing in self-contained recordings, with a clear fade across that seam.
- A latched lock stays open. Missing an event leaves the last near miss visible as two ticks on the dial. A hint on request first points to the relevant pair, then demonstrates the relationship after another request. Slower playback scales the room, visuals and beat together. Never require hearing or fine rhythm.

## Eight rooms, one question each

| Room | New thought | Intended proof of a solve | Change in the tower |
| --- | --- | --- | --- |
| 1 · Two Ropes | Can I be in two places? | Leave one treadle occupied. Take the other stair. | The extra chain sound behind the face. |
| 2 · The Counterweight | What if I need my helper to leave? | Hold the car down to board it. Record walking off the treadle so it rises with you. | A heavy winding chain descends into the floor. |
| 3 · One Tooth Late | Can I fix a good route that happens too soon? | Two interlocked cars pass matching bells on different beats. Move the first recording until their notes meet. | The clock jumps. A silhouette behind it keeps moving smoothly. |
| 4 · The Broken Chord | Can two events line up with one turn? | Pick a staircase whose two strikes have the correct spacing. The short and long stairs differ by one beat. Then shift the whole phrase. | A familiar scarf catches on a gear. |
| 5 · The Empty Step | Can a gap do useful work? | Use two recorded routes to power the bridge but leave one interval with both contacts clear so its brake releases. Cross after it settles. | A light goes out behind each echo when it leaves a plate. |
| 6 · Inside Out | What changes order instead of timing? | Two runs touch circle, diamond and triangle in opposite orders. Reverse one route and align the three strikes. | Only one figure in the glass ignores the reversal. |
| 7 · Behind the Face | Who keeps pulling the chain? | Ride the hand lifted by one echo, release its catch with another. The hand carries you through the dial, behind the scenery. | The camera moves for the first time and shows the other side of room one. |
| 8 · The Winder | Who deserves to get out? | Stand on the opposite treadle. Hold the lock open and reverse your saved first route so the trapped echo walks back out through its starting arch. | The mechanism stops. Both figures turn. In the dark, a single, dry tick. |

Build rooms 1, 3 and 6 as alternative trials before committing the middle. If the run feels long, cut 5 first. Keep 1 and 8 as a physical pair. Establish the initial arch and the reverse symbol early so the ending requires no text or special input.

## The sound of another try

Each puzzle is a tiny musical score. Start on wood tick, felt tock, a faint timber creak and distant rain. Hold tempo steady. At beats eleven and twelve a spring winds up underneath the pulse. At twelve the clock draws breath, then the gold hand catches again. Reserve the high, bright sound for a discovery.

| Event | Listen for | See instead |
| --- | --- | --- |
| Your foot presses a plate | Close mechanical clunk, warm sustained reed | A filled symbol, a brass tube lighting towards a machine |
| Your echo repeats it | The same note an octave away, quieter and muffled | Broken outline, little footprints, a lit matching symbol |
| Two bells nearly meet | Staggered low and high strikes | Two offset impact marks on the rim |
| Pair solved | One resolved chord, then the room's instrument joins the music | A clasp joining the matching marks and a latch falling |
| Winder behind the wall | A dry offbeat tug that ignores the rewind | One chain keeps moving while the hand returns to twelve |
| Last door | Silence for two breaths. One impossible tick | A stopped dial, one tooth shifting alone |

Keep one tick source across all recordings. Put clock, musical beds and effects on separate volume controls. Keep the rim pulse on mute, provide reduction for motion and flashes, and pause on focus loss. Test five minutes on laptop speakers and headphones. If the tick is grating, soften its attack and cut brittle highs before changing tempo. Keep footsteps from stacking with every ghost. Test a new player once with the sound off.

## Prove the game before expanding

1. **Look.** One authored screen from the actual Godot project with the gold character, cyan echo, dial, pair of ropes and half-lit door. Show real side-by-side options at equal size. Use Kiril's approved pick for the playable test.
2. **Feel.** One controller, three test setups. Check input buffering and coyote time, the silence between loops, the early keep, and whether a recording always returns to its marked contacts. Deliver a normal playable build with all three rooms reachable in a few seconds.
3. **Test.** Kiril tries all three, then two fresh testers attempt the best sequence without coaching. Note first spontaneous echo use, time to first door, moments they reset a good recording, voluntary retries and which moment they describe after closing it. No telemetry is required. Ask “What did you think would happen?” after a miss.
4. **Decide.** Target a first independent solve in 30 seconds. If the player understands the plan yet repeatedly misses the input, widen the timing or alter the geometry. If turning blindly is faster than reasoning, add a meaningful route choice. If no one notices the winder at the end, amplify the repeated gesture in room one.
5. **Ship candidate.** Make a complete web build and a desktop fallback. Run through in order from a fresh save and return from a reload before the finale. Replay the opening route after a pause or failed lap. Verify mute, keyboard-only, reduced motion, retry and undo. Check phone landscape 812×375, 1366×768 and 1920×1080.

## Earn the click and the second minute

[Itch describes its front page features as staff picks](https://itch.io/docs/general/faq). Design one authentic, looping gameplay shot that reads muted at thumbnail size. The player runs left, a stuttering hand snaps back, a cyan double breaks away, the player runs right, and the separated bodies pull the same door open. A fourth shadow moves against the rewind. Hold on the split long enough to understand it. Keep the final reveal private.

Proposed hook: **Every ten seconds, you leave someone behind.** A browser play button, controls in one line and a short estimate for a full run. Use a cover and three real gameplay captures following [itch’s quality guidelines](https://itch.io/docs/creators/quality-guidelines). Check if an unfamiliar viewer can tell what they control and what changed after one viewing. The outcome we can measure is whether they ask to play.

## Implementation contract

Use one 600-frame simulation at 60 ticks per second. Advance a tooth every 50 frames. For each echo store local position, facing, animation frame and actual contact events per frame. Run the player's physics once. Read the recording at a wrapped index for retiming or reverse. Avoid integrating a second body against today's changed lift. Reverse the order of contact samples, then derive rising edges afresh. A physical plate held across a seam should not fire twice. Test with a paused preview at frames 0, 49, 50 and 599, and with a recorded hop over a lift that later moves elsewhere.

Keep the kit’s deterministic input replay for end-to-end testing separate from this in-world recording. Complete a room only once. Save the first helper and its room version with the first clear. Reload the exact recording behind the clock. A damaged or older save must still allow the ending with a fallback route. Keep settings, unlocked rooms and that memory locally. No accounts, online services or scoreboards.
