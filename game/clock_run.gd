class_name ClockRun
extends RefCounted

const SPEED := 295.0
const GRAVITY := 1740.0
const JUMP := 670.0
const DT := 1.0 / 60.0
const FOOT := 9.0
const MAX_COPIES := 2

signal cue(name: String)
var room: Chamber
var history: Array[Recording] = []
var recording := Recording.new()
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1
var floor_index := -1
var lift_y := 0.0
var time := 0
var active := false
var finished := false
var contacts := 0
var powered := 0
var door_open := false
var coyote := 0
var jump_buffer := 0
var stride := 0.0
var live_pose := 1
var laps := 0


func _init(chamber: Chamber) -> void:
	room = chamber
	reset_lap()


func reset_lap() -> void:
	pos = room.start
	velocity = Vector2.ZERO
	facing = -1
	live_pose = -1
	time = 0
	active = false
	finished = false
	lift_y = room.lift.y
	stride = 0.0
	contacts = 0
	powered = 0
	door_open = room.door_mask == 0
	coyote = 0
	jump_buffer = 0
	floor_index = 0
	recording = Recording.new()


func rewind(keep: bool) -> void:
	if keep and recording.touched != 0 and history.size() < MAX_COPIES:
		history.append(recording)
		cue.emit("keep")
	else:
		cue.emit("rewind")
	laps += 1
	reset_lap()


func undo() -> void:
	if not history.is_empty():
		history.pop_back()
	rewind(false)


func switches_underfoot() -> int:
	if floor_index == -1:
		return 0
	var mask := 0
	for j in room.plates.size():
		var delta := pos - room.plates[j]
		if absf(delta.x) <= 35.0 and absf(delta.y) <= 1.0:
			mask |= 1 << j
	return mask


func _ride_lift() -> void:
	if room.lift.z <= 0:
		return
	var before := lift_y
	var target := room.low_stop if powered & 1 else room.lift.y
	lift_y = move_toward(lift_y, target, 4.8)
	if floor_index == room.stone.size():
		pos.y += lift_y - before
	if lift_y == target and before != target:
		cue.emit("lift")


func _move(axis: float, jump: bool, held: bool) -> void:
	coyote = 7 if floor_index >= 0 else maxi(0, coyote - 1)
	jump_buffer = 8 if jump else maxi(0, jump_buffer - 1)
	if jump_buffer > 0 and coyote > 0:
		velocity.y = -JUMP
		jump_buffer = 0
		coyote = 0
		floor_index = -1
		cue.emit("jump")
	if axis != 0:
		facing = 1 if axis > 0 else -1
	velocity.x = move_toward(velocity.x, SPEED * axis, 60.0 if axis else 82.0)
	if not held and velocity.y < -380.0:
		velocity.y = -380.0
	velocity.y = minf(925.0, velocity.y + GRAVITY * DT)
	var prev := pos
	pos += velocity * DT
	pos.x = clampf(pos.x, 25.0, 935.0)
	var was_airborne := floor_index == -1
	floor_index = -1
	if velocity.y >= 0.0:
		for i in room.stone.size() + int(room.lift.z > 0.0):
			var ledge := room.stone[i] if i < room.stone.size() else Vector3(room.lift.x, lift_y, room.lift.z)
			if pos.x + FOOT < ledge.x or pos.x - FOOT > ledge.x + ledge.z:
				continue
			if prev.y <= ledge.y + 0.01 and pos.y >= ledge.y:
				floor_index = i
				pos.y = ledge.y
		if floor_index >= 0:
			if was_airborne and velocity.y > 170.0:
				cue.emit("land")
			velocity.y = 0

	if floor_index == -1:
		live_pose = 21 if velocity.y < 0 else 25
	elif absf(velocity.x) > 1:
		stride += absf(pos.x - prev.x)
		live_pose = 9 + int(stride / 17) % 6
		if int(stride / 51) != int((stride - absf(pos.x - prev.x)) / 51):
			cue.emit("step")
	else:
		live_pose = 1 + (time / 13) % 4
	live_pose *= facing


func frame_index() -> int:
	return maxi(0, time - 1)


func advance(axis: float, jump: bool, held: bool) -> void:
	if finished:
		return
	if not active:
		if not jump and axis == 0:
			return
		active = true
	if time == Recording.LENGTH:
		var parked_lift := room.lift.z > 0 and contacts != 0
		rewind(history.is_empty() and floor_index >= 0 and not parked_lift)
		return
	if time % 50 == 0:
		cue.emit("tick" if time % 100 == 0 else "tock")
		if time == 500:
			cue.emit("spring")

	_ride_lift()
	_move(axis, jump, held)
	if pos.y > 595.0:
		cue.emit("fall")
		rewind(false)
		return
	var before := powered
	contacts = switches_underfoot()
	powered = contacts
	for echo in history:
		powered |= echo.switches[echo.sample(time)]
	for i in room.plates.size():
		if (before ^ powered) & (1 << i):
			cue.emit(("low" if i == 0 else "high") if powered & (1 << i) else "release")
	var unlocked := (powered & room.door_mask) == room.door_mask
	if door_open != unlocked:
		cue.emit("open" if unlocked else "close")
	door_open = unlocked
	recording.add(pos, live_pose, contacts)
	time += 1
	if door_open and floor_index >= 0 and absf(pos.x - room.exit.x) < 27 and absf(pos.y - room.exit.y) < 1:
		finished = true
		cue.emit("clear")
