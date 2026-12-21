extends Node

var sim: ClockRun
var failures: Array[String] = []


func _ready() -> void:
	KitTest.begin()
	var cases := {
		"first_echo": first_echo,
		"counterweight": counterweight,
		"two_copies": two_copies,
		"clean_retry": clean_retry,
		"full_revolution": full_revolution,
		"stand_on_echo": stand_on_echo,
		"balance_on_echo": balance_on_echo,
		"echo_ladder": echo_ladder,
		"running_leap": running_leap,
		"parked_ladder": parked_ladder,
		"clock_ride": clock_ride,
		"solo_sprint": solo_sprint,
		"returning_hand": returning_hand,
		"midair_rescue": midair_rescue,
		"rising_catch": rising_catch,
		"three_high": three_high,
		"old_checkpoints": old_checkpoints,
		"practice_save": practice_save,
		"hall_crossing": hall_crossing,
		"return_ferry": return_ferry,
		"undertow": undertow,
		"through_glass": through_glass,
		"crossing": crossing,
		"rescue": rescue,
		"recovery": recovery,
		"tap_jump": tap_jump,
		"air_control": air_control,
		"short_stop": short_stop,
		"timed_relay": timed_relay,
		"late_hand": late_hand,
	}
	for key in KitTest.select(cases.keys()):
		KitTest.started(key)
		var start := Time.get_ticks_usec()
		failures.clear()
		cases[key].call()
		for failure in failures:
			printerr(key, ": ", failure)
		KitTest.finished(key, failures.is_empty(), (Time.get_ticks_usec() - start) / 1000000.0, failures)
	get_tree().quit(KitTest.end())


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append("%s (frame %d, position %s, contacts %d)" % [message, sim.time, sim.pos, sim.powered])


func wait_frames(n: int) -> void:
	for i in n:
		sim.advance(0, false, false)


# Drive the same physics as the live player. Release a little before the
# destination to account for ground friction.
func travel(to_x: float, jump := false, frames := 100) -> void:
	for i in frames:
		if sim.finished:
			return
		var distance := to_x - sim.pos.x
		var axis := signf(distance) if absf(distance) > 9.0 else 0.0
		sim.advance(axis, jump and i == 0, jump)
		if not sim.active:
			return
		if i > 3 and axis == 0 and sim.velocity.x == 0 and sim.floor_index >= 0:
			return


func first_echo() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(152)
	check(sim.door_open, "Switch must power door")
	wait_frames(60)
	check(not sim.door_open and sim.history.size() == 1, "The second bell starts a new lap")
	if sim.history.is_empty():
		return
	var recorded := sim.history[0].feet.duplicate()
	wait_frames(31)
	check(sim.time == 0, "Standstill must not waste a lap")
	travel(487)
	travel(857, true)
	check(sim.finished, "Crossing with the held plate should work")
	check(recorded == sim.history[0].feet, "Rerunning must not modify the helper")


func counterweight() -> void:
	sim = ClockRun.new(Chamber.tower()[2])
	travel(90)
	check(sim.strikes == 1, "The pressure plate should start the bells")
	for i in 60:
		sim.advance(0, false, false)
		check(sim.velocity.y == 0, "Ringing a switch must leave the cat grounded")
	check(sim.history.size() == 1 and not sim.active, "The second bell saves the switch")
	for i in 130:
		sim.advance(1, false, false)
	check(sim.pos.y == sim.room.lift.y, "Holding right boards the lift and stays on it")
	travel(789, true)
	travel(863)
	check(sim.finished, "The rider can jump from the lift to the exit")


func solo_sprint() -> void:
	sim = ClockRun.new(Chamber.tower()[2])
	travel(90)
	wait_frames(28)
	travel(594)
	wait_frames(60)
	check(sim.history.is_empty() and sim.lift_y == sim.room.low_stop, "An empty plate lowers the lift")
	travel(793, true)
	check(not sim.finished and sim.floor_index != 1, "A solo sprint cannot reach the high arch")


func tap_jump() -> void:
	sim = ClockRun.new(Chamber.tower()[2])
	travel(90)
	wait_frames(60)
	for i in 130:
		sim.advance(1, false, false)
	# A complete press and release between two frames is still a jump.
	sim.advance(1, true, false)
	travel(855)
	check(sim.finished, "A short tap from the lift clears the gap")


