extends TowerView

const STITCHES := 28
const LAMP := preload("res://tests/runner_study/art/amber.png")
const MOON := preload("res://tests/runner_study/art/glacier.png")
const METAL := preload("res://tests/runner_study/art/hinge.png")
const VAULT := preload("res://tests/runner_study/art/vault.png")

# Cells are in donor-sheet order. Each collar is a point in the same
# 64px cell as its runner, measured from the top left before flipping.
const COURIER_COLLARS := [
	Vector2(20, 24),
	Vector2(20, 23),
	Vector2(20, 22),
	Vector2(20, 23),
	Vector2(24, 24),
	Vector2(26, 24),
	Vector2(28, 26),
	Vector2(28, 26),
	Vector2(26, 24),
	Vector2(28, 24),
	Vector2(30, 26),
	Vector2(28, 26),
]
const WARDEN_COLLARS := [
	Vector2(25, 33),
	Vector2(25, 33),
	Vector2(25, 32),
	Vector2(25, 31),
	Vector2(25, 30),
	Vector2(25, 30),
	Vector2(25, 30),
	Vector2(25, 32),
	Vector2(31, 34),
	Vector2(35, 36),
	Vector2(28, 33),
	Vector2(31, 34),
	Vector2(33, 36),
	Vector2(26, 32),
]
const COURIER_JUMP := {20: 9, 21: 10, 22: 10, 23: 17, 25: 19}
const WARDEN_JUMP := {20: 9, 21: 11, 22: 8, 23: 12, 25: 10}

var mantle := false
var grid := 1.5
var letters := TYPE.duplicate() as FontFile


func _ready() -> void:
	letters.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	letters.hinting = TextServer.HINTING_NONE
	letters.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	wheel_colors = ["9486a3", "b399ab", "c9adae", "9a84a1", "846f90"]


func change_runner(warden: bool) -> void:
	mantle = warden
	grid = 2.0 if mantle else 1.5
	sky = MOON if mantle else LAMP
	if mantle:
		clothes.gold = preload("res://tests/runner_study/art/warden.png")
		clothes.cyan = preload("res://tests/runner_study/art/warden_echo.png")
	else:
		clothes.gold = preload("res://tests/runner_study/art/courier.png")
		clothes.cyan = preload("res://tests/runner_study/art/courier_echo.png")
	get_window().content_scale_size = Vector2i(FULL.size / grid)
	scale = Vector2.ONE / grid
	var label := "B   Warden" if warden else "A   Courier"
	get_window().title = "Clockwork Rebellion    /    %s    /    Tab to switch" % label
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
	var f := absi(pose)
	if f < 9:
		return (f - 1) % (8 if mantle else 4)
	if f <= 16:
		return 8 + [0, 1, 1, 2, 3, 4, 4, 5][f - 9] if mantle else 4 + (f - 9)
	return WARDEN_JUMP[f] if mantle else COURIER_JUMP[f]


func _collar(cell: int) -> Vector2:
	if mantle:
		return WARDEN_COLLARS[cell]
	if cell == 17:
		return Vector2(22, 26)
	if cell == 19:
		return Vector2(24, 26)
	return COURIER_COLLARS[cell]


func _ribbon_path(track: Recording, frame: int, facing: int, ghost: bool) -> PackedVector2Array:
	var spine := PackedVector2Array([Vector2.ZERO])
	# Tie the wave to the recorded moment. A stopped echo has only the
	# breeze and its own weight left, even if its last step was a sprint.
	var elapsed := float(frame) / 60.0 if ghost and frame < track.feet.size() else age
	var tangent := Vector2(-facing, -0.46).normalized()
	var p := Vector2.ZERO
	for i in range(1, STITCHES + 1):
		var t := float(i) / STITCHES
		var delayed := maxi(0, frame - roundi(i * 0.81))
		var direction := facing
		var change := Vector2.ZERO
		if not reduced and not track.feet.is_empty():
			var past := track.sample(delayed)
			var recent := track.sample(delayed + 3)
			direction = signi(track.frames[past])
			change = (track.feet[recent] - track.feet[past]) / 3.0
		var speed := clampf(absf(change.x) / 4.85, 0, 1)
		var phase := 8.95 * t - elapsed * 6.35
		var wave := sin(phase) * 0.94 + sin(phase * 1.5 + 0.68) * 0.24
		var height := lerpf(0.46, -0.08, speed)
		if reduced:
			wave = sin(6.7 * t) * 0.75
		var sway := lerpf(0.68, 1.0, speed) * wave * smoothstep(0.0, 0.24, t)
		var drift := Vector2(-direction * 0.8 - change.x * 0.066, height + sway - change.y * 0.095)
		# On a turn the tip keeps its previous heading. Bend the fold down
		# to keep a 180 degree turn from inverting the cloth at the neck.
		if direction != facing:
			drift.y += 0.62 * (1.0 - t)
		var hang := 19.0 if mantle else 24.0
		drift.y -= smoothstep(hang - 7.0, hang + 2.0, p.y) * 2.35
		tangent = tangent.lerp(drift.normalized(), 0.42).normalized()
		p += tangent * (1.94 if mantle else 2.26) * lerpf(0.76, 1.0, speed)
		spine.append(p)
	return spine


