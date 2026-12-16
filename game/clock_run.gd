class_name ClockRun
extends RefCounted

const LEFT_LIMIT := 25.0
const RIGHT_LIMIT := 935.0
const SPEED := 295.0
const ACCEL := 100.0
const BRAKE := 148.0
const GRAVITY := 1740.0
const JUMP := 670.0
const TAP_JUMP := 595.0
const HOLD_FRAMES := 12
const HAND_AXLE := Vector2(480, 178)
const HAND_RADIUS := 164.0
const HAND_SWING := Recording.LENGTH / 8
const ECHO_HEIGHT := 82.0
const ECHO_WIDTH := 46.0
const STEP := 56
const JUMP_POSES := [19, 20, 21, 21, 22, 22, 23, 24, 25, 26, 25, 26]
const PLATE_HEIGHT := 7.0
const DT := 1.0 / 60.0
const FOOT := 9.0
const BEAT := 50

enum Trigger { NONE, STAND, JUMP, RIDE }

signal cue(name: String)
signal rewound
var room: Chamber
var history: Array[Recording] = []
var recording := Recording.new()
var strikes := 0
var struck_at := 0
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1
var floor_index := -1
var surfaces: Array[Vector3]
var last_surfaces: Array[Vector3]
var hand_width := 126.0
var hand_step := 0
var lift_x := 0.0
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
var last_ground := Vector2.ZERO
var jump_buffer := 0
var hold_left := 0
var stride := 0.0
var landing := 0
var ride_axis := 0.0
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
	strikes = 0
	struck_at = 0
	memory_frame = 0
	pulling_back = false
	tension = 0
	freed = false
	pos = room.start
	# Record on the lower runway. Its echo will catch the next cat
	# jumping from the balcony above the same starting point.
	floor_index = room.jump_floor if room.catch_jump and history.is_empty() else 0
	if room.stack_ride and history.size() == 1:
		floor_index = room.jump_floor
		pos.x = room.middle_start_x
	if room.backwards and not history.is_empty():
		floor_index = 1
		pos.x = history[0].feet[0].x
	if floor_index > 0:
		pos.y = room.stone[floor_index].y
	velocity = Vector2.ZERO
	facing = 1 if room.stack_ride else -1
	live_pose = facing
	time = 0
	active = false
	finished = false
	hand_step = 0
	lift_x = room.lift.x
	lift_y = room.lift.y
	lift_stop = 0
	reached_bottom = false
	stride = 0.0
	landing = 0
	ride_axis = 0.0
	contacts = 0
	powered = 0
	door_open = room.door_mask == 0 and not room.stack_ride and not room.backwards
	coyote = 0
	last_ground = pos
	jump_buffer = 0
	hold_left = 0
	surfaces = _surfaces(0)
	recording = Recording.new()


func retry(automatic := false) -> void:
	# Falls trace the outgoing recording. Manual retries mark the new spawn.
	if automatic:
		cue.emit("fall")
	reset_lap()
	if not automatic:
		cue.emit("rewind")
	rewound.emit()


func undo() -> void:
	if not history.is_empty():
		history.pop_back()
	retry()


func bell_count() -> int:
	if history.size() >= room.bells.size():
		return 0
	return room.bells[history.size()]


func gold_strip() -> Rect2:
	if not history.is_empty() and room.follow_up.has_area():
		return room.follow_up
	return room.bell_zone


func trigger() -> Trigger:
	if bell_count() == 0:
		return Trigger.NONE
	if room.stack_ride and not history.is_empty():
		return Trigger.RIDE
	return Trigger.JUMP if room.catch_jump else Trigger.STAND


func plate_recorded(index: int) -> bool:
	for echo in history:
		if echo.switches[-1] & (1 << index):
			return true
	return false