func air_control() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	var peaks: Array[float] = []
	for held in [0, 5, 12]:
		sim.retry()
		var peak := sim.pos.y
		for i in 30:
			sim.advance(0, i == 0, i < held)
			peak = minf(peak, sim.pos.y)
		peaks.append(peak)
	check(peaks[0] > peaks[1] and peaks[1] > peaks[2], "A short hold must land between tap and full height")
	for i in 8:
		sim.advance(1, false, false)
	var x := sim.pos.x
	sim.advance(-1, false, false)
	check(sim.pos.x < x, "An airborne correction must move the cat back on the first frame")


func short_stop() -> void:
	sim = ClockRun.new(Chamber.tower()[2])
	travel(90)
	travel(245)
	wait_frames(104)
	check(sim.history.is_empty() and sim.strikes == 0, "A passing touch must cancel the count")
	travel(90)
	wait_frames(99)
	check(sim.history.size() == 1, "Returning to the plate should restart the count")
	if sim.history.is_empty():
		return
	var echo := sim.history[0]
	check(0 in echo.switches.slice(echo.switches.find(1)) and echo.switches[-1] == 1,
		"The saved route must release the plate before holding it again")
	travel(395)
	wait_frames(echo.feet.size() + 80 - sim.time)
	check(sim.powered == 1 and sim.lift_y == sim.room.lift.y, "The replay must raise the lift")


func timed_relay() -> void:
	sim = ClockRun.new(Chamber.tower()[4])
	travel(53)
	wait_frames(62)
	check(sim.history.size() == 1, "Save the walk past the plate")
	travel(479)
	travel(843, true)
	check(not sim.finished and not sim.door_open, "A quick pass closes the arch too early")
	sim.undo()
	travel(242)
	wait_frames(92)
	check(sim.door_open and sim.history.is_empty(), "A wired plate by itself cannot record")
	travel(52)
	wait_frames(65)
	travel(479)
	travel(843, true)
	check(sim.finished, "The recorded pause must keep the door open through the crossing")

	# Doubling back is another solution. Pass over the plate just in time.
	sim = ClockRun.new(sim.room)
	travel(493)
	travel(205)
	travel(270)
	travel(48)
	wait_frames(60)
	travel(479)
	travel(843, true)
	check(sim.finished, "A later passing contact can also open the arch")


func late_hand() -> void:
	sim = ClockRun.new(Chamber.tower()[12])
	travel(833)
	wait_frames(60)
	travel(480)
	wait_frames(200 - sim.time)
	sim.retry()
	check(sim.history.size() == 1, "Keep the work that powered the hand on retry")
	travel(480)
	wait_frames(150 - sim.time)
	travel(480, true)
	check(sim.floor_index == sim.room.stone.size(), "A jump on the third tick must catch the hand")


func two_copies() -> void:
	sim = ClockRun.new(Chamber.tower()[3])
	travel(168)
	wait_frames(60)
	travel(401, true)
	check(sim.floor_index == 1, "Must land on middle ledge")
	travel(156, true)
	check(sim.powered == 3, "Both switches must be reachable")
	wait_frames(60)
	travel(478)
	travel(812, true)
	travel(860)
	check(sim.finished and sim.history.size() == 2, "Two recordings must open the final door")


func stand_on_echo() -> void:
	sim = ClockRun.new(Chamber.tower()[1])
	travel(539)
	wait_frames(60)
	travel(397)
	travel(538, true)
	check(sim.floor_index == 2, "Must land on the recording")
	travel(706, true)
	travel(912)
	check(sim.finished, "Bounce from the echo to the high floor")


func balance_on_echo() -> void:
	sim = ClockRun.new(Chamber.tower()[1])
	travel(509)
	wait_frames(60)
	# A held run may land before the helper stops, or right at its front paw.
	# In either case the rider should have time to plan the next jump.
	for takeoff in [10, 40]:
		sim.retry()
		for tick in 126:
			sim.advance(1, tick == takeoff, false)
		check(sim.floor_index == 2, "A continuous run should balance on the echo")
		for tick in 90:
			sim.advance(1, tick == 0, false)
		check(sim.finished, "Keep enough room to tap jump from the front of the echo")

	sim.retry()
	for tick in 126:
		sim.advance(1, tick == 25, false)
	wait_frames(3)
	for tick in 9:
		sim.advance(1, false, false)
	check(sim.floor_index == -1, "A fresh direction must let the rider walk off")

	sim.undo()
	travel(935, false, 180)
	check(sim.history.size() == 1, "Holding right through both bells must work")
	for tick in 220:
		sim.advance(1, tick in [24, 117], false)
	check(sim.finished, "The whole first ride should work with right and two taps")


