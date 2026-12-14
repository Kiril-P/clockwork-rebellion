class_name TowerView
extends Node2D

const SKY := preload("res://assets/art/belfry.png")
const STONE := preload("res://assets/art/stone.png")
const PARTS := preload("res://assets/art/works.png")
const TYPE := preload("res://assets/art/jersey.ttf")
const GEAR := Rect2(1076, 73, 388, 384)
const HAND := Rect2(721, 531, 94, 458)
const SWITCH := Rect2(1136, 766, 267, 124)
const GATE := Rect2(95, 28, 342, 438)
const OPEN := Rect2(598, 28, 344, 440)
const IVY := Rect2(60, 311, 1416, 170)
const ARCH := Rect2(60, 553, 1416, 228)
const CAR := Rect2(86, 865, 1364, 125)
const INK := Color("071229")
const MINT := Color("76fcff")
const GOLD := Color("ffdb83")
const WHITE := Color("fff7db")
const FULL := Rect2(0, 0, 960, 540)
# As you climb past the lanterns, the light falls away behind the dial.
const GLASS := ["d7e2ee", "f7d8b7", "d7e2ee", "b3e4dd", "b4c7f7", "e7cbce", "c0b9ec", "7aa7bb"]

var clothes := Wardrobe.new()
var sky := SKY
var glass_tint := Color.WHITE
var wheel_colors := ["615677", "9b7990", "815e73", "564466", "674f6b"]
var run: ClockRun
var age := 0.0
var door_glow := 0.0
var warp := 0.0
var entered := 0.0
var notice := ""
var notice_for := 0.0
var hint := false
var stopped := false
var settings: Keepsake
var reduced: bool:
	get:
		return settings.reduced
var chapter := 0
var visited := 0
var blackout := 0.0
var trail: Array[Vector2] = []
var prior_pos := Vector2.ZERO
var ending := false
var coda_time := 0.0
var rescued_at := -1.0


func show_room(sim: ClockRun, index: int) -> void:
	run = sim
	chapter = index
	glass_tint = Color(GLASS[chapter])
	door_glow = float(run.door_open)
	entered = age
	rescued_at = -1.0
	notice_for = 0.0
	hint = false
	warp = 0.0
	visited = 0
	trail.clear()
	prior_pos = run.pos
	queue_redraw()


func flash(text: String, seconds := 1.8) -> void:
	notice = text
	notice_for = seconds


func effect(name: String) -> void:
	if name == "keep" or name == "rewind":
		warp = 1.0
		rescued_at = -1.0
		trail.clear()


func animate(dt: float) -> void:
	age += dt
	notice_for = maxf(0, notice_for - dt)
	warp = maxf(0, warp - dt * 3.6)
	door_glow = move_toward(door_glow, float(run.door_open), dt * 5)
	visited |= run.powered
	_advance_trail()
	queue_redraw()


func _advance_trail() -> void:
	if run.pos.distance_to(prior_pos) > 10:
		if run.floor_index == -1:
			trail.push_back(run.pos + Vector2(0, -17))
			if trail.size() > 7:
				trail.pop_front()
		prior_pos = run.pos
	elif not trail.is_empty():
		trail.pop_front()


func _light(at: Vector2, width: float, color: Color) -> void:
	draw_texture_rect(clothes.halo, Rect2(at - Vector2.ONE * width / 2, Vector2.ONE * width), false, color)


