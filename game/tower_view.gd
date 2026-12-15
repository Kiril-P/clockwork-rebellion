class_name TowerView
extends Node2D

const Layout := preload("res://game/clock_layout.gd")
const DUSK := preload("res://assets/art/dusk.png")
const BELL_COLLAR := preload("res://assets/art/collar.png")
const PARTS_SHEET := preload("res://assets/art/hardware.png")
const SHADOW := preload("res://assets/art/winder.png")
const LETTERS := preload("res://assets/art/m5x7.ttf")
const GRID := 3
const P := Layout.PALETTE
const MINT := P[15]
const GOLD := P[11]
const WHITE := P[12]

var scenery := DUSK
var cat_sheet := BELL_COLLAR
var land_cells := [19, 18, 0]
var blink_cell := 28
var letters := LETTERS.duplicate() as FontFile
var axle := Layout.AXLE
var offset := Vector2.ZERO
var run: ClockRun
var age := 0.0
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


func show_room(sim: ClockRun, index: int) -> void:
	run = sim
	chapter = index
	axle = (ClockRun.HAND_AXLE / GRID).round() if run.room.clock_ride else Layout.AXLE
	entered = age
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
		trail.clear()


func animate(dt: float) -> void:
	age += dt
	notice_for = maxf(0, notice_for - dt)
	warp = maxf(0, warp - dt * 3.6)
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


func _ready() -> void:
	letters.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	letters.hinting = TextServer.HINTING_NONE
	letters.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _cell(pose: int) -> int:
	if pose == Recording.BLINK:
		return blink_cell
	if pose >= Recording.LAND:
		return land_cells[pose - Recording.LAND]
	return pose - 1


func _actor(at: Vector2, pose: int, echo: bool, on_switch: bool) -> void:
	var foot := (at / GRID).round()
	if on_switch:
		foot.y -= roundf(ClockRun.PLATE_HEIGHT / GRID)
	var frame := _cell(absi(pose))
	var origin := Vector2i(frame % Layout.COLUMNS, frame / Layout.COLUMNS) * Layout.FRAME
	if echo:
		origin.y += cat_sheet.get_height() / 2
	draw_set_transform(offset + foot, 0, Vector2(signi(pose), 1))
	draw_texture_rect_region(cat_sheet, Rect2i(-Layout.FEET, Layout.FRAME), Rect2i(origin, Layout.FRAME))
	draw_set_transform(offset)


func _behind_glass() -> void:
	# The first helper's actual route is visible inside the clock before the reveal.
	var memory := run.winder
	if not memory or run.freed:
		return
	var i := run.memory_frame if run.room.rescue else memory.sample(run.frame_index())
	var travel := memory.feet[i] - memory.feet[-1]
	var foot := axle + Vector2(clampf(-15 + travel.x * 0.14, -16, 16), 15 + travel.y * 0.07)
	var pose := memory.frames[i]
	if i == memory.feet.size() - 1:
		pose = signi(pose) * Recording.idle_pose(int(age * 60))
	var frame := _cell(absi(pose))
	var tile := Vector2i(frame % Layout.COLUMNS, frame / Layout.COLUMNS)
	draw_set_transform(offset + foot.round(), 0, Vector2(signi(pose), 1))
	draw_texture_rect_region(SHADOW, Rect2i(-Layout.FEET, Layout.FRAME), Rect2i(tile * Layout.FRAME, Layout.FRAME))
	draw_set_transform(offset)


func _hardware(part: String, at: Vector2) -> void:
	var src: Rect2i = Layout.HARDWARE[part]
	draw_texture_rect_region(PARTS_SHEET, Rect2(at.round(), src.size), src)


func _clock_hand(angle: float, length: float, width: float) -> void:
	var shoulder := length - 5
	var shape := PackedVector2Array([
		Vector2(-10, 0), Vector2(-7, -2), Vector2(-4, -1), Vector2(3, -width),
		Vector2(shoulder - 3, -1), Vector2(shoulder, -width - 1),
		Vector2(length, 0), Vector2(shoulder, width + 1), Vector2(shoulder - 3, 1),
		Vector2(3, width), Vector2(-4, 1), Vector2(-7, 2),
	])
	draw_set_transform(offset + axle + Vector2.DOWN, angle)
	draw_colored_polygon(shape, P[0])
	draw_set_transform(offset + axle, angle)
	draw_colored_polygon(shape, P[10])
	draw_line(Vector2.ZERO, Vector2(length - 1, 0), P[11], 1)
	draw_circle(Vector2(shoulder, 0), 1.1, P[8])
	draw_set_transform(offset)