func _bell_trigger(jumped: bool) -> bool:
	var action := trigger()
	if action == Trigger.RIDE:
		return riding_stack() and frame_index() >= history[0].takeoff
	if action == Trigger.JUMP:
		# Only a takeoff from the strip counts, including a late jump
		# just after stepping over its edge.
		if strikes > 0:
			return true
		return jumped and gold_strip().grow_individual(FOOT, 0, FOOT, 0).has_point(last_ground)
	if room.bell_zone.has_area():
		return floor_index == 0 and room.bell_zone.has_point(pos)
	if room.lift.z > 0 and strikes == 2:
		return true
	for i in room.plates.size():
		if (contacts & (1 << i)) and not plate_recorded(i):
			return true
	return false


func _ring_bells(jumped: bool) -> void:
	var total := bell_count()
	if total == 0:
		return
	if not _bell_trigger(jumped):
		strikes = 0
		return
	if strikes > 0:
		if room.stack_ride and not history.is_empty():
			if time < history[0].feet.size():
				return
		elif room.catch_jump or (room.lift.z > 0 and strikes == 2):
			if velocity.y < 0:
				return
		elif time - struck_at < BEAT:
			return
	struck_at = time
	strikes += 1
	if room.stack_ride and history.is_empty() and strikes == 1:
		recording.takeoff = frame_index()
	if room.lift.z > 0 and strikes == 2 and total == 3:
		# The descending weight kicks the live cat off its plate. On the
		# next lap the recorded jump releases the rider's lift.
		velocity.y = -JUMP
		floor_index = -1
		coyote = 0
		cue.emit("spring")
	if strikes < total:
		cue.emit("toll" if strikes == 1 else "answer")
		return
	history.append(recording.playback(room.backwards, room.mirror))
	reset_lap()
	cue.emit("handoff")
	rewound.emit()


func switches_underfoot() -> int:
	if floor_index == -1:
		return 0
	var mask := 0
	for j in room.plates.size():
		if room.on_plate(j, pos):
			mask |= 1 << j
	return mask


func hand_at(tick: int) -> Vector2:
	if room.hand_waits:
		# The two plates wind the hand from half past four up to three.
		var angle := (PI / 4) * (1.0 - float(hand_step) / HAND_SWING)
		return HAND_AXLE + Vector2.RIGHT.rotated(angle) * HAND_RADIUS
	var phase := room.hand_offset + room.hand_direction * tick
	return HAND_AXLE + Vector2.UP.rotated(TAU * phase / Recording.LENGTH) * HAND_RADIUS


func echo_underfoot() -> int:
	var index := floor_index - room.stone.size() - int(room.lift.z > 0)
	return index if room.solid_echoes and index >= 0 and index < history.size() else -1


func riding_stack() -> bool:
	return not history.is_empty() and echo_underfoot() == history.size() - 1


func echo_feet(echo: Recording, tick: int) -> Vector2:
	var feet := echo.feet[echo.sample(tick)]
	if not room.stack_ride or not door_open:
		return feet
	# Both backs follow the same spring stroke. Even a short first jump
	# gets the stack close enough to leap to the far landing.
	var base := history[0]
	var progress := smoothstep(base.takeoff, base.feet.size() - 1, tick)
	var reach := maxf(0, room.stone[2].x - 150.0 - base.feet[-1].x)
	return feet + Vector2(reach, -12) * progress


func echo_top(echo: Recording, tick: int) -> Vector2:
	var i := echo.sample(tick)
	var height := ECHO_HEIGHT + (PLATE_HEIGHT if echo.switches[i] else 0.0)
	return echo_feet(echo, tick) - Vector2(0, height)


func can_ride(echo: Recording, tick: int) -> bool:
	if not room.lower_runway:
		return true
	return echo.feet[echo.sample(tick)].y < room.bell_zone.position.y


func _surfaces(tick: int) -> Array[Vector3]:
	var platforms := room.stone.duplicate()
	if room.lift.z > 0.0:
		platforms.append(Vector3(lift_x, lift_y, room.lift.z))
	if room.solid_echoes:
		for echo in history:
			if not can_ride(echo, tick):
				continue
			var top := echo_top(echo, tick)
			platforms.append(Vector3(top.x - ECHO_WIDTH / 2, top.y, ECHO_WIDTH))
	if room.clock_ride and (room.hand_waits or door_open):
		var hand := hand_at(tick)
		platforms.append(Vector3(hand.x - hand_width / 2, hand.y, hand_width))
	return platforms


