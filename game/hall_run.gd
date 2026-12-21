class_name HallRun
extends ClockRun

const GRID := 3
const PER_FLOOR := Chamber.ROOMS_PER_FLOOR
const DOOR_REACH := 20
const IMPACT_FRAMES := 12
const ECHO_FRAMES := 26
const AXLE := preload("res://game/clock_layout.gd").AXLE
const SWING := BEAT * 3
const DOCK := 26
const DOORS := [
	Vector2(79, 83), Vector2(29, 116), Vector2(120, 149),
	Vector2(200, 149), Vector2(291, 116), Vector2(241, 83)
]
# The two central doors share the floor. All other doors have their own stair.
const STEPS := [2, 1, 0, 0, 3, 4]

var floor_start: int
var direction := 1
var launch := false
var drop := false
var enter_buffer := 0
var landed_at := Vector2.ZERO
var impact := 0
var echo_ready := true
var echo_at := Vector2.ZERO
var echo_facing := 1
var echo_time := 0


func _init(index: int) -> void:
	var slot := index % PER_FLOOR
	floor_start = index - slot
	var look := 1 if slot in [0, 2, 4] else -1
	var start: Vector2 = DOORS[slot] - Vector2(look * 16, 0)
	var stairs: Array[Vector3] = [
		Vector3(-11, 149, 342), Vector3(-9, 116, 65), Vector3(57, 83, 46),
		Vector3(264, 116, 65), Vector3(217, 83, 46)
	]
	for i in stairs.size():
		stairs[i] *= GRID
	var hall := Chamber.new(Chamber.FLOORS[index / PER_FLOOR], start * GRID, Vector2.ZERO, stairs, [], "")
	hall.clock_ride = true
	hand_width = 30 * GRID
	super(hall)
	floor_index = STEPS[slot]
	facing = look
	live_pose = facing


func door_at_feet() -> int:
	for slot in PER_FLOOR:
		if floor_index == STEPS[slot] and absf(roundf(pos.x / GRID) - DOORS[slot].x) <= DOOR_REACH:
			return floor_start + slot
	return -1


func hand_at(tick: int) -> Vector2:
	# Hold still at both landings so the rider can walk off without jumping.
	var swing := smoothstep(DOCK, SWING - DOCK, tick % SWING)
	var side := 1 if tick / SWING % 2 == 0 else -1
	var angle := PI / 2 + side * acos(19.0 / 47.0) * (1.0 - 2.0 * swing)
	return (AXLE + Vector2.RIGHT.rotated(angle) * 47) * GRID


func on_hand() -> bool:
	return floor_index == room.stone.size()


func change_floor(step: int) -> void:
	floor_start = posmod(floor_start + step * PER_FLOOR, PER_FLOOR * Chamber.FLOORS.size())
	enter_buffer = 0
	impact = 0
	echo_time = 0
	cue.emit("low" if step < 0 else "high")


func walk(axis: int, held: bool) -> int:
	time += 1
	var carried := _carry()
	if drop and floor_index != 0:
		# Clear the one-way plane before gravity tests it again.
		if floor_index >= 0:
			pos.y += 1
		floor_index = -1
		coyote = 0
		hold_left = 0
		jump_buffer = 0
		velocity.y = maxf(velocity.y, 420.0)
	drop = false
	var support := floor_index
	var airborne := support < 0
	impact = maxi(0, impact - 1)
	echo_time = maxi(0, echo_time - 1)
	var boost := 35.0
	var vault := launch and airborne and coyote <= 1 and echo_ready
	if vault:
		echo_ready = false
		echo_time = ECHO_FRAMES
		echo_at = pos
		echo_facing = facing
		# Carry part of the upward speed through a quick second tap.
		boost += maxf(0.0, -velocity.y) * 0.35
	# Ease to an apex below the header, even after jumping off the top stair.
	if launch or jump_buffer > 0:
		var headroom := maxf(0, pos.y - 38 * GRID)
		var max_speed := sqrt(2 * GRAVITY * headroom) + GRAVITY * DT / 2
		boost = minf(boost, max_speed - JUMP)
	_move(axis, launch, held, carried, boost, vault)
	launch = false
	if on_hand() and support >= 0 and support < room.stone.size():
		# Don't let the arriving hand steal a cat standing still at the edge.
		var stair := room.stone[support]
		if pos.x + FOOT >= stair.x and pos.x - FOOT <= stair.x + stair.z:
			floor_index = support
			pos.y = stair.y
	if on_hand() and support != floor_index:
		cue.emit("high")
	if airborne and floor_index >= 0:
		landed_at = pos
		impact = IMPACT_FRAMES
		echo_ready = true
	if axis < 0 and pos.x <= LEFT_LIMIT:
		change_floor(-1)
		pos.x = RIGHT_LIMIT
	elif axis > 0 and pos.x >= RIGHT_LIMIT:
		change_floor(1)
		pos.x = LEFT_LIMIT
	if enter_buffer > 0:
		enter_buffer -= 1
		if floor_index >= 0:
			enter_buffer = 0
			return door_at_feet()
	return -1