func echo_ladder() -> void:
	sim = ClockRun.new(Chamber.tower(true)[1])
	travel(352)
	wait_frames(34)
	var launch := sim.time
	travel(352, true)
	check(sim.history.size() == 1, "Catch the jump at the apex")
	travel(482)
	travel(352, true)
	check(sim.floor_index == 2, "Land on the helper before its jump")
	wait_frames(launch + 19 - sim.time)
	travel(166, true)
	travel(94)
	check(sim.finished and sim.history.size() == 1, "Leap from a rising echo")


func running_leap() -> void:
	sim = ClockRun.new(Chamber.tower(true)[1])
	for i in 156:
		sim.advance(-1, i == 86, i >= 86)
		if not sim.active:
			break
	check(sim.history.size() == 1, "The bell must catch a running jump before the fall")
	wait_frames(60)
	for i in 156:
		sim.advance(-1, i == 41, i >= 41)
	check(sim.floor_index == 2, "Stay aboard when the echo stops, even with left held")
	travel(103, true)
	check(sim.finished, "The running leap must be a usable solution")


func parked_ladder() -> void:
	sim = ClockRun.new(Chamber.tower()[6])
	travel(352)
	wait_frames(180)
	check(sim.history.is_empty(), "A stationary cat cannot trigger the jump bell")
	sim.retry()
	for i in 78:
		sim.advance(-1, i == 48, i >= 48)
	check(sim.history.is_empty() and sim.strikes == 0, "Crossing the marks midair cannot ring both bells")


func clock_ride() -> void:
	sim = ClockRun.new(Chamber.tower()[12])
	travel(833)
	wait_frames(60)
	travel(495)
	wait_frames(115 - sim.time)
	travel(495, true)
	check(sim.floor_index == 2, "Stand on the hand below the dial")
	wait_frames(289 - sim.time)
	travel(181, true)
	travel(105)
	check(sim.finished, "Reach the west door from the hand")


func returning_hand() -> void:
	sim = ClockRun.new(Chamber.tower(true)[2])
	travel(123, false, 150)
	check(sim.history.size() == 1 and not sim.active, "The low switch answers on the first strike")
	travel(123, false, 150)
	wait_frames(60)
	check(sim.history.size() == 1 and sim.strikes == 0, "A held switch cannot claim the second echo")
	travel(123, true)
	check(sim.floor_index == 3, "The lower helper must also support a climber")
	travel(78, true)
	check(sim.contacts == 2, "Reach the second contact")
	wait_frames(60)
	for i in 54:
		sim.advance(-1, i == 10, i >= 10)
	check(sim.floor_index in [3, 4], "Following a running echo should keep you aboard")
	travel(595, true)
	check(sim.floor_index == 5 and not sim.door_open, "Board the hand before both switches light")
	wait_frames(342 - sim.time)
	check(sim.floor_index == 5 and sim.door_open, "Both helpers must lift the rider")
	travel(811, true)
	travel(855)
	check(sim.finished, "Reach the east door")


func midair_rescue() -> void:
	sim = ClockRun.new(Chamber.tower()[7])
	for i in 96:
		sim.advance(1, i == 64, i >= 64)
		if not sim.active:
			break
	check(sim.history.size() == 1 and sim.pos == sim.room.start, "The bell must bring the cat upstairs")
	var cues: Array[String] = []
	sim.cue.connect(func(key: String) -> void: cues.append(key))
	for i in 80:
		sim.advance(1, false, false)
		if not sim.active:
			break
	check(not sim.active and sim.history.size() == 1, "Walking off must retry with the lower echo intact")
	check(
		cues.count("fall") == 1 and not cues.has("rewind") and not cues.has("land"),
		"A miss should have one distinct cue"
	)
	for i in 80:
		sim.advance(1, i == 24, i >= 24)
	check(sim.floor_index == sim.room.stone.size(), "The rising echo must catch the falling cat")
	var height := sim.pos.y
	for i in 32:
		sim.advance(1, false, false)
	check(sim.pos.y < height, "The catch must lift the rider")
	travel(854, true)
	check(sim.finished, "The rider must reach the far door")
	sim.undo()
	check(sim.pos.y == sim.room.bell_zone.position.y, "Undo returns to the recording lane")