func _carry() -> float:
	last_surfaces = surfaces
	if room.hand_waits:
		hand_step = clampi(hand_step + (1 if door_open else -1), 0, HAND_SWING)
	if room.ferry_stop > 0:
		var old_x := lift_x
		var destination := room.ferry_stop if powered & 1 else room.lift.x
		var speed := absf(room.ferry_stop - room.lift.x) / (BEAT * 2)
		if room.ferry_stop < room.lift.x and powered & 1:
			speed *= 2.0
		lift_x = move_toward(lift_x, destination, speed)
		if lift_x == destination and lift_x != old_x:
			cue.emit("lift")
	elif room.lift.z > 0:
		var before := lift_y
		if powered & 1:
			lift_stop = 32
		elif lift_stop > 0:
			lift_stop -= 1
		var target := room.low_stop if powered & 1 or (lift_stop > 0 and reached_bottom) else room.lift.y
		var speed := (room.low_stop - room.lift.y) / BEAT if target == room.low_stop else 4.8
		lift_y = move_toward(lift_y, target, speed)
		if lift_y == target and before != target:
			cue.emit("lift")
			if target == room.low_stop:
				reached_bottom = true
	surfaces = _surfaces(time)
	if floor_index < room.stone.size():
		return 0.0
	if floor_index >= surfaces.size() or floor_index >= last_surfaces.size():
		floor_index = -1
		return 0.0
	var diff := surfaces[floor_index] - last_surfaces[floor_index]
	pos += Vector2(diff.x, diff.y)
	return diff.x


func _missed_catch() -> bool:
	# Ride through the whole jump to record the middle cat. Once the
	# spring fires, the top rider can leave at any point.
	if room.stack_ride and not history.is_empty() and not door_open:
		return time >= history[0].takeoff and not riding_stack()
	return room.lower_runway and not history.is_empty() and floor_index == room.jump_floor


