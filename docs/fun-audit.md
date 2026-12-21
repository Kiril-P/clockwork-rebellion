# Clockwork Rebellion · Is it fun?

**There’s a great trick hiding in a campaign that mostly lets you park cats.** The first replay has a clear payoff. The strongest moment I found was earning a double jump by riding a jump I had recorded on the previous lap. The game never asks me to discover that. It tells me to leave another cat instead.

My call is to pause polish and test one better puzzle before adding rooms. I’d keep Bell collar, Dusk, the ticking, the ten-second revolution and the last bell. I’d make the hard part deciding **what my past self should do while I’m somewhere else**.

This is a design judgement about [the 15 December build](https://github.com/Kiril-P/clockwork-rebellion/tree/56372a9423c3285b903b5cb1246d54bb7aea692f). Godot experiments establish which solutions work. We still need to see what unfamiliar players discover, enjoy and remember. Spoilers follow.

## The test that changed my mind

I recorded the exact movement and jump inputs from the [seven route tests](../tests/run_tests.gd#L59). All seven routes cleared on replay. Then, on each keep, I replaced the helper’s entire recording with its last position, pose and switch contact. The same inputs cleared **six of seven** rooms. The final story scene was excluded because it plays the stored memory from room one.

Only the lift route broke. In the regular game, I then lowered the lift, sprinted right from the switch, jumped and caught it rising. I reached the exit in 295 simulation steps (4.92 seconds) with zero recordings. A clever shortcut is valuable. The worry is that across seven rooms I found no point where the player had to design a moving route.

| Room | Frozen helpers | What the player learns | What I’d test |
| --- | --- | --- | --- |
| 1 · The first echo | Clears | I can be in two places. | Keep one guided success. Let the moving echo and bright wire explain why the door opens. |
| 2 · The counterweight | Fails | Walking away can help my future self. | Keep the solo speed trick if players find it deliberately. If novices regularly skip the handoff, separate the switch from the boarding side. |
| 3 · A pair of hands | Clears | Two switches take two helpers. | Cut first if the game drags. Otherwise make the first helper a step to reach the second switch, borrowing the strongest part of room seven. |
| 4 · On your shoulders | Clears | A recorded cat is solid. | Introduce the cyan ledge in a safe space. Let a player notice it follows the cat in motion. |
| 5 · The echo ladder | Clears | Stack the same trick twice. | Keep this as the easy version. Try the raised balcony next. |
| 6 · The long hand | Clears | Read the hand and ride it. | Give the clock its own short teaching beat. Make the next attempt quick. |
| 7 · The last chime | Clears | One helper can be both weight and step. | Keep the double duty. Put it at the centre of the climax. A second long wait for a mirrored ride adds little. |
| 8 · The winder | Story | I recognise the cat I left behind. | Let the movement reveal its identity before any text names it. |

[Room layouts](../game/chamber.gd#L31) · [How the lift and solid echoes carry the player](../game/clock_run.gd#L142) · [How each recorded route holds its last sample](../game/recording.gd#L21)

## The one puzzle I’d try first

**Record a jump that falls short. Ride it. Jump again.** In room five, stop near the left edge of the low floor. Jump straight up, land safely and press E. Next lap, board the echo as it arrives, let it lift you and jump left. This works now. At the top, the [automatic prompt](../game/tower_view.gd#L375) still tells you to use E to make a stack.

Increase the climb by **17 native pixels** for the test. I first raised the balcony and door in an isolated simulation. The current rise is 81 px. Two stationary cats and a full jump reach about 95.8 px. One jumping cat and a second jump can reach about 109.6 px. At a 98 px rise the usual two-cat stack failed, and the single moving echo succeeded. Both slots can stay available.

For the actual layout, raise the balcony and door **10 px** and lower the starting floor and spawn **7 px**. Raising the door alone would put its [41 px arch](../game/tower_view.gd#L290) under the HUD. I checked the split in simulation too. It leaves the same takeoff window.

At 60 Hz I recorded a vertical jump near world x=352, then approached from x=480 on the next lap. At the current height, taking off 3–40 ticks after the helper jumped worked. At 98 px, ticks 10–33 worked (24 frames, 0.40 s). That still worked when the first jump had no deliberate wait before it. These windows apply to that particular approach. If people understand the lift but repeatedly miss the leap, widen the landing or give them more time at the apex.

Communicate the goal and the controls. Keep the cyan ledge attached to the moving cat. Save advice for H, from “Where do you need a foothold?” to “Does your foothold have to stay still?” Show the full sequence only on request.

## What should feel hard

**Plan a handoff, then watch it work.** A good final puzzle could give the player two jobs for a single helper. Let the live cat board a stationary echo, then let that same echo walk onto a switch and activate the passing hand under the rider. The second helper holds the exit. A cat parked on the switch from the start should be somewhere the rider cannot reach. First test the handoff with a broad landing. A player who misses should want to change the recording, not keep tapping faster.

**Keep the tick. Cut the dead time.** On the [two hand routes](../tests/run_tests.gd#L174), the cat arrives under the dial at ticks 42 and 12, then jumps at tick 265. That’s 3.72 and 4.22 seconds standing still. Earlier jumps are possible. Even the earliest successful straight, held jumps I found on those lines left 3.17 and 3.77 seconds after arrival. Let the last switch start the hand near the pickup point. After a miss, offer an immediate retry of the approach with both recordings intact. Keep R for the full lap and Backspace for changing the plan.

**Fix the cue before tightening anything.** I tried every takeoff tick from 150 to 399 at the two test positions without lateral correction. Held jumps caught the hand on ticks 232–304 and 238–305. The [jump prompt](../game/tower_view.gd#L398) lasts through tick 325. For roughly a third of a second it can encourage an already-late jump. Show the catch window on the hand itself and account for where the cat is standing.

**Let recognition happen.** The [shadow behind the glass](../game/tower_view.gd#L117) repeats your first route. Give it a recognisable detail, like the beat of your own steps followed by a tiny bell when the switch goes down. In the last room, repeat it in the foreground. Delay [the text that gives the identity away](../game/tower_view.gd#L366). Keep the silence and the impossible tick.

## What other games tell us

- **Turn a discovery into a level.** Arvi Teikari built some *Baba Is You* variants from alternate solutions testers found. Patrick Traynor suggests forcing an interesting alternate route in a separate puzzle. That’s the case for testing the jumping cat immediately after players learn to stand on a resting one. [Teikari interview](https://www.gamedeveloper.com/design/designing-i-baba-is-you-i-s-delightfully-innovative-rule-writing-system) · [Traynor’s design notes](https://cwpat.me/misc/puzzle-level-idea-strategies/)
- **Give a clue without playing the turn.** *A Monster’s Expedition* can show where a log must end up while leaving the moves to the player. *Celeste* widens timing windows to honour intent. We already have jump buffering and edge forgiveness. Apply the same generosity to boarding and leaving a moving helper. [Draknek’s hint design](https://blog.playstation.com/?p=364827) · [Maddy Thorson on forgiveness](https://www.mattmakesgames.com/articles/celeste_and_forgiveness/index.html)
- **Make two actions more interesting together.** Pontoco favoured simple actions that players could chain in *The Last Clockwinder*. One player added a catcher to salvage imperfect throws. Our equivalent is a helper that catches you and then carries you. [John Austin, Pontoco](https://www.gamedeveloper.com/design/interview-how-knitting-inspired-the-clone-based-gameplay-of-i-the-last-clockwinder-i-) · [Player account](https://www.reddit.com/r/PSVR/comments/1he8bdi/comment/m2b8dkm/)
- **Protect work the player has solved.** Players of *Past loop* and *ChronoBots* describe waiting on replays. A *Winterbottom* player disliked rebuilding clones after a missed launch. Keep early recording, held endpoints and cheap retries. These are individual accounts, not estimates of prevalence. [Past loop](https://itch.io/post/13742694) · [ChronoBots](https://itch.io/jam/gmtk-2025/rate/3777889) · [Winterbottom reviews](https://steamcommunity.com/app/40930/reviews/?browsefilter=toprated)
- **Test the story too.** Valve asked players to retell *Portal* after a session. Ask who was inside the clock and what made them think so, before explaining the answer. [Kim Swift and Erik Wolpaw](https://www.gamedeveloper.com/business/still-alive-kim-swift-and-erik-wolpaw-talk-portal)

## The decision before another production pass

After testing the revised layout visually, give five fresh players the first echo, the solid step and the raised balcony. Use a fresh save and explain the controls only. Keep the surprising route out of the invitation. Record what each person tries first, the first time they predict the solution, how many attempts follow that insight, and whether they want another room. Watch whether they experiment or simply wait. Ask “What was the best moment?” before naming the jump.

Use these as small playtest targets, not statistical claims.

- At least three of five discover the moving foothold without a solution hint. If fewer do, teach that a rider travels with an echo in a safe room first.
- Most who identify the right move execute it within three attempts. If they can explain the solution and still miss, tune the landing or timing.
- At least three ask to continue or try another way. If everyone clears it but nobody cares, test the switch-and-ride handoff before producing more levels.

For the jam ambition, *Hold The Lines!* ranked first for fun and 45th for graphics in GWJ #99 with 11 ratings. *Tucked In* won overall with 45 ratings. Those are two examples, not a formula. Itch describes front-page features as staff picks. I’d show the two lives meeting in one short shot. GWJ #100 excludes AI-generated code and assets, so this build is a private playtest. [Jam results](https://itch.io/jam/godot-wild-jam-99/results) · [Player comments](https://itch.io/jam/godot-wild-jam-99/rate/5423021) · [Itch FAQ](https://itch.io/docs/general/faq) · [GWJ #100 rules](https://itch.io/jam/godot-wild-jam-100)