func rising_catch() -> void:
	sim = ClockRun.new(Chamber.rescue_ride())
	# A late lower jump and a tapped upper jump cross on the very
	# first frame of the echo's ascent.
	for i in 110:
		sim.advance(1, i == 76, i >= 76)
		if not sim.active:
			break
	for i in 78:
		sim.advance(1, i == 24, false)
	check(sim.floor_index == sim.room.stone.size(), "Catch the rider as the echo leaves the runway")


func three_high() -> void:
	sim = ClockRun.new(Chamber.tower()[9])
	for i in 115:
		sim.advance(1, i == 72, false)
		if not sim.active:
			break
	check(sim.history.size() == 1 and not sim.door_open, "A short running jump winds the spring")
	for i in 90:
		sim.advance(0, i == 0 or i == 78, false)
		if not sim.active:
			break
	check(not sim.active and sim.history.size() == 1, "Stepping off mid-rise loses only the rider")

	sim.advance(0, true, false)
	wait_frames(110)
	check(sim.history.size() == 2 and sim.pos == sim.room.start, "The echo must carry the middle cat")
	var cues: Array[String] = []
	sim.cue.connect(func(key: String) -> void: cues.append(key))
	for i in 90:
		sim.advance(1, false, false)
		if not sim.active:
			break
	check(not sim.active and not cues.has("open"), "Two riders alone cannot open the door")
	check(sim.history.size() == 2 and sim.pos == sim.room.start, "A miss keeps both helpers")

	for i in 115:
		sim.advance(1, i == 20, false)
		if i == 68:
			check(sim.floor_index == 4 and not sim.door_open, "Three riders must still reach the pad")
	check(sim.door_open and cues.count("open") == 1, "The full stack fires the spring once")
	check(sim.pos.y < sim.room.exit.y, "Both cats carry the rider above the far ledge")
	travel(843, true)
	check(sim.finished, "The player can leave the moving stack and reach the arch")
	sim.retry()
	check(not sim.door_open and sim.history.size() == 2, "Retry resets the spring but keeps the ride")
	sim.undo()
	check(sim.history.size() == 1 and sim.floor_index == 1, "Undo brings the middle rider back")


func return_ferry() -> void:
	sim = ClockRun.new(Chamber.tower()[14])
	travel(60)
	wait_frames(60)
	for lap in 2:
		travel(415, true)
		check(sim.floor_index == 3, "Catch the outward ferry")
		wait_frames(126 - sim.time)
		travel(744, true)
		if lap == 0:
			check(sim.history.size() == 2, "Keep the ferry driver and the far switch")
	check(sim.door_open, "Both cats should hold the door")
	travel(744, true)
	check(sim.riding_stack(), "Board the far cat when the ferry arrives again")
	travel(534, true)
	travel(462)
	check(sim.finished, "Leap back to the middle door")


func undertow() -> void:
	for solo in [false, true]:
		sim = ClockRun.new(Chamber.tower()[16])
		travel(159)
		wait_frames(85)
		check(sim.history.is_empty() and sim.lift_x == sim.room.ferry_stop, "The plate calls the ferry")
		if solo:
			# Chase the departing platform without braking at the edge.
			for tick in 74:
				sim.advance(1, tick == 31, true)
		else:
			travel(42)
			wait_frames(60)
			travel(267)
			travel(424, true)
		wait_frames(175)
		check(sim.floor_index == 2, "Ride the ferry back out")
		travel(846, true)
		travel(858)
		check(sim.finished and sim.history.size() == int(not solo), "Both ferry routes reach the door")


func through_glass() -> void:
	for ride in [false, true]:
		sim = ClockRun.new(Chamber.tower()[18])
		if ride:
			travel(473)
			wait_frames(34)
		travel(198)
		check(not sim.door_open, "The reflection has no weight before the bell")
		wait_frames(60)
		if ride:
			travel(490, true)
			wait_frames(95)
		else:
			travel(470)
			travel(745, true)
			travel(762, true)
		check(sim.door_open and sim.riding_stack(), "Board in midair or use the reflection as a step")
		travel(873, true)
		check(sim.finished, "A mirrored cat stands on the far plate and opens the arch")


