class_name ClockRun
extends RefCounted

const SPEED := 295.0
const GRAVITY := 1740.0
const JUMP := 670.0
const TAP_JUMP := 595.0
const HAND_AXLE := Vector2(480, 178)
const HAND_RADIUS := 164.0
const HAND_WIDTH := 126.0
const ECHO_HEIGHT := 82.0
const ECHO_WIDTH := 46.0
const STEP := 56
const JUMP_POSES := [19, 20, 21, 21, 22, 22, 23, 24, 25, 26, 25, 26]
const PLATE_HEIGHT := 7.0
const DT := 1.0 / 60.0
const FOOT := 9.0
const MAX_COPIES := 2

signal cue(name: String)
signal rewound
var room: Chamber
var history: Array[Recording] = []
var recording := Recording.new()
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1
var floor_index := -1
var surfaces: Array[Vector3]
var last_surfaces: Array[Vector3]
var lift_y := 0.0
var lift_stop := 0
var reached_bottom := false
var time := 0
var active := false
var finished := false
var contacts := 0
var powered := 0
var door_open := false
var coyote := 0
var jump_buffer := 0
var stride := 0.0
var landing := 0
var live_pose := 1
var winder: Recording
var memory_frame := 0
var pulling_back := false
var tension := 0
var release_frame := 0
var freed := false


func _init(chamber: Chamber, first_echo: Recording = null) -> void:
	room = chamber
	winder = first_echo
	reset_lap()


func reset_lap() -> void:
	memory_frame = 0
	pulling_back = false
	tension = 0
	freed = false
	pos = room.start
	velocity = Vector2.ZERO
	facing = -1
	live_pose = -1
	time = 0
	active = false
	finished = false
	lift_y = room.lift.y
	lift_stop = 0
	reached_bottom = false
	stride = 0.0
	landing = 0
	contacts = 0
	powered = 0
	door_open = room.door_mask == 0
	coyote = 0
	jump_buffer = 0
	floor_index = 0
	surfaces = _surfaces(0)
	recording = Recording.new()


func keep_blocker() -> String:
	if room.rescue:
		return "Something is already turning the wheel."
	if history.size() >= MAX_COPIES:
		return "Backspace removes the last echo"
	if not active:
		return "Move first"
	if floor_index < 0:
		return "Land to leave an echo"
	if room.lift.z > 0:
		if not reached_bottom:
			return "Hold the switch until the lift is down"
		if contacts:
			return "Step off first so the lift can rise"
	elif not room.plates.is_empty():
		if not contacts:
			return "Stand on the switch to leave an echo"
		for echo in history:
			if echo.switches[-1] == contacts:
				return "Your echo already holds this switch"
	return ""


func rewind(keep: bool) -> void:
	if keep and keep_blocker().is_empty():
		history.append(recording)
		cue.emit("keep")
	else:
		cue.emit("rewind")
	reset_lap()
	rewound.emit()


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


func hand_at(tick: int) -> Vector2:
	# The final climb is on the other side of the glass.
	var direction := -1.0 if room.exit.x > 480.0 else 1.0
	return HAND_AXLE + Vector2.UP.rotated(direction * TAU * tick / Recording.LENGTH) * HAND_RADIUS


func echo_top(echo: Recording, tick: int) -> Vector2:
	var i := echo.sample(tick)
	var height := ECHO_HEIGHT + (PLATE_HEIGHT if echo.switches[i] else 0.0)
	return echo.feet[i] - Vector2(0, height)


func _surfaces(tick: int) -> Array[Vector3]:
	var platforms := room.stone.duplicate()
	if room.lift.z > 0.0:
		platforms.append(Vector3(room.lift.x, lift_y, room.lift.z))
	if room.solid_echoes:
		for echo in history:
			var top := echo_top(echo, tick)
			platforms.append(Vector3(top.x - ECHO_WIDTH / 2, top.y, ECHO_WIDTH))
	if room.clock_ride and door_open:
		var hand := hand_at(tick)
		platforms.append(Vector3(hand.x - HAND_WIDTH / 2, hand.y, HAND_WIDTH))
	return platforms