func _part(rect: Rect2, clip: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(PARTS, rect, clip, tint)


func _gear(at: Vector2, diameter: float, angle: float, tint: Color) -> void:
	draw_set_transform(at, angle)
	_part(Rect2(-diameter / 2, -diameter / 2, diameter, diameter), GEAR, tint)
	draw_set_transform(Vector2.ZERO)


# A small figure keeps working behind the glass. Its route, including
# any false starts, comes from the recording that opened the first door.
func _behind_glass(a: float) -> void:
	var memory := run.winder
	if not memory or run.freed:
		return
	var i := memory.sample(run.frame_index())
	var depth := 0.13 + chapter * 0.035
	if run.room.rescue:
		i = run.memory_frame
		depth = 0.76
		if run.pulling_back:
			depth *= float(i) / memory.feet.size()
	var ink := Color(0.02, 0.07, 0.14, depth)
	_gear(Vector2(461, 217), 52, a * 1.07, ink)
	_gear(Vector2(489, 195), 30, -a * 1.86, ink)
	var foot := Vector2(427, 239) + (memory.feet[i] - memory.feet[-1]) * 0.44
	if foot.distance_to(Vector2(480, 182)) > 97:
		return
	var pose := memory.frames[i]
	if i == memory.feet.size() - 1:
		pose = 1 + (int(a * 5) % 4)
	var f := absi(pose) - 1
	var height := 31 if f < 14 else (29 if f < 24 else 27)
	draw_set_transform(foot, 0, Vector2(signi(pose), 1))
	draw_texture_rect_region(
		clothes.cyan, Rect2(-20, -height * 1.65, 53, 53), Rect2((f % 8) * 32, (f / 8) * 32, 32, 32), ink
	)
	draw_set_transform(Vector2.ZERO)


func _backdrop() -> void:
	draw_texture_rect(sky, FULL, false, glass_tint)
	var turn := float(run.frame_index()) / Recording.LENGTH
	if run.pulling_back:
		var remaining := float(run.memory_frame) / maxi(1, run.winder.feet.size() - 1)
		turn = float(run.release_frame) / Recording.LENGTH * remaining
	if run.freed and rescued_at < 0:
		rescued_at = age
	var a := age if not reduced else 0.0
	if run.freed:
		a = rescued_at
	_gear(Vector2(111, 517), 218, a * 0.132, Color(wheel_colors[0]))
	_gear(Vector2(826, 462), 213, -a * 0.132, Color(wheel_colors[1]))
	_gear(Vector2(656, 492), 155, a * 0.183, Color(wheel_colors[2]))
	_gear(Vector2(525, 537), 137, -a * 0.23, Color(wheel_colors[3]))
	_gear(Vector2(944, 192), 126, -a * 0.138, Color(wheel_colors[4]))
	_behind_glass(a)
	var pivot := Vector2(480, 178)
	var minute := TAU * turn
	if run.room.clock_ride and run.room.exit.x > 480:
		minute *= -1.0
	if warp > 0 and not reduced:
		minute -= pow(1.0 - warp, 2) * TAU
	draw_set_transform(pivot, -1.15 + chapter * PI / 6.0 + turn * PI / 6.0)
	_part(Rect2(-9, -85, 18, 94), HAND, Color("9e7a5a"))
	draw_set_transform(pivot, minute)
	if run.room.clock_ride:
		_part(Rect2(-16, -165, 32, 182), HAND)
	else:
		_part(Rect2(-12, -115, 24, 128), HAND)
	draw_set_transform(Vector2.ZERO)
	if not reduced:
		for i in 45:
			var p := Vector2(
				fposmod(i * 213.7 + 7.0 * sin(a * 0.46 + i), 966), fposmod(i * 91.7 - a * (2.5 + i % 6), 548)
			)
			var tint := Color(0.86, 0.96, 1.0, 0.25 + 0.18 * sin(a * 1.1 + i))
			draw_circle(p, 0.6 + (i % 4) * 0.27, tint)
		for p in [Vector2(283, 126), Vector2(678, 126), Vector2(94, 349)]:
			_light(p, 132, Color(1, 0.59, 0.21, 0.14 + 0.04 * sin(a * 2.7 + p.x)))


func _stone_piece(rect: Rect2, clip: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(STONE, rect, clip, tint)


func _stone(ledge: Vector3) -> void:
	var grounded := ledge.y >= 379
	var clip := ARCH if grounded else IVY
	var height := 117.0 if grounded else 56.0
	# Repeat entire arches. Keep end caps aligned to the collision edge.
	var unit := (clip.size.x - 75) / (5.0 if grounded else 6.0)
	var repeats := clampi(roundi(ledge.z / (126 if grounded else 97)), 1, 5 if grounded else 6)
	var span := roundf(unit * repeats + 75)
	var dest := Rect2(ledge.x, ledge.y - 1, ledge.z, height)
	_stone_piece(dest, Rect2(clip.position, Vector2(span, clip.size.y)))
	if grounded and ledge.y < 426:
		_stone_piece(
			Rect2(ledge.x, ledge.y + height - 4, ledge.z, 120),
			Rect2(clip.position, Vector2(span, clip.size.y)),
			Color("575279")
		)


func _wire_height(index: int, _from: Vector2) -> float:
	return 491.0 - 20 * index


func _wire(index: int, from: Vector2, dest: Vector2, lit: bool) -> void:
	var mid := _wire_height(index, from)
	var bend := from.x + (98 if dest.x > from.x else -98)
	var points := PackedVector2Array(
		[
			from,
			from + Vector2(0, 29),
			from + Vector2(6, 35),
			Vector2(bend - 6, from.y + 35),
			Vector2(bend, from.y + 41),
			Vector2(bend, mid - 6),
			Vector2(bend + 6, mid),
			Vector2(dest.x - 7, mid),
			Vector2(dest.x, mid - 7),
			dest
		]
	)
	if dest.x < from.x:
		points = PackedVector2Array(
			[
				from,
				Vector2(from.x, mid - 6),
				Vector2(from.x - 6, mid),
				Vector2(dest.x + 7, mid),
				Vector2(dest.x, mid - 7),
				dest
			]
		)
	elif from.y > mid - 50.0:
		points = PackedVector2Array(
			[
				from,
				Vector2(from.x, mid - 6),
				Vector2(from.x + 6, mid),
				Vector2(dest.x - 7, mid),
				Vector2(dest.x, mid - 7),
				dest
			]
		)
	if run.room.lift.z > 0:
		points = PackedVector2Array(
			[
				from,
				from + Vector2(0, 36),
				from + Vector2(6, 42),
				Vector2(dest.x - 6, from.y + 42),
				Vector2(dest.x, from.y + 36),
				dest
			]
		)
	draw_polyline(points, INK, 7.0)
	draw_polyline(points, Color("7a685b") if not lit else Color("009cac"), 4)
	draw_polyline(points, Color("cda262") if not lit else MINT, 1.6)
	if lit:
		draw_polyline(points, Color(0.1, 1.0, 1.0, 0.12), 10)
		_light(dest, 50, Color(0.2, 0.95, 1, 0.42))
	_terminal(points, dest, lit)


func _terminal(_points: PackedVector2Array, dest: Vector2, lit: bool) -> void:
	draw_circle(dest, 8, INK)
	draw_circle(dest, 6, GOLD)
	draw_circle(dest, 4, MINT if lit else Color("2c2833"))


func _winding_chain() -> void:
	var p := run.winder.feet[-1]
	var lit := run.tension > 0 and not run.pulling_back
	var ink := Color("58f7fb") if lit else Color("697f92")
	var end := Vector2(448, 232)
	var joint := Vector2(p.x, 350)
	draw_polyline(PackedVector2Array([p, joint, end]), INK, 5)
	draw_dashed_line(p, joint, ink, 2.4, 6)
	draw_dashed_line(joint, end, ink, 2.4, 6)
	_gear(joint, 60, age * 0.68 if lit and not reduced else 0.0, ink)
	_part(Rect2(p.x - 39, p.y - 10, 78, 17), SWITCH, ink)
	if lit:
		_light(p - Vector2(0, 37), 188, Color(MINT, 0.5))
		if not reduced:
			_light(joint.lerp(end, fposmod(age, 1)), 55, Color(MINT, 0.9))


func _socket(door: Vector2, side: int, index: int) -> Vector2:
	return door + Vector2(side * (58 + index * 15), -47 - index * 23)


func _machines() -> void:
	var room := run.room
	var door := room.exit
	if room.rescue:
		_winding_chain()
	if room.clock_ride:
		var hand := run.hand_at(run.frame_index())
		var glow := Color.WHITE if run.door_open else Color("736663")
		var width := ClockRun.HAND_WIDTH
		draw_texture_rect_region(
			STONE, Rect2(hand.x - width / 2, hand.y - 2, width, 25), Rect2(CAR.position, Vector2(430, 125)), glow
		)
		if run.door_open:
			_light(hand, 122, Color(0.35, 0.95, 1.0, 0.4))
			var end := Vector2(width / 2 - 3, 0)
			draw_line(hand - end, hand + end, MINT, 3)
	if room.lift.z > 0:
		var car := room.lift
		for x in [car.x + 10, car.x + car.z - 10]:
			draw_line(Vector2(x, car.y), Vector2(x, room.low_stop + 20), Color("302736"), 7)
			draw_line(Vector2(x, car.y), Vector2(x, room.low_stop + 20), Color("a5814b"), 2)
			_gear(Vector2(x, car.y), 38, run.lift_y * 0.03, Color("d4a869"))
		draw_texture_rect_region(
			STONE, Rect2(car.x, run.lift_y - 1, car.z, 31), Rect2(CAR.position, Vector2(498, 125))
		)
	for ledge in room.stone:
		_stone(ledge)
	_part(Rect2(door.x - 58, door.y - 150, 116, 151), GATE)
	if door_glow > 0:
		_light(door - Vector2(0, 61), 239, Color(1.0, 0.75, 0.26, 0.31 * door_glow))
		_part(Rect2(door.x - 58, door.y - 150, 116, 151), OPEN, Color(1, 1, 1, door_glow))
	for i in room.plates.size():
		var p := room.plates[i]
		var lit := bool(run.powered & (1 << i))
		var side := 1 if door.x < 480 else -1
		var pin := _socket(door, side, i)
		if room.lift.z > 0:
			pin = Vector2(room.lift.x + 11, run.lift_y + 10)
		_wire(i, p, pin, lit)
		var strength := 0.62 if lit else 0.16 + 0.09 * sin(age * 3)
		_light(p - Vector2(0, 4), 108, Color(0.12, 1.0, 1.0, strength))
		_part(
			Rect2(p.x - 39, p.y - (10 if lit else 15), 78, 17 if lit else 21),
			SWITCH,
			Color.WHITE if lit else Color("c7d7e7")
		)


const SIZE := 3.2


# Sample the same motion history as the echo. Each fold follows an older
# shoulder position, so it catches up naturally when the player turns.
func _scarf(base: Vector2, pose: int, track: Recording, frame: int, ghost: bool, opacity: float) -> void:
	var direction := signi(pose)
	var knot := base + Vector2(0, -47 if absi(pose) <= 14 else -44)
	var centers := PackedVector2Array()
	var edges := PackedVector2Array()
	var shade := Color("129aa8") if ghost else Color("ad4c0c")
	var body := Color("43edf1") if ghost else Color("ffac13")
	var rim := Color("ceffff") if ghost else Color("fff096")
	var phase := age * 5.2
	if ghost:
		phase = frame * 0.087
	for i in 16:
		var ratio := i / 15.0
		var lag := Vector2.ZERO
		if not reduced and not track.feet.is_empty():
			var past := track.sample(maxi(frame - i, 0))
			var now := track.sample(frame)
			lag = track.feet[past] - track.feet[now]
		var wave := sin(phase - 7.8 * ratio) * (2 + ratio * 7) if not reduced else 0.0
		var dx := -direction * (ratio * 49.0) + lag.x * 0.49
		var dy := wave + clampf(lag.y * 0.18, -10, 12) + 10 * ratio
		if absf(lag.x) > 1:
			dy -= 14 * ratio
		centers.append((knot + Vector2(dx, dy)).round())
		var half := 6.5 - 1.8 * ratio
		if i >= 13:
			half *= (16 - i) / 3.0
		edges.append(Vector2(0, half))
	for i in range(1, centers.size()):
		var a := centers[i - 1]
		var b := centers[i]
		var e := edges[i - 1]
		var f := edges[i]
		if a.x == b.x:
			continue
		draw_colored_polygon(PackedVector2Array([a - e, b - f, b + f, a + e]), Color(shade, opacity))
		draw_colored_polygon(PackedVector2Array([a - e, b - f, b + f * 0.48, a + e * 0.48]), Color(body, opacity))
		draw_line(a - e, b - f, Color(rim, opacity), 2.1)


func _actor(at: Vector2, signed_pose: int, track: Recording, ghost: bool, on_switch: bool, opacity := 1.0) -> void:
	var p := at.round() - Vector2(0, ClockRun.PLATE_HEIGHT if on_switch else 0.0)
	var f := absi(signed_pose) - 1
	var height := 31 if f < 14 else (29 if f < 24 else 27)
	var color := MINT if ghost else GOLD
	_light(p - Vector2(0, 28), 111, Color(color, 0.3 * opacity if ghost else 0.14 * opacity))
	var scarf_frame := run.memory_frame if track == run.winder else run.frame_index()
	_scarf(p, signed_pose, track, scarf_frame, ghost, opacity)
	var direction := signi(signed_pose)
	draw_set_transform(p, 0, Vector2(direction, 1))
	var scale_factor := SIZE
	var clip := Rect2((f % 8) * 32, (f / 8) * 32, 32, 32)
	var rect := Rect2(-12 * scale_factor, -height * scale_factor, 32 * scale_factor, 32 * scale_factor)
	var tex := clothes.cyan if ghost else clothes.gold
	draw_texture_rect_region(
		tex, Rect2(rect.position + Vector2(0, 2), rect.size), clip, Color(0, 0, 0, 0.28 * opacity)
	)
	draw_texture_rect_region(tex, rect, clip, Color(1, 1, 1, opacity * (0.89 if ghost else 1.0)))
	draw_set_transform(Vector2.ZERO)


func _word(value: String, at: Vector2, size: int, color: Color, outline := 5) -> void:
	var base := (at - Vector2(TYPE.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2, 0)).round()
	draw_string_outline(TYPE, base, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, INK)
	draw_string(TYPE, base, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _header() -> void:
	_word(run.room.title.to_upper(), Vector2(147, 39), 26, WHITE)
	var clocks := "%.1f" % ((Recording.LENGTH - run.time) / 60.0) if not run.freed else "0.0"
	_word(clocks + "s", Vector2(480, 41), 39, MINT)
	for x in [393, 567]:
		draw_line(Vector2(x - 22, 29), Vector2(x + 22, 29), Color("5bbeca"), 1.8)
		draw_circle(Vector2(x, 29), 3, MINT)
	if not run.room.rescue:
		_word("ECHOES   %d / %d" % [run.history.size(), ClockRun.MAX_COPIES], Vector2(837, 39), 26, MINT)


func _hud() -> void:
	var start_age := age - entered
	_header()
	if notice_for > 0.0:
		_word(notice, Vector2(480, 523), 26, GOLD)
	elif hint:
		_word(run.room.hint, Vector2(480, 523), 22, WHITE)
	elif run.room.rescue:
		if run.freed:
			_word("Follow your first echo", Vector2(480, 523), 26, GOLD)
		elif run.tension > 0 and (not run.pulling_back or run.contacts):
			_word("Your first echo is still winding the clock.", Vector2(480, 523), 27, WHITE)
		elif run.pulling_back or run.contacts:
			_word("Hold the switch. Let the clock unwind.", Vector2(480, 523), 26, MINT)
		else:
			_word("You left someone behind.", Vector2(480, 523), 27, WHITE)
	elif run.room.solid_echoes and run.room.plates.is_empty():
		if run.floor_index == 1:
			_word("Reach the door", Vector2(480, 523), 26, GOLD)
		elif run.history.is_empty():
			_word("You can stand on an echo.   Move near the edge, then press E.", Vector2(480, 523), 23, MINT)
		elif run.floor_index >= run.room.stone.size():
			if chapter == 4 and run.history.size() == 1:
				_word("E   Leave this echo on the first", Vector2(480, 523), 24, MINT)
			elif chapter != 4 or run.floor_index == run.room.stone.size() + 1:
				_word("Jump to the balcony", Vector2(480, 523), 26, GOLD)
			else:
				_word("SPACE   Climb the second echo", Vector2(480, 523), 24, MINT)
		elif chapter == 4 and run.history.size() == 1:
			_word("E   Leave another echo        Backspace   Undo        H   Hint", Vector2(480, 523), 23, WHITE)
		else:
			_word("SPACE   Jump onto an echo        R   Retry        H   Hint", Vector2(480, 523), 23, WHITE)
	elif run.room.clock_ride and run.door_open and not run.contacts:
		if run.floor_index == run.room.stone.size() + (run.history.size() if run.room.solid_echoes else 0):
			_word("Jump when the hand nears the door", Vector2(480, 523), 25, GOLD)
		elif run.floor_index == 1:
			_word("Reach the door", Vector2(480, 523), 26, GOLD)
		elif run.time > 325 and run.floor_index == 0:
			_word("R   Retry the jump. Your echoes stay.", Vector2(480, 523), 25, MINT)
		elif run.time >= 242 and run.floor_index == 0 and absf(run.pos.x - 480) <= 35:
			_word("SPACE   Jump onto the hand", Vector2(480, 523), 26, GOLD)
		else:
			_word("Stand below VI and catch the moving hand", Vector2(480, 523), 25, MINT)
	elif run.room.lift.z > 0 and run.contacts:
		var action := (
			"Hold until the lift is down" if run.lift_y < run.room.low_stop else "Step off to raise the lift"
		)
		_word(action, Vector2(480, 523), 26, GOLD)
	elif run.room.lift.z > 0 and run.floor_index >= 1:
		if run.floor_index == 1:
			_word("Reach the door", Vector2(480, 523), 26, GOLD)
		elif run.lift_y <= run.room.lift.y + 32:
			_word("Jump to the balcony", Vector2(480, 523), 26, GOLD)
	elif run.room.lift.z > 0 and not run.history.is_empty():
		if not run.active:
			_word("Move to start your echo. Jump onto the lift as it comes down.", Vector2(480, 523), 23, MINT)
		elif run.lift_y == run.room.lift.y and run.reached_bottom and run.lift_stop == 0:
			_word("R   Try the lift again        Backspace   Change the echo", Vector2(480, 523), 24, WHITE)
		else:
			_word("Wait for the lift, then jump aboard.      R   Retry", Vector2(480, 523), 24, MINT)
	elif run.room.lift.z > 0 and not run.reached_bottom:
		_word("Lower the lift with the switch.      H   Hint", Vector2(480, 523), 25, WHITE)
	elif run.room.lift.z > 0:
		_word("E   Save that route, then jump on the lift", Vector2(480, 523), 25, MINT)
	elif run.contacts and not run.history.is_empty() and run.history[0].switches[-1] == run.contacts:
		_word("Your echo has this switch.      H   Hint", Vector2(480, 523), 24, MINT)
	elif run.contacts and run.history.size() < 2:
		_word("E   Leave echo", run.pos - Vector2(0, 103), 26, WHITE)
		_word("Your echo will repeat this run.", Vector2(480, 523), 23, MINT)
	elif run.door_open and run.room.door_mask != 0:
		_word("Reach the door", Vector2(480, 523), 26, GOLD)
	elif chapter == 0 and not run.active and not run.history.is_empty():
		_word("Run right and jump. Your echo will hold the switch.", Vector2(480, 523), 24, MINT)
	elif chapter == 0 and run.history.is_empty():
		_word("A  D   Move        SPACE   Jump        H   Hint", Vector2(480, 523), 25, WHITE)
		if visited == 0 and start_age > 0.35:
			_word("Stand here", run.room.plates[0] - Vector2(0, 47 + sin(age * 3) * 3), 23, MINT)
	else:
		_word("E   Leave echo        R   Retry        H   Hint        ESC   Pause", Vector2(480, 523), 23, WHITE)
	if stopped:
		draw_rect(FULL, Color(0.01, 0.035, 0.085, 0.8))
		_word("Time stands still", Vector2(480, 196), 58, GOLD)
		_word("ESC   Resume        R   Restart room", Vector2(480, 262), 29, WHITE)
		_word(
			(
				"M   Sound "
				+ ("off" if settings.mute else "on")
				+ "        V   Motion "
				+ ("reduced" if reduced else "full")
			),
			Vector2(480, 304),
			25,
			MINT
		)
		_word("Backspace   Undo echo        F11   Fullscreen", Vector2(480, 345), 23, WHITE)
		var clock_volume := "quiet" if settings.quiet else "normal"
		_word("T   Ticking " + clock_volume + "        H   Hint during play", Vector2(480, 386), 22, WHITE)


func _draw_trail() -> void:
	for i in trail.size():
		draw_circle(trail[i], 1.5 + i * 0.32, Color(GOLD, 0.25 + i * 0.09))


func _draw() -> void:
	if not run:
		return
	if ending:
		draw_rect(FULL, Color("040815"))
		if coda_time > 0.7:
			_word("Clockwork Rebellion", Vector2(480, 254), 65, GOLD)
		if coda_time > 2.1:
			_word("You both left. The clock kept ticking.", Vector2(480, 306), 29, MINT)
			_word("SPACE   Play again", Vector2(480, 474), 23, WHITE)
		return
	_backdrop()
	_machines()
	var t := run.frame_index()
	if run.room.rescue and not run.freed:
		var memory := run.winder
		var i := run.memory_frame
		_actor(memory.feet[i], memory.pose(i), memory, true, i == memory.feet.size() - 1, 0.92)
	for ghost in run.history:
		var j := ghost.sample(t)
		_actor(ghost.feet[j], ghost.pose(t), ghost, true, ghost.switches[j] != 0)
		if run.room.solid_echoes:
			var top := run.echo_top(ghost, t)
			draw_line(top - Vector2(23, 0), top + Vector2(23, 0), MINT, 3)
	if not reduced:
		_draw_trail()
	_actor(
		run.pos, run.live_pose if run.active else -1 - (int(age * 4) % 4), run.recording, false, run.contacts != 0
	)
	if warp > 0 and not reduced:
		draw_rect(FULL, Color(0.34, 0.93, 1.0, warp * 0.14))
	_hud()
	if blackout > 0:
		draw_rect(FULL, Color(0.01, 0.04, 0.08, blackout))