func crossing() -> void:
	sim = ClockRun.new(Chamber.tower()[21])
	travel(168)
	wait_frames(60)
	check(sim.pos.x > 755 and sim.pos.y == 465, "Meet the reversed fall across the glass")
	sim.advance(0, true, true)
	check(sim.powered == 0, "A reflection cannot ring the distant switch again")
	wait_frames(171)
	check(sim.riding_stack() and sim.pos.y < 170, "Ride the reflection back to the balcony")
	travel(165, true)
	travel(105)
	check(sim.finished, "Jump off the rising reflection and reach the door")
	sim.undo()
	check(sim.pos == sim.room.start and not sim.door_open, "Unwind both transformations on undo")


func hall_crossing() -> void:
	var hall := HallRun.new(0)
	sim = hall
	for i in 36:
		hall.walk(1, false)
	for i in 45:
		hall.walk(0, false)
	check(hall.on_hand(), "Walk onto the hand and ride it past six o'clock")
	var halfway := hall.pos
	for i in 69:
		hall.walk(0, false)
	check(hall.pos.x > halfway.x and hall.pos.y < halfway.y, "Follow the climb without steering")
	for i in 28:
		hall.walk(1, false)
	check(hall.door_at_feet() == 5, "Walk off at the opposite arch without a timed jump")
	hall.drop = true
	for i in 36:
		hall.walk(0, false)
	check(hall.floor_index == 0, "Drop from the high stair to the floor")


func practice_save() -> void:
	var tower := Chamber.tower()
	var directory := "user://practice-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	var path := directory.path_join("tower-v1.sav")
	var before := Keepsake.new()
	before.first = Keepsake._recover({}, tower[0])
	before.next_room = 2
	before.keys.bind(TowerKeys.Action.JUMP, KEY_A)
	before.write_to(path, tower)

	var game := preload("res://game/main.gd").new()
	var original_root := Kit.user_root
	Kit.user_root = directory
	add_child(game)
	Kit.user_root = original_root
	# Simulate the trip in one frame without scheduling a roomful of sounds.
	game.sound.stop_all()
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(260, 161)
	motion.relative = Vector2(1, 0)
	game._unhandled_input(motion)
	press(game, KEY_ENTER)
	sim = game.run
	check(not game.view.opening and not game.view.stopped, "Hovering over Options cannot steal Play")
	travel(90)
	wait_frames(100)
	travel(395)
	var story := sim
	var at := sim.time
	press(game, KEY_H)
	for frame in 30:
		game._physics_process(ClockRun.DT)
	check(sim.time == at, "Reading a clue cannot spend the remaining lap")
	press(game, KEY_D)
	check(game.view.hint_level == 0, "A movement key dismisses the clue immediately")
	press(game, KEY_TAB)
	var hall := game.menu.hall
	var lower := hall.pos
	press(game, KEY_A)
	for frame in 7:
		game._physics_process(ClockRun.DT)
	press(game, KEY_ENTER)
	check(game.menu.hall == hall and hall.pos.y < lower.y and hall.door_at_feet() == -1,
		"The remapped jump leaves the door and Enter in midair cannot pick it")
	press(game, KEY_A)
	for frame in 16:
		hall.walk(-1, false)
	check(hall.pos.y < HallRun.DOORS[0].y * HallRun.GRID, "A quick second tap launches the cat over the high stair")
	press(game, KEY_A)
	for frame in 32:
		game._physics_process(ClockRun.DT)
	check(hall.door_at_feet() == 0 and story.time == at, "A third tap cannot postpone landing at the first arch")
	press(game, KEY_ENTER)
	game.sound.stop_all()
	sim = game.run
	check(sim.room.title == "The first echo", "Visit an earlier door")
	travel(152)
	wait_frames(60)
	travel(487)
	travel(857, true)
	check(sim.finished, "Solve the practice room")
	for frame in 50:
		game._physics_process(ClockRun.DT)
	press(game, KEY_ESCAPE)
	check(game.run == story and story.time == at and story.history.size() == 1, "Resume inside the lap")
	var after := Keepsake.new()
	after.load_from(path, tower)
	check(after.next_room == 2 and after.first != null, "Keep the story checkpoint")
	if after.first:
		check(after.first.feet == before.first.feet, "Practice cannot replace the winder")
	check(after.cleared.has("The first echo"), "Stamp the practice door")
	check(after.keys.codes[0] == KEY_SPACE and after.keys.codes[2] == KEY_A, "Preserve the key swap")
	game.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(directory)


