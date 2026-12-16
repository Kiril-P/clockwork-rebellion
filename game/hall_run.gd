class_name HallRun
extends ClockRun

const GRID := 3
const PER_FLOOR := Chamber.ROOMS_PER_FLOOR
const DOOR_REACH := 24
const IMPACT_FRAMES := 12
const UPPER := 82
const LOWER := 142

var floor_start: int
var direction := 1
var launch := false
var drop := false
var enter_buffer := 0
var landed_at := Vector2.ZERO
var impact := 0


func _init(index: int) -> void:
	floor_start = index - index % PER_FLOOR
	var start := door_foot(index % PER_FLOOR) - Vector2(17, 0)
	var decks: Array[Vector3] = [
		Vector3(0, LOWER * GRID, 960), Vector3(0, UPPER * GRID, 960)
	]
	super(Chamber.new(Chamber.FLOORS[index / PER_FLOOR], start * GRID, Vector2.ZERO, decks, [], ""))
	floor_index = int(start.y == UPPER)
	facing = 1
	live_pose = facing


static func door_foot(slot: int) -> Vector2:
	return Vector2(50 + 110 * (slot % 3), UPPER if slot < 3 else LOWER)


func door_at_feet() -> int:
	if floor_index == -1:
		return -1
	for slot in PER_FLOOR:
		var foot := door_foot(slot) * GRID
		if pos.y == foot.y and absf(pos.x - foot.x) <= DOOR_REACH * GRID:
			return floor_start + slot
	return -1


func change_floor(step: int) -> void:
	floor_start = posmod(floor_start + step * PER_FLOOR, PER_FLOOR * Chamber.FLOORS.size())
	enter_buffer = 0
	impact = 0
	cue.emit("low" if step < 0 else "high")


func walk(axis: int, held: bool) -> int:
	time += 1
	if drop and floor_index != 0:
		# Cancel a hop immediately. Cross the one-way plane before testing
		# for a landing, including when dropping from a standing start.
		if floor_index == 1:
			pos.y += 1
		floor_index = -1
		coyote = 0
		hold_left = 0
		jump_buffer = 0
		velocity.y = maxf(velocity.y, 420.0)
	drop = false
	# A tap clears both gallery rows. The game still uses its ordinary
	# jump above the top row, so the cat always stays below the header.
	var boost := 250.0 if floor_index == 0 else 0.0
	var airborne := floor_index < 0
	impact = maxi(0, impact - 1)
	_move(axis, launch, held, 0.0, boost)
	launch = false
	if airborne and floor_index >= 0:
		landed_at = pos
		impact = IMPACT_FRAMES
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