func _draw_silk(track: Recording, frame: int, facing: int, ghost: bool) -> void:
	var ink := Color("123352") if ghost else Color("632426")
	var shadow := Color("1c8898") if ghost else Color("bd4819")
	var middle := Color("3ec1be") if ghost else Color("ef8015")
	var light := Color("62eedf") if ghost else Color("ffbc1f")
	var hem := Color("ccfffc") if ghost else Color("ffeb7b")
	var line := _ribbon_path(track, frame, facing, ghost)
	var edge := PackedVector2Array()
	for i in line.size():
		var v := line[mini(i + 1, STITCHES)] - line[maxi(i - 1, 0)]
		var normal := Vector2(v.y, -v.x).normalized() * facing
		var t := float(i) / STITCHES
		var width := lerpf(4.5, 3.5, t) + 1.65 * smoothstep(0.64, 0.94, t)
		edge.append(normal * width * (0.9 if mantle else 1.0))
	# One woven strip at the neck. Two unequal, tapering points at the hem.
	for i in range(1, STITCHES + 1):
		var a := line[i - 1]
		var b := line[i]
		var n := edge[i - 1]
		var m := edge[i]
		var s := smoothstep(STITCHES - 6, STITCHES, i - 1)
		var t := smoothstep(STITCHES - 6, STITCHES, i)
		var top_a := a - n * (1.0 + s * 0.26)
		var top_b := b - m * (1.0 + t * 0.26)
		var gap_a := a - n * 1.26 * s
		var gap_b := b - m * 1.26 * t
		var color := light if (b - a).y < 0.64 else middle
		_patch(top_a, top_b, gap_b, gap_a, color)
		_patch(top_a, top_b, top_b.lerp(gap_b, 0.36), top_a.lerp(gap_a, 0.36), hem)
		if i <= STITCHES - 2:
			s = smoothstep(STITCHES - 6, STITCHES - 2, i - 1)
			t = smoothstep(STITCHES - 6, STITCHES - 2, i)
			gap_a = a + n * s
			gap_b = b + m * t
			var low_a := a + n
			var low_b := b + m
			_patch(gap_a, gap_b, low_b, low_a, shadow)
			_patch(
				gap_a,
				gap_b,
				gap_b.lerp(low_b, 0.48),
				gap_a.lerp(low_a, 0.48),
				middle if color == light else color
			)
			_patch(low_a, low_b, low_b.lerp(gap_b, 0.33), low_a.lerp(gap_a, 0.33), ink)


func _patch(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([color]), PackedVector2Array())


func _actor(
	at: Vector2, signed_pose: int, track: Recording, ghost: bool, on_switch: bool, opacity := 1.0
) -> void:
	if ghost and not run.active and at.distance_to(run.pos) < 65.0:
		return
	if not ghost and not run.active:
		signed_pose = -1 - (int(age * 6) % 8)
	var foot := (at - Vector2(0, ClockRun.PLATE_HEIGHT if on_switch else 0)).snapped(Vector2.ONE * grid)
	var frame := run.frame_index()
	var f := _cell(signed_pose)
	var facing := signi(signed_pose)
	var origin := Vector2(32, 64)
	var knot := _collar(f) - origin
	_light(foot - Vector2(0, 38), 136, Color(MINT if ghost else GOLD, 0.22 if ghost else 0.1))
	draw_set_transform(foot + knot * Vector2(facing, 1) * grid, 0, Vector2.ONE * grid)
	_draw_silk(track, frame, facing, ghost)
	draw_set_transform(foot, 0, Vector2(facing, 1) * grid)
	var clip := Rect2((f % 8) * 64, (f / 8) * 64, 64, 64)
	draw_texture_rect_region(
		clothes.cyan if ghost else clothes.gold,
		Rect2(-origin, Vector2(64, 64)),
		clip,
		Color(1, 1, 1, opacity)
	)
	draw_set_transform(Vector2.ZERO)


func _word(value: String, at: Vector2, size: int, color: Color, _outline := 5) -> void:
	# The font's em is 1400 units. A stem spans 75, so a 19px face
	# maps to a single whole pixel at either native viewport size.
	var face := 19
	if size >= 36:
		face = 28 if mantle and size < 45 else 37
	if size > 55 and not mantle:
		face = 56
	var width := letters.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, face).x
	if width * grid > 916:
		face = floori(face * 916 / (width * grid))
		width = letters.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, face).x
	var point := (at / grid - Vector2(width / 2, 0)).round()
	var stroke := 2 if face < 30 else 3
	draw_set_transform(point * grid, 0, Vector2.ONE * grid)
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
	var width := letters.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x * grid
	_watch(Vector2(36, 31))
	_word(title, Vector2(65 + width / 2, 38), 26, GOLD)
	if not run.room.rescue:
		var chip := Rect2(19, 16, 25, 21) if mantle else Rect2(13, 4, 35, 25)
		draw_texture_rect_region(clothes.cyan, Rect2(737 if not mantle else 714, 15, 37, 29), chip)
		_word("ECHOES  %d / %d" % [run.history.size(), ClockRun.MAX_COPIES], Vector2(856, 38), 26, MINT)


func _header() -> void:
	_room_label()
	var clocks := "%.1f" % ((Recording.LENGTH - run.time) / 60.0)
	_chronometer()
	_word(clocks + "s", Vector2(511, 42), 39, MINT)
