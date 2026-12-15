extends TowerView

const LAMP := preload("res://tests/runner_study/art/amber.png")
const METAL := preload("res://tests/runner_study/art/hinge.png")
const VAULT := preload("res://tests/runner_study/art/vault.png")
const GRID := 1.2
const STEP := 56
const RUN := 1000
const AIR := 2000
const LAND := 3000

# Idle and stride frames are contiguous. Air and impact use timed holds.
const CAST := [
	{
		"name": "Chime",
		"sheet": preload("res://tests/runner_study/art/bird.png"),
		"idle": 2,
		"stride": 4,
		"air": [6, 8, 9, 10, 11, 11, 12, 12, 12, 7],
		"land": [6, 6, 1],
	},
	{
		"name": "Brass",
		"sheet": preload("res://tests/runner_study/art/smith.png"),
		"idle": 6,
		"stride": 14,
		"air": [20, 21, 22, 23, 24, 25, 25, 26, 26, 27],
		"land": [29, 30, 31],
	},
	{
		"name": "Nell",
		"sheet": preload("res://tests/runner_study/art/girl.png"),
		"idle": 12,
		"stride": 8,
		"air": [20],
		"land": [21, 21, 0],
	},
]

var runner := 0
var actor: Dictionary:
	get:
		return CAST[runner]

var letters := TYPE.duplicate() as FontFile


func _ready() -> void:
	letters.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	letters.hinting = TextServer.HINTING_NONE
	letters.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	wheel_colors = ["9486a3", "b399ab", "c9adae", "9a84a1", "846f90"]
	sky = LAMP
	get_window().content_scale_size = Vector2i((FULL.size / GRID).round())
	scale = Vector2.ONE / GRID


func change_runner(index: int) -> void:
	runner = index
	get_window().title = "Clockwork Rebellion    /    %s    /    Tab to switch" % actor.name
	queue_redraw()


func _advance_trail() -> void:
	if not reduced and run.floor_index == -1:
		if run.pos.distance_to(prior_pos) > 14:
			trail.push_back(run.pos + Vector2(0, -13))
			if trail.size() > 7:
				trail.pop_front()
			prior_pos = run.pos
	elif not trail.is_empty():
		trail.pop_front()


func _draw_trail() -> void:
	for i in trail.size():
		var mote := trail[i] + Vector2(0, (i % 3 - 1) * 4)
		var radius := 1.15 + i * 0.44
		_light(mote, 25, Color(GOLD, 0.08 + i * 0.018))
		draw_circle(mote, radius, Color("fff3a6", 0.42 + i * 0.08))