func _carry() -> void:
	last_surfaces = surfaces
	if room.lift.z > 0:
		var before := lift_y
		if powered & 1:
			lift_stop = 32
		elif lift_stop > 0:
			lift_stop -= 1
		var target := room.low_stop if powered & 1 or (lift_stop > 0 and reached_bottom) else room.lift.y
		lift_y = move_toward(lift_y, target, 4.8)
		if lift_y == target and before != target:
			cue.emit("lift")
			if target == room.low_stop:
				reached_bottom = true
	surfaces = _surfaces(time)
	if floor_index < room.stone.size():
		return
	if floor_index >= surfaces.size() or floor_index >= last_surfaces.size():
		floor_index = -1
		return
	var diff := surfaces[floor_index] - last_surfaces[floor_index]
	pos += Vector2(diff.x, diff.y)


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
	if not held and velocity.y < -TAP_JUMP:
		velocity.y = -TAP_JUMP
	velocity.y = minf(925.0, velocity.y + GRAVITY * DT)
	var prev := pos
	pos += velocity * DT
	pos.x = clampf(pos.x, 25.0, 935.0)
	var was_airborne := floor_index == -1
	floor_index = -1
	if velocity.y >= 0.0:
		for i in surfaces.size():
			var ledge := surfaces[i]
			if pos.x + FOOT < ledge.x or pos.x - FOOT > ledge.x + ledge.z:
				continue
			var previous_top := last_surfaces[i].y if was_airborne and i < last_surfaces.size() else ledge.y
			if prev.y <= previous_top + 0.01 and pos.y >= ledge.y:
				floor_index = i
				pos.y = ledge.y
		if floor_index >= 0:
			if was_airborne and velocity.y > 170.0:
				cue.emit("land")
			velocity.y = 0

	_animate_step(absf(pos.x - prev.x))


func _animate_step(distance: float) -> void:
	if floor_index == -1:
		var progress := clampf(inverse_lerp(-JUMP, JUMP, velocity.y), 0.0, 0.99)
		live_pose = JUMP_POSES[int(progress * JUMP_POSES.size())]
		landing = 6
	elif landing > 0:
		live_pose = Recording.LAND + (6 - landing) / 2
		landing -= 1
	elif absf(velocity.x) > 1:
		var old_step := int(stride / STEP)
		stride += distance
		live_pose = 9 + (int(stride) % (2 * STEP)) * 10 / (2 * STEP)
		if int(stride / STEP) != old_step:
			cue.emit("step")
	else:
		live_pose = Recording.idle_pose(time)
	live_pose *= facing


func frame_index() -> int:
	return maxi(0, time - 1)


func first_helper() -> Recording:
	for echo in history:
		var end := echo.sample(frame_index())
		if echo.switches[end] != 0:
			return echo.through(end)
	return null


func _free_winder() -> bool:
	if freed:
		return true
	var step := maxi(1, ceili(winder.feet.size() / 155.0))
	if not pulling_back:
		memory_frame = mini(winder.feet.size() - 1, memory_frame + step)
		if memory_frame == winder.feet.size() - 1:
			if tension == 0:
				cue.emit("spring")
			tension += 1
			if tension >= 42 and contacts == 1:
				release_frame = time
				pulling_back = true
				cue.emit("keep")
	elif contacts == 1:
		memory_frame = maxi(0, memory_frame - step)
		if memory_frame == 0:
			freed = true
	return freed


func advance(axis: float, jump: bool, held: bool) -> void:
	if finished:
		return
	if not active:
		if not jump and axis == 0:
			return
		active = true
	if time == Recording.LENGTH and room.rescue:
		time = 0
		recording = Recording.new()
	if time == Recording.LENGTH:
		rewind(history.is_empty())
		return
	if time % 50 == 0 and not freed:
		cue.emit("tick" if time % 100 == 0 else "tock")
		if time == 500:
			cue.emit("spring")

	_carry()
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
	var unlocked := _free_winder() if room.rescue else (powered & room.door_mask) == room.door_mask
	if door_open != unlocked:
		cue.emit("open" if unlocked else "close")
	door_open = unlocked
	recording.add(pos, live_pose, contacts)
	time += 1
	if door_open and floor_index >= 0 and absf(pos.x - room.exit.x) < 27 and absf(pos.y - room.exit.y) < 1:
		finished = true
		if not room.rescue:
			cue.emit("clear")