func _backdrop() -> void:
	draw_texture(scenery, axle - Layout.AXLE)
	_behind_glass()
	var turn := TAU * run.time / Recording.LENGTH
	if run.pulling_back:
		var remaining := float(run.memory_frame) / maxi(1, run.winder.feet.size() - 1)
		turn = TAU * run.release_frame / Recording.LENGTH * remaining
	_clock_hand(turn / 12.0 - 2.66, 22, 2)
	if run.room.clock_ride:
		var tip := run.hand_at(run.frame_index()) / GRID - axle
		_clock_hand(tip.angle(), tip.length(), 1)
	else:
		_clock_hand(turn - PI / 2, 32, 1)
	draw_circle(axle, 5, P[1])
	draw_circle(axle, 4, P[10])
	draw_circle(axle, 3, P[8])
	draw_circle(axle, 2, P[13])
	draw_rect(Rect2(axle - Vector2.ONE, Vector2.ONE), P[12])
	var spin := 0.0 if reduced else turn
	for hub in [Vector2(1, 123), Vector2(258, 174), Vector2(292, 159)]:
		draw_set_transform(offset + hub, spin if hub.x > 280 else -spin)
		_hardware("wheel", Vector2(-19, -19))
		draw_set_transform(offset)


func _stone(ledge: Vector3) -> void:
	var x := roundi(ledge.x / GRID)
	var y := roundi(ledge.y / GRID)
	var width := roundi((ledge.x + ledge.z) / GRID) - x
	var tile: Rect2i = Layout.HARDWARE.stone
	# Keep both corbels intact. Repeat the central stone without stretching it.
	var cap := 11
	var end := width - cap
	var left := Rect2i(tile.position.x, tile.position.y, cap, tile.size.y)
	var right := Rect2i(tile.end.x - cap, tile.position.y, cap, tile.size.y)
	draw_texture_rect_region(PARTS_SHEET, Rect2i(Vector2i(x, y), left.size), left)
	draw_texture_rect_region(PARTS_SHEET, Rect2i(Vector2i(x + end, y), right.size), right)
	for along in range(cap, end, 10):
		var span := mini(10, end - along)
		var clip := Rect2i(tile.position.x + 17, tile.position.y, span, 11)
		draw_texture_rect_region(PARTS_SHEET, Rect2i(Vector2i(x + along, y), clip.size), clip)


# A cyan cap, at the actual one-way collision plane, is a place to land.
func _cap(center: Vector2, width: float, lit := true) -> void:
	var size := roundi(width / GRID)
	var left := center.round() - Vector2(size / 2, 0)
	draw_rect(Rect2(left - Vector2.ONE, Vector2(size + 2, 5)), P[0])
	draw_rect(Rect2(left, Vector2(size, 3)), P[14] if lit else P[8])
	draw_rect(Rect2(left, Vector2(size, 1)), P[15] if lit else P[9])
	for x in [1, size - 3]:
		draw_rect(Rect2(left + Vector2(x, 1), Vector2(2, 2)), P[11] if lit else P[2])


func _lift() -> void:
	var lift := run.room.lift
	var top := roundf(lift.y / GRID)
	var base := roundf(run.room.low_stop / GRID)
	for x in [roundf(lift.x / GRID) + 3, roundf((lift.x + lift.z) / GRID) - 3]:
		draw_rect(Rect2(x - 1, top, 3, base - top + 5), P[0])
		draw_rect(Rect2(x, top, 1, base - top + 4), P[9])
		for y in range(int(top) + 6, int(base), 6):
			draw_rect(Rect2(x - 1, y, 3, 1), P[8])
		draw_circle(Vector2(x, top), 5, P[0])
		draw_circle(Vector2(x, top), 4, P[10])
		draw_circle(Vector2(x, top), 2, P[8])
	_stone(Vector3(lift.x, run.lift_y, lift.z))
	var center := Vector2(lift.x + lift.z / 2, run.lift_y) / GRID
	_cap(center, lift.z)