func _move(
	axis: float, jump: bool, held: bool, carried_x: float, boost := 0.0, echo_jump := false
) -> bool:
	if floor_index >= 0:
		last_ground = pos
	coyote = 7 if floor_index >= 0 else maxi(0, coyote - 1)
	jump_buffer = 8 if jump else maxi(0, jump_buffer - 1)
	var jumped := jump_buffer > 0 and (coyote > 0 or echo_jump)
	if jumped:
		velocity.y = -JUMP - boost
		hold_left = HOLD_FRAMES
		jump_buffer = 0
		coyote = 0
		floor_index = -1
		cue.emit("spring" if echo_jump else "jump")
	# A held run should not walk the rider off the instant the bell
	# catches the jumping echo. Jumping or steering again lets go.
	if floor_index < 0 or axis != ride_axis:
		ride_axis = 0.0
	var steady := ride_axis != 0 and not room.stack_ride and echo_underfoot() >= 0
	if ride_axis != 0 and not steady:
		axis = 0.0
		velocity.x = 0.0
	if axis != 0:
		facing = 1 if axis > 0 else -1
	if velocity.x * axis < 0:
		velocity.x = 0.0
	velocity.x = move_toward(velocity.x, SPEED * axis, ACCEL if axis else BRAKE)
	# A short press still clears the first gap. Only player jumps can be cut.
	if hold_left > 0:
		if held:
			hold_left -= 1
		else:
			velocity.y += (JUMP - TAP_JUMP) * hold_left / HOLD_FRAMES
			hold_left = 0
	velocity.y = minf(925.0, velocity.y + GRAVITY * DT)
	var prev := pos
	# Following a running echo should keep you on its back. Only add
	# the part of the stride that the platform hasn't already carried.
	var dx := velocity.x * DT
	if dx * carried_x > 0.0:
		dx = move_toward(dx, 0.0, absf(carried_x))
	if steady:
		# Let the held run reach the front of the cap, then balance.
		# Pressing again or jumping releases that grip immediately.
		var cap := surfaces[floor_index]
		var edge := cap.x + cap.z / 2 + ride_axis * (cap.z / 2 - FOOT)
		dx = ride_axis * clampf((edge - pos.x) * ride_axis, 0.0, absf(dx))
		if is_zero_approx(dx):
			velocity.x = 0.0
	pos += Vector2(dx, velocity.y * DT)
	if room.stack_ride and riding_stack() and axis == 0:
		# Settle near the centre instead of stacking two edge contacts.
		var cap := surfaces[floor_index]
		pos.x = move_toward(pos.x, cap.x + cap.z / 2, 4.0)
	pos.x = clampf(pos.x, LEFT_LIMIT, RIGHT_LIMIT)
	var was_airborne := floor_index == -1
	floor_index = -1
	if velocity.y >= 0.0:
		for i in surfaces.size():
			var ledge := surfaces[i]
			if pos.x + FOOT < ledge.x or pos.x - FOOT > ledge.x + ledge.z:
				continue
			var previous_top := ledge.y
			if was_airborne and i < last_surfaces.size():
				previous_top = last_surfaces[i].y
			elif was_airborne and room.lower_runway and i == room.stone.size():
				# The cap appears on takeoff. Sweep from where the cat was
				# standing so rising past the rider in a single step still catches.
				previous_top = echo_top(history[0], maxi(0, time - 1)).y
			if prev.y <= previous_top + 0.01 and pos.y >= ledge.y:
				floor_index = i
				pos.y = ledge.y
		if floor_index >= 0 and not _missed_catch():
			if was_airborne:
				var on_echo := echo_underfoot() >= 0
				if on_echo or (room.ferry_stop > 0 and floor_index == room.stone.size()):
					ride_axis = axis
				if on_echo and room.lower_runway:
					cue.emit("high")
				if velocity.y > 170.0:
					cue.emit("spring" if on_echo else "land")
			velocity.y = 0

	_animate_step(absf(pos.x - prev.x))
	return jumped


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
		# The counterweight recording ends after the cat leaves the plate.
		# The figure inside the glass remembers the approach to it.
		for i in range(echo.sample(frame_index()), -1, -1):
			if echo.switches[i] != 0:
				return echo.through(i)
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
		retry(true)
		return
	if time == Recording.LENGTH - 2 * BEAT and not freed:
		cue.emit("spring")

	var carried_x := _carry()
	var jumped := _move(axis, jump, held, carried_x)
	if _missed_catch() or pos.y > 595.0:
		retry(true)
		return
	var before := powered
	contacts = switches_underfoot()
	powered = contacts
	for echo in history:
		powered |= echo.switches[echo.sample(time)]
	for i in room.plates.size():
		var bit := 1 << i
		if (before ^ powered) & bit:
			if (powered & bit) == 0:
				cue.emit("release")
			elif room.rescue or (contacts & bit) == 0:
				cue.emit("low" if i == 0 else "high")
	var unlocked := _free_winder() if room.rescue else (powered & room.door_mask) == room.door_mask
	if room.backwards:
		unlocked = not history.is_empty()
	elif room.stack_ride:
		unlocked = door_open or (history.size() == 2 and riding_stack() and time == history[0].takeoff)
		if unlocked and not door_open:
			cue.emit("spring")
		elif unlocked and time == history[0].feet.size() - 1 and riding_stack():
			cue.emit("high")
	if door_open != unlocked:
		cue.emit("open" if unlocked else "close")
	door_open = unlocked
	recording.add(pos, live_pose, contacts)
	time += 1
	if door_open and floor_index >= 0 and absf(pos.x - room.exit.x) < 27 and absf(pos.y - room.exit.y) < 1:
		finished = true
		if not room.rescue:
			cue.emit("clear")
	else:
		_ring_bells(jumped)