# The stone and mechanism sheets have been resampled to a quarter
# of their original dimensions before palette reduction.
func _part(rect: Rect2, clip: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(METAL, rect, Rect2(clip.position * 0.25, clip.size * 0.25), tint)


func _stone_piece(rect: Rect2, clip: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(VAULT, rect, Rect2(clip.position * 0.25, clip.size * 0.25), tint)


func _socket(door: Vector2, side: int, index: int) -> Vector2:
	return door + Vector2(side * (57 + index * 23), -43 - index * 30)


func _wire_height(_index: int, from: Vector2) -> float:
	return 484.0 if from.y >= 379 else 438.0


func _terminal(points: PackedVector2Array, dest: Vector2, lit: bool) -> void:
	var low := points[-3]
	var high := points[-4]
	var count := floori(absf(low.x - high.x) / 176.0)
	for j in count:
		var buckle := low.lerp(high, (j + 0.5) / count)
		var clip := Rect2(buckle - Vector2(4, 7), Vector2(8, 14))
		draw_rect(clip, INK)
		draw_rect(clip.grow(-1.5), Color("86654b"))
		draw_rect(clip.grow(-1.5).grow_side(SIDE_BOTTOM, -7), Color("e6c690"))
	var join := Vector2(run.room.exit.x + signf(dest.x - run.room.exit.x) * 44, dest.y)
	draw_line(dest, join, INK, 10)
	draw_line(dest, join, Color("a96d44"), 7)
	draw_line(dest, join, MINT if lit else GOLD, 3)
	var frame := Rect2(dest - Vector2(10, 14), Vector2(20, 28))
	draw_rect(frame, INK)
	draw_rect(frame.grow(-1.5), Color("a66a44"))
	draw_rect(frame.grow(-3), Color("eed096"))
	draw_rect(frame.grow(-5), Color("252439"))
	super._terminal(points, dest, lit)


func _cell(pose: int) -> int:
	if pose >= LAND:
		return actor.land[(pose - LAND) / 2]
	if pose >= AIR:
		return actor.air[(pose - AIR) * actor.air.size() / 100]
	if pose >= RUN:
		return actor.idle + (pose - RUN) * actor.stride / (STEP * 2)
	# Chime opens his beak on alternate tocks, even before the first move.
	var beat := (pose - 1) % 200
	if actor.name == "Chime" and beat >= 50 and beat < 70:
		return [13, 14, 14, 13, 15][(beat - 50) / 4]
	return ((pose - 1) / 8) % actor.idle


func _clip(cell: int, ghost: bool) -> Rect2:
	var y := (cell / 8) * 80
	if ghost:
		y += actor.sheet.get_height() / 2
	return Rect2((cell % 8) * 96, y, 96, 80)


func _actor(
	at: Vector2, signed_pose: int, track: Recording, ghost: bool, on_switch: bool, opacity := 1.0
) -> void:
	if ghost and not run.active and at.distance_to(run.pos) < 65.0:
		return
	var pose := absi(signed_pose)
	if not run.active:
		pose = 1 + int((age - entered) * 60) % Recording.LENGTH
	elif ghost and run.frame_index() >= track.frames.size():
		pose = 1 + run.frame_index()
	var foot := (at - Vector2(0, ClockRun.PLATE_HEIGHT if on_switch else 0)).snapped(Vector2.ONE * GRID)
	_light(foot - Vector2(0, 40), 136, Color(MINT if ghost else GOLD, 0.22 if ghost else 0.1))
	draw_set_transform(foot, 0, Vector2(signi(signed_pose), 1) * GRID)
	draw_texture_rect_region(
		actor.sheet, Rect2(-48, -76, 96, 80), _clip(_cell(pose), ghost), Color(1, 1, 1, opacity)
	)
	draw_set_transform(Vector2.ZERO)


func _word(value: String, at: Vector2, size: int, color: Color, _outline := 5) -> void:
	# The font's em is 1400 units. A stem spans 75, so a 23px face
	# maps to a single whole pixel at this viewport size.
	var face := 23
	if size >= 36:
		face = 46
	if size > 55:
		face = 68
	var width := letters.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, face).x
	if width * GRID > 916:
		face = floori(face * 916 / (width * GRID))
		width = letters.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, face).x
	var point := (at / GRID - Vector2(width / 2, 0)).round()
	var stroke := 2 if face < 30 else 3
	draw_set_transform(point * GRID, 0, Vector2.ONE * GRID)
	draw_string_outline(letters, Vector2.ZERO, value, HORIZONTAL_ALIGNMENT_LEFT, -1, face, stroke, INK)
	draw_string(letters, Vector2.ZERO, value, HORIZONTAL_ALIGNMENT_LEFT, -1, face, color)
	draw_set_transform(Vector2.ZERO)


func _chronometer() -> void:
	var center := Vector2(429, 28)
	_light(center, 75, Color(MINT, 0.26))
	draw_circle(center, 22, INK)
	draw_circle(center, 19, Color("237789"))
	draw_circle(center, 17, MINT)
	draw_circle(center, 14, INK)
	for x in [427, 437]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9, 28), Vector2(x, 20), Vector2(x, 36)]), MINT)
	for x in [366, 594]:
		draw_line(Vector2(x - 26, 28), Vector2(x + 26, 28), Color("46828f"), 2.0)
		draw_line(Vector2(x - 16, 28), Vector2(x + 16, 28), Color("8cffff"), 1.5)
		draw_set_transform(Vector2(x, 28), PI / 4.0)
		draw_rect(Rect2(-3, -3, 6, 6), MINT)
		draw_set_transform(Vector2.ZERO)


func _watch(at: Vector2) -> void:
	draw_circle(at, 19, INK)
	draw_rect(Rect2(at - Vector2(5, 23), Vector2(10, 4)), GOLD)
	draw_circle(at, 16, Color("976338"))
	draw_circle(at - Vector2(0, 1), 14, GOLD)
	draw_circle(at, 12, INK)
	draw_circle(at, 10, Color("ffedc5"))
	draw_line(at + Vector2(0, -7), at, INK, 3)
	draw_line(at, at + Vector2(6, 2), INK, 3)
	draw_circle(at, 2, INK)


func _room_label() -> void:
	var title := run.room.title.to_upper()
	var width := letters.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x * GRID
	_watch(Vector2(36, 31))
	_word(title, Vector2(65 + width / 2, 38), 26, GOLD)
	if not run.room.rescue:
		draw_texture_rect_region(actor.sheet, Rect2(728, 6, 48, 40), _clip(0, true))
		_word("ECHOES  %d / %d" % [run.history.size(), ClockRun.MAX_COPIES], Vector2(856, 38), 26, MINT)


func _header() -> void:
	_room_label()
	var clocks := "%.1f" % ((Recording.LENGTH - run.time) / 60.0)
	_chronometer()
	_word(clocks + "s", Vector2(511, 42), 39, MINT)