func _chain() -> void:
	var foot := (run.winder.feet[-1] / GRID).round()
	var wheel := Vector2(foot.x, 113)
	var end := axle + Vector2(0, 46)
	var active := run.tension > 0 and not run.pulling_back
	var metal: Color = MINT if active else P[9]
	draw_polyline(PackedVector2Array([foot, wheel, end]), P[0], 3)
	draw_dashed_line(foot, wheel, metal, 1, 3)
	draw_dashed_line(wheel, end, metal, 1, 3)
	draw_circle(wheel, 6, P[0])
	draw_circle(wheel, 5, metal)
	draw_circle(wheel, 3, P[8])
	draw_circle(wheel, 1, P[11])
	_hardware("switch", foot - Vector2(10, 4))
	if active and not reduced:
		var bead := wheel.lerp(end, fposmod(age, 1.0)).round()
		draw_rect(Rect2(bead - Vector2.ONE, Vector2(3, 3)), P[15])


func _circuit(index: int, pad: Vector2, door: Vector2, powered: bool) -> void:
	var side := -1 if door.x > pad.x else 1
	var socket := door + Vector2(20 * side, -9 - index * 9)
	var elbow := Vector2(198 - index * 6, 164 - index * 24)
	var line := PackedVector2Array([pad + Vector2(0, 8)])
	# Route the riser through the open shaft beside each landing.
	if run.room.lift.z > 0:
		socket = Vector2(roundf(run.room.lift.x / GRID) + 3, roundf(run.lift_y / GRID) + 6)
		elbow.x = socket.x - 9
	elif run.room.clock_ride:
		elbow.x = 88 if door.x < 160 else 235 - index * 6
	elif run.room.rescue or run.room.plates.size() == 1:
		elbow.x = 185
	if index == 1:
		line.append(pad + Vector2(0, 16))
		line.append(Vector2(92, pad.y + 16))
		line.append(Vector2(92, elbow.y))
	else:
		line.append(Vector2(pad.x, elbow.y))
	line.append(elbow)
	line.append(Vector2(elbow.x, socket.y))
	line.append(socket)
	var charge: Color = P[15] if powered else P[9]
	draw_polyline(line, P[0], 3.0)
	draw_polyline(line, charge, 1.0)
	var contact := pad + Vector2(0, 7)
	draw_rect(Rect2(contact - Vector2(2, 1), Vector2(5, 3)), P[1])
	draw_rect(Rect2(contact - Vector2(1, 0), Vector2(3, 2)), charge)
	draw_rect(Rect2(socket - Vector2(3, 3), Vector2(7, 7)), P[0])
	draw_rect(Rect2(socket - Vector2(2, 2), Vector2(5, 5)), P[9])
	draw_rect(Rect2(socket - Vector2(1, 1), Vector2(3, 3)), P[15] if powered else P[1])


func _machines() -> void:
	var door := (run.room.exit / GRID).round()
	if run.room.rescue and not run.freed:
		_chain()
	if run.room.lift.z > 0:
		_lift()
	for ledge in run.room.stone:
		_stone(ledge)
	_hardware("ivy", Vector2(10, 89))
	_hardware("ivy", Vector2(300, 133))
	_hardware("open" if run.door_open else "closed", door - Vector2(16, 41))
	for i in run.room.plates.size():
		var pad := (run.room.plates[i] / GRID).round()
		var on := bool(run.powered & (1 << i))
		_circuit(i, pad, door, on)
		_hardware("switch", pad - Vector2(10, 4 if on else 6))
		if on:
			draw_rect(Rect2(pad - Vector2(9, 2), Vector2(18, 3)), P[14])
			draw_rect(Rect2(pad - Vector2(9, 2), Vector2(18, 1)), P[15])
	if run.room.clock_ride:
		_cap(run.hand_at(run.frame_index()) / GRID, ClockRun.HAND_WIDTH, run.door_open)


func _draw_trail() -> void:
	for i in trail.size():
		var point := (trail[i] / GRID).round()
		if i % 2 == 0:
			draw_rect(Rect2(point, Vector2.ONE), P[11])