func press(game: Node, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_key_input(event)


func old_checkpoints() -> void:
	var tower := Chamber.tower()
	sim = ClockRun.new(tower[0])
	var path := "user://old-tower-%d.sav" % OS.get_process_id()
	var titles := ["The echo ladder", "The long hand", "The last chime", "The winder"]
	for version in [1, 2, 3]:
		if version == 2:
			titles.insert(1, "Rescue")
		elif version == 3:
			titles.insert(2, "Three high")
		for i in titles.size():
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_var({"version": version, "room": i + 4, "quiet": true})
			file.close()
			var restored := Keepsake.new()
			restored.load_from(path, tower)
			check(tower[restored.next_room].title == titles[i] and restored.quiet, "Resume " + titles[i])
	DirAccess.remove_absolute(path)


func rescue() -> void:
	var tower := Chamber.tower()
	sim = ClockRun.new(tower[0])
	travel(315, true)
	# Include a landing and a blink. Losing either pose must not replace the first route.
	wait_frames(180 - sim.time)
	for i in 120:
		sim.advance(-1, false, false)
		if not sim.active:
			break
	check(sim.history.size() == 1, "Holding left to the wall must keep the bells ringing")
	if sim.history.is_empty():
		return
	check(sim.history[0].feet[-1].x == ClockRun.LEFT_LIMIT, "Remember the full walk to the wall")
	travel(487)
	wait_frames(180 - sim.time)
	travel(857, true)
	var before := Keepsake.new()
	before.first = sim.first_helper()
	before.next_room = tower.size() - 1
	var path := "user://test-winder-%d.sav" % OS.get_process_id()
	before.write_to(path)
	var after := Keepsake.new()
	after.load_from(path, tower)
	DirAccess.remove_absolute(path)
	check(tower[after.next_room].rescue and after.first != null, "Reload the last room")
	check(
		after.first.feet == before.first.feet and after.first.frames == before.first.frames,
		"Keep footsteps and poses"
	)
	sim = ClockRun.new(tower[after.next_room], after.first)
	travel(716)
	wait_frames(360)
	check(sim.freed and sim.door_open, "Hold the door for the first recording")
	travel(424, true)
	travel(365)
	check(sim.finished, "Follow the released echo")


func recovery() -> void:
	var tower := Chamber.tower()
	var broken := {"feet": PackedVector2Array([Vector2(7, 8)]), "poses": PackedInt32Array([0])}
	var saved := Keepsake._recover(broken, tower[0])
	sim = ClockRun.new(tower[-1], saved)
	travel(716)
	wait_frames(680)
	check(sim.freed and sim.door_open, "Fallback route must work beyond one revolution")
	travel(427, true)
	travel(365)
	check(sim.finished, "Damaged recording must not trap the player")


func clean_retry() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(468)
	sim.retry()
	check(sim.history.is_empty(), "An empty route must not use a slot")
	travel(152)
	wait_frames(60)
	sim.retry()
	check(sim.history.size() == 1 and not sim.active, "Retry preserves a recorded route")
	sim = ClockRun.new(Chamber.tower()[4])
	travel(60)
	wait_frames(60)
	travel(565)
	wait_frames(40)
	check(sim.history.size() == 1 and not sim.active, "A fall also preserves a recorded route")
	sim.undo()
	check(sim.history.is_empty() and not sim.door_open, "Undo must remove the pressure")


func full_revolution() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(420)
	wait_frames(Recording.LENGTH - sim.time)
	check(sim.time == 600 and sim.history.is_empty(), "An unclaimed lap lasts one revolution")
	wait_frames(1)
	check(not sim.active and sim.history.is_empty(), "Running out of time must not invent an echo")
	travel(152)
	wait_frames(60)
	travel(432)
	wait_frames(100)
	check(sim.door_open, "The bells should work normally on the next lap")
