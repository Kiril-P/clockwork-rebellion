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
		"echo_ladder": echo_ladder,
		"clock_ride": clock_ride,
		"returning_hand": returning_hand,
		"rescue": rescue,
		"recovery": recovery,
		"tap_jump": tap_jump,
		"short_stop": short_stop,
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
		if i > 3 and axis == 0 and sim.velocity.x == 0 and sim.floor_index >= 0:
			return


func first_echo() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(152)
	check(sim.door_open, "Switch must power door")
	var recorded := sim.recording.feet.duplicate()
	sim.rewind(true)
	check(not sim.door_open and sim.history.size() == 1, "Rewind restores closed door")
	wait_frames(31)
	check(sim.time == 0, "Standstill must not waste a lap")
	travel(487)
	travel(857, true)
	check(sim.finished, "Crossing with the held plate should work")
	check(recorded == sim.history[0].feet, "Rerunning must not modify the helper")


func counterweight() -> void:
	sim = ClockRun.new(Chamber.tower()[1])
	travel(128)
	wait_frames(100)
	check(sim.lift_y == 446, "Lift must reach the ground")
	travel(254)
	sim.rewind(true)
	sim.advance(1, false, false)
	wait_frames(41)
	travel(464, true)
	check(sim.floor_index == sim.room.stone.size(), "Must board the lowered lift")
	wait_frames(162)
	check(sim.pos.y == sim.room.lift.y, "Rider must be carried up by the released lift")
	travel(720, true)
	travel(863)
	check(sim.finished, "Counterweight exit must be reachable")


func tap_jump() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(152)
	sim.rewind(true)
	travel(492)
	# A complete press and release between two frames is still a jump.
	sim.advance(1, true, false)
	travel(855)
	check(sim.finished, "A tap from the edge must clear the opening gap")


func short_stop() -> void:
	sim = ClockRun.new(Chamber.tower()[1])
	travel(128)
	travel(245)
	check(not sim.keep_blocker().is_empty(), "A passing touch cannot lower the lift in time")
	sim.rewind(true)
	check(sim.history.is_empty(), "Do not spend a slot on a lift that cannot be reached")
	travel(128)
	wait_frames(55)
	check(not sim.keep_blocker().is_empty(), "The recorded lift must come back up")
	travel(224)
	check(sim.keep_blocker().is_empty(), "Holding to the bottom then releasing should suffice")


func late_hand() -> void:
	sim = ClockRun.new(Chamber.tower()[5])
	travel(833)
	sim.rewind(true)
	travel(480)
	wait_frames(350 - sim.time)
	sim.rewind(false)
	check(sim.history.size() == 1, "Keep the work that powered the hand on retry")
	travel(480)
	wait_frames(300 - sim.time)
	travel(480, true)
	check(sim.floor_index == sim.room.stone.size(), "A jump on the sixth tick must catch the hand")


func two_copies() -> void:
	sim = ClockRun.new(Chamber.tower()[2])
	travel(168)
	sim.rewind(true)
	travel(401, true)
	check(sim.floor_index == 1, "Must land on middle ledge")
	travel(156, true)
	check(sim.powered == 3, "Both switches must be reachable")
	sim.rewind(true)
	travel(478)
	travel(812, true)
	travel(860)
	check(sim.finished and sim.history.size() == 2, "Two recordings must open the final door")


func stand_on_echo() -> void:
	sim = ClockRun.new(Chamber.tower()[3])
	travel(539)
	sim.rewind(true)
	travel(397)
	travel(538, true)
	check(sim.floor_index == 2, "Must land on the recording")
	travel(706, true)
	travel(888)
	check(sim.finished, "Bounce from the echo to the high floor")


func echo_ladder() -> void:
	sim = ClockRun.new(Chamber.tower()[4])
	travel(352)
	sim.rewind(true)
	travel(482)
	travel(352, true)
	sim.rewind(true)
	travel(480)
	travel(352, true)
	travel(352, true)
	check(sim.pos.y == 284, "Stack the two recordings")
	travel(166, true)
	travel(94)
	check(sim.finished, "A stack should reach the door")


func clock_ride() -> void:
	sim = ClockRun.new(Chamber.tower()[5])
	travel(833)
	sim.rewind(true)
	travel(495)
	wait_frames(265 - sim.time)
	travel(495, true)
	check(sim.floor_index == 2, "Stand on the hand below the dial")
	wait_frames(439 - sim.time)
	travel(181, true)
	travel(105)
	check(sim.finished, "Reach the west door from the hand")


func returning_hand() -> void:
	sim = ClockRun.new(Chamber.tower()[6])
	travel(153)
	sim.rewind(true)
	travel(153)
	travel(153, true)
	check(sim.floor_index == 3, "The lower helper must also support a climber")
	travel(112, true)
	check(sim.contacts == 2, "Reach the second contact")
	sim.rewind(true)
	travel(462)
	wait_frames(265 - sim.time)
	travel(462, true)
	check(sim.floor_index == 5, "Catch the backwards hand")
	wait_frames(440 - sim.time)
	travel(798, true)
	travel(859)
	check(sim.finished, "Reach the east door")


func rescue() -> void:
	var tower := Chamber.tower()
	sim = ClockRun.new(tower[0])
	travel(152, true)
	# Include a landing and a blink. Losing either pose must not replace the first route.
	wait_frames(180 - sim.time)
	sim.rewind(true)
	travel(487)
	wait_frames(180 - sim.time)
	travel(857, true)
	var before := Keepsake.new()
	before.first = sim.first_helper()
	before.next_room = 7
	var path := "user://test-winder-%d.sav" % OS.get_process_id()
	before.write_to(path)
	var after := Keepsake.new()
	after.load_from(path, tower)
	DirAccess.remove_absolute(path)
	check(after.next_room == 7 and after.first != null, "Reload the last room")
	check(
		after.first.feet == before.first.feet and after.first.frames == before.first.frames,
		"Keep footsteps and poses"
	)
	sim = ClockRun.new(tower[7], after.first)
	travel(716)
	wait_frames(240)
	check(sim.freed and sim.door_open, "Hold the door for the first recording")
	travel(424, true)
	travel(365)
	check(sim.finished, "Follow the released echo")


func recovery() -> void:
	var tower := Chamber.tower()
	var broken := {"feet": PackedVector2Array([Vector2(7, 8)]), "poses": PackedInt32Array([0])}
	var saved := Keepsake._recover(broken, tower[0])
	sim = ClockRun.new(tower[7], saved)
	travel(716)
	wait_frames(680)
	check(sim.freed and sim.door_open, "Fallback route must work beyond one revolution")
	travel(427, true)
	travel(365)
	check(sim.finished, "Damaged recording must not trap the player")


func clean_retry() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(468)
	sim.rewind(true)
	check(sim.history.is_empty(), "An empty route must not use a slot")
	travel(152)
	sim.rewind(true)
	travel(565)
	wait_frames(38)
	check(sim.history.size() == 1 and not sim.active, "Falling preserves recorded work")
	sim.undo()
	check(sim.history.is_empty() and not sim.door_open, "Undo must remove the pressure")


func full_revolution() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(152)
	wait_frames(Recording.LENGTH - sim.time)
	check(sim.time == 600 and sim.history.is_empty(), "Last tick of the first lap")
	wait_frames(1)
	check(sim.history.size() == 1, "A full lap should save the helper")
	travel(432)
	wait_frames(100)
	check(sim.door_open, "Echo should have reached the switch")