func _label(value: String, x: int, y: int, color: Color) -> void:
	var width := roundi(letters.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	var at := Vector2(clampi(x - width / 2, 2, 318 - width), y)
	draw_string(letters, at + Vector2.DOWN, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, P[0])
	draw_string(letters, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)


func _header() -> void:
	draw_rect(Rect2(0, 0, 320, 15), P[0])
	draw_rect(Rect2(0, 14, 320, 1), P[3])
	_label(run.room.title.to_upper(), 50, 11, P[12])
	if run.freed:
		_label("0.0s", 160, 11, MINT)
		return
	var seconds := (Recording.LENGTH - run.time) / 60.0
	_label("%.1fs" % seconds, 160, 11, P[11] if seconds > 2.0 else P[13])
	for x in [125, 195]:
		draw_rect(Rect2(x - 9, 7, 18, 1), P[8])
		draw_rect(Rect2(x - 1, 6, 3, 3), P[10])
	if run.room.rescue:
		return
	_label("ECHOES", 264, 11, P[15])
	for i in ClockRun.MAX_COPIES:
		var tint: Color = P[15] if run.history.size() > i else P[3]
		draw_rect(Rect2(287 + i * 11, 4, 7, 7), tint)
		draw_rect(Rect2(288 + i * 11, 5, 5, 5), P[14] if run.history.size() > i else P[0])


func _callout(value: String, at: Vector2, height: int) -> void:
	var point := (at / GRID).round() - Vector2(0, height)
	var width := ceili(letters.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	point.x = clampf(point.x, width / 2 + 3, 317 - width / 2)
	draw_rect(Rect2(point.x - width / 2 - 3, point.y - 9, width + 6, 12), P[0])
	_label(value, point.x, point.y, WHITE)


func _prompt(value: String, color: Color) -> void:
	var copy := value
	while copy.contains("   "):
		copy = copy.replace("   ", "  ")
	if letters.get_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 312:
		var split := copy.rfind(" ", copy.length() / 2)
		draw_rect(Rect2(0, 157, 320, 23), P[0])
		_label(copy.left(split), 160, 167, color)
		_label(copy.substr(split + 1), 160, 177, color)
	else:
		_label(copy, 160, 177, color)


func _hud() -> void:
	var start_age := age - entered
	_header()
	if notice_for > 0.0:
		_prompt(notice, GOLD)
	elif hint:
		_prompt(run.room.hint, WHITE)
	elif run.room.rescue:
		if run.freed:
			_prompt("Follow your first echo", GOLD)
		elif run.tension > 0 and not run.pulling_back:
			_prompt("Your first echo is still winding the clock.", WHITE)
		elif run.pulling_back or run.contacts:
			_prompt("Hold the switch. Let the clock unwind.", MINT)
		else:
			_prompt("You left someone behind.", WHITE)
	elif run.room.solid_echoes and run.room.plates.is_empty():
		if run.floor_index == 1:
			_prompt("Reach the door", GOLD)
		elif run.history.is_empty():
			_prompt("Move near the edge. E leaves a step to climb.", MINT)
		elif run.floor_index >= run.room.stone.size():
			if chapter == 4 and run.history.size() == 1:
				_prompt("E   Leave this echo on the first", MINT)
			elif chapter != 4 or run.floor_index == run.room.stone.size() + 1:
				_prompt("Jump to the balcony", GOLD)
			else:
				_prompt("SPACE   Climb the second echo", MINT)
		elif chapter == 4 and run.history.size() == 1:
			_prompt("E  Leave echo    Backspace  Undo    H  Hint", WHITE)
		else:
			_prompt("SPACE  Jump onto an echo   R  Retry   H  Hint", WHITE)
	elif run.room.clock_ride and run.door_open and not run.contacts:
		if run.floor_index == run.room.stone.size() + (run.history.size() if run.room.solid_echoes else 0):
			_prompt("Jump when the hand nears the door", GOLD)
		elif run.floor_index == 1:
			_prompt("Reach the door", GOLD)
		elif run.floor_index == -1 and run.pos.y < 260:
			_prompt("Land on the balcony", GOLD)
		elif run.time > 325 and run.floor_index == 0:
			_prompt("R   Retry the jump. Your echoes stay.", MINT)
		elif run.time >= 242 and run.floor_index == 0 and absf(run.pos.x - 480) <= 35:
			_prompt("SPACE   Jump onto the hand", GOLD)
		else:
			_prompt("Stand under the dial. Jump onto the hand.", MINT)
	elif run.room.lift.z > 0 and run.contacts:
		var action := (
			"Hold until the lift is down" if run.lift_y < run.room.low_stop else "Step off to raise the lift"
		)
		_prompt(action, GOLD)
	elif run.room.lift.z > 0 and run.floor_index >= 1:
		if run.floor_index == 1:
			_prompt("Reach the door", GOLD)
		elif run.lift_y <= run.room.lift.y + 32:
			_prompt("Jump to the balcony", GOLD)
		else:
			_prompt("Ride the lift to the balcony", MINT)
	elif run.room.lift.z > 0 and not run.history.is_empty():
		if not run.active:
			_prompt("Move to start. Jump on as the lift comes down.", MINT)
		elif run.lift_y == run.room.lift.y and run.reached_bottom and run.lift_stop == 0:
			_prompt("R   Try the lift again    Backspace   Change the echo", WHITE)
		else:
			_prompt("Wait for the lift, then jump aboard.   R   Retry", MINT)
	elif run.room.lift.z > 0 and not run.reached_bottom:
		_prompt("Lower the lift with the switch.   H   Hint", WHITE)
	elif run.room.lift.z > 0:
		_prompt("E   Save that route, then jump on the lift", MINT)
	elif run.contacts and not run.history.is_empty() and run.history[0].switches[-1] == run.contacts:
		_prompt("Your echo has this switch.   H   Hint", MINT)
	elif run.contacts and run.history.size() < 2:
		_callout("E  Leave echo", run.pos, 29)
		_prompt("Your echo will repeat this run.", MINT)
	elif run.door_open and run.room.door_mask != 0:
		_prompt("Reach the door", GOLD)
	elif chapter == 0 and not run.active and not run.history.is_empty():
		_prompt("Jump right. Your echo will hold the switch.", MINT)
	elif chapter == 0 and run.history.is_empty():
		_prompt("A  D   Move    SPACE   Jump    H   Hint", WHITE)
		if visited == 0 and start_age > 0.35:
			_callout("Stand here", run.room.plates[0], 14)
	else:
		_prompt("E   Leave echo    R   Retry    H   Hint    ESC   Pause", WHITE)


func _end_card() -> void:
	draw_rect(Rect2(Vector2.ZERO, Layout.SCREEN), P[0])
	if coda_time > 0.7:
		_label("CLOCKWORK REBELLION", 160, 81, GOLD)
	if coda_time > 2.1:
		_label("You both left. The clock kept ticking.", 160, 101, MINT)
		_label("SPACE   Play again", 160, 158, WHITE)


func _pause_controls() -> String:
	return "Backspace   Undo echo in play"


func _echoes() -> void:
	var tick := run.frame_index()
	if run.room.rescue and not run.freed:
		var memory := run.winder
		var i := run.memory_frame
		var winding := i == memory.feet.size() - 1
		var pose := memory.frames[i]
		if winding:
			pose = signi(pose) * Recording.idle_pose(int(age * 60))
		_actor(memory.feet[i], pose, true, winding)
	for echo in run.history:
		var i := echo.sample(tick)
		if not run.active and echo.feet[i].distance_to(run.pos) < 65.0:
			continue
		_actor(echo.feet[i], echo.pose(tick), true, echo.switches[i] != 0)
		if run.room.solid_echoes:
			_cap(run.echo_top(echo, tick) / GRID, ClockRun.ECHO_WIDTH)


func _draw() -> void:
	if not run:
		return
	if ending:
		_end_card()
		return
	# Keep the landing visible when the moving hand carries the cat above
	# the clock. The HUD stays pinned to its own rows.
	offset.y = maxf(0, 37 - roundf(run.pos.y / GRID))
	if offset.y > 0:
		draw_rect(Rect2(0, 0, 320, offset.y), P[1])
	draw_set_transform(offset)
	_backdrop()
	_machines()
	_echoes()
	if not reduced:
		_draw_trail()
	var pose := run.live_pose if run.active else run.facing * Recording.idle_pose(int((age - entered) * 60))
	_actor(run.pos, pose, false, run.contacts != 0)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 166, 320, 14), P[0])
	if stopped:
		_header()
		draw_rect(Rect2(38, 48, 244, 82), P[3])
		draw_rect(Rect2(39, 49, 242, 80), P[0])
		_label("TIME STANDS STILL", 160, 63, P[11])
		_label("ESC Resume   R Restart   F11 Fullscreen", 160, 80, P[12])
		var audio := "OFF" if settings.mute else "ON"
		var motion := "REDUCED" if reduced else "FULL"
		_label("M Sound %s   V Motion %s" % [audio, motion], 160, 93, P[15])
		_label("T Tick " + ("QUIET" if settings.quiet else "NORMAL") + "   H Hint in play", 160, 106, P[12])
		_label(_pause_controls(), 160, 119, P[12])
	else:
		_hud()
	if warp > 0 and not reduced:
		var border := roundi(warp * 3)
		draw_rect(Rect2(0, 0, 320, 180), P[14], false, border + 1)
	if blackout > 0:
		draw_rect(Rect2(0, 0, roundf(320 * blackout), 180), P[0])
