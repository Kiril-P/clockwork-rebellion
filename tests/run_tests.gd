extends Node

var sim: ClockRun
var failures: Array[String] = []


func _ready() -> void:
	KitTest.begin()
	var cases := {
		"first_echo": first_echo, "counterweight": counterweight, "two_copies": two_copies,
		"clean_retry": clean_retry, "full_revolution": full_revolution,
	}
	for key in KitTest.select(cases.keys()):
		KitTest.started(key)
		var start := Time.get_ticks_usec()
		failures.clear()
		cases[key].call()
		for failure in failures:
			printerr(key, ": ", failure)
		KitTest.finished(key, failures.is_empty(), (Time.get_ticks_usec()-start)/1000000.0, failures)
	get_tree().quit(KitTest.end())


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append("%s (frame %d, position %s, contacts %d)" % [message, sim.time, sim.pos, sim.powered])


func wait_frames(n: int) -> void:
	for i in n:
		sim.advance(0,false,false)


# Drive the same physics as the live player. Release a little before the
# destination to account for ground friction.
func travel(to_x: float, jump := false, frames := 100) -> void:
	for i in frames:
		if sim.finished:
			return
		var distance := to_x-sim.pos.x
		var axis := signf(distance) if absf(distance)>9.0 else 0.0
		sim.advance(axis, jump and i==0, jump)
		if i>3 and axis==0 and sim.velocity.x==0 and sim.floor_index>=0:
			return


func first_echo() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(152)
	check(sim.door_open,"Switch must power door")
	var recorded := sim.recording.feet.duplicate()
	sim.rewind(true)
	check(not sim.door_open and sim.history.size()==1,"Rewind restores closed door")
	wait_frames(31)
	check(sim.time==0,"Standstill must not waste a lap")
	travel(487)
	travel(857,true)
	check(sim.finished,"Crossing with the held plate should work")
	check(recorded==sim.history[0].feet,"Rerunning must not modify the helper")


func counterweight() -> void:
	sim = ClockRun.new(Chamber.tower()[1])
	travel(128)
	wait_frames(100)
	check(sim.lift_y==446,"Lift must reach the ground")
	travel(254)
	sim.rewind(true)
	sim.advance(1,false,false)
	wait_frames(41)
	travel(464,true)
	check(sim.floor_index==sim.room.stone.size(),"Must board the lowered lift")
	wait_frames(130)
	check(sim.pos.y==sim.room.lift.y,"Rider must be carried up by the released lift")
	travel(720,true)
	travel(863)
	check(sim.finished,"Counterweight exit must be reachable")


func two_copies() -> void:
	sim=ClockRun.new(Chamber.tower()[2])
	travel(168)
	sim.rewind(true)
	travel(401,true)
	check(sim.floor_index==1,"Must land on middle ledge")
	travel(156,true)
	check(sim.powered==3,"Both switches must be reachable")
	sim.rewind(true)
	travel(478)
	travel(812,true)
	travel(860)
	check(sim.finished and sim.history.size()==2,"Two recordings must open the final door")


func clean_retry() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(468)
	sim.rewind(true)
	check(sim.history.is_empty(),"An empty route must not use a slot")
	travel(152)
	sim.rewind(true)
	travel(565)
	wait_frames(38)
	check(sim.history.size()==1 and not sim.active,"Falling preserves recorded work")
	sim.undo()
	check(sim.history.is_empty() and not sim.door_open,"Undo must remove the pressure")


func full_revolution() -> void:
	sim = ClockRun.new(Chamber.tower()[0])
	travel(152)
	wait_frames(Recording.LENGTH - sim.time)
	check(sim.time==600 and sim.history.is_empty(),"Last tick of the first lap")
	wait_frames(1)
	check(sim.history.size()==1,"A full lap should save the helper")
	travel(432)
	wait_frames(100)
	check(sim.door_open,"Echo should have reached the switch")
