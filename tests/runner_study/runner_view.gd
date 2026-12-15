extends TowerView

const Layout := preload("res://tests/runner_study/layout.gd")
const ROOMS := [
	preload("res://tests/runner_study/art/belfry.png"),
	preload("res://tests/runner_study/art/hall.png"),
]
const PARTS_SHEET := preload("res://tests/runner_study/art/hardware.png")
const LETTERS := preload("res://tests/runner_study/art/m5x7.ttf")
const GRID := 3
const STEP := 56
const RUN := 1000
const AIR := 2000
const LAND := 3000
const P := Layout.PALETTE

# All four versions share the same action timings and feet.
const SOFT_LANDING := [26, 26, 27]
const SHORT_LANDING := [19, 18, 0]
const CAST := [
	{
		"name": "Watchmaker",
		"sheet": preload("res://tests/runner_study/art/watchmaker.png"),
		"landing": SOFT_LANDING,
		"blink": 28,
	},
	{
		"name": "Red scarf",
		"sheet": preload("res://tests/runner_study/art/courier.png"),
		"landing": SOFT_LANDING,
		"blink": 28,
	},
	{
		"name": "Bell collar",
		"sheet": preload("res://tests/runner_study/art/collar.png"),
		"landing": SHORT_LANDING,
		"blink": 28,
	},
	{
		"name": "Original",
		"sheet": preload("res://tests/runner_study/art/cat.png"),
		"landing": SHORT_LANDING,
		"blink": 5,
	},
]
const JUMP_CELLS := [18, 19, 20, 20, 21, 21, 22, 23, 24, 25, 24, 25]

var backdrop := 1
var runner := 0
var actor: Dictionary:
	get:
		return CAST[runner]

var letters := LETTERS.duplicate() as FontFile


func _ready() -> void:
	letters.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	letters.hinting = TextServer.HINTING_NONE
	letters.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	get_window().content_scale_size = Layout.SCREEN
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func change_runner(index: int) -> void:
	runner = index
	get_window().title = "Clockwork Rebellion    /    %s    /    Tab changes cat" % actor.name
	queue_redraw()


func _cell(pose: int) -> int:
	if pose >= LAND:
		return actor.landing[(pose - LAND) / 2]
	if pose >= AIR:
		return JUMP_CELLS[(pose - AIR) * JUMP_CELLS.size() / 100]
	if pose >= RUN:
		return 8 + (pose - RUN) * 10 / (STEP * 2)
	var idle := (pose - 1) / 8 % 8
	# Blink once in four tail sweeps, for one drawing.
	if idle == 5 and (pose - 1) / 64 % 4 == 2:
		return actor.blink
	return idle


func _clip(cell: int, ghost: bool) -> Rect2i:
	var tile := Vector2i(cell % Layout.COLUMNS, cell / Layout.COLUMNS)
	var origin := tile * Layout.FRAME
	if ghost:
		origin.y += actor.sheet.get_height() / 2
	return Rect2i(origin, Layout.FRAME)


func _actor(
	at: Vector2, signed_pose: int, track: Recording, ghost: bool, on_switch: bool, _opacity := 1.0
) -> void:
	if ghost and not run.active and at.distance_to(run.pos) < 65.0:
		return
	var pose := absi(signed_pose)
	if not run.active:
		pose = 1 + int((age - entered) * 60) % Recording.LENGTH
	elif ghost and run.frame_index() >= track.frames.size():
		pose = 1 + run.frame_index() - track.frames.size()
	var foot := (at / GRID).round()
	if on_switch:
		foot.y -= roundf(ClockRun.PLATE_HEIGHT / GRID)
	draw_set_transform(foot, 0, Vector2(signi(signed_pose), 1))
	draw_texture_rect_region(
		actor.sheet, Rect2i(-Layout.FEET, Layout.FRAME), _clip(_cell(pose), ghost)
	)
	draw_set_transform(Vector2.ZERO)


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
	draw_set_transform(Layout.AXLE + Vector2.DOWN, angle)
	draw_colored_polygon(shape, P[0])
	draw_set_transform(Layout.AXLE, angle)
	draw_colored_polygon(shape, P[10])
	draw_line(Vector2.ZERO, Vector2(length - 1, 0), P[11], 1)
	draw_circle(Vector2(shoulder, 0), 1.1, P[8])
	draw_set_transform(Vector2.ZERO)


func _backdrop() -> void:
	draw_texture(ROOMS[backdrop], Vector2.ZERO)
	var turn := TAU * run.time / Recording.LENGTH
	_clock_hand(turn / 12.0 - 2.66, 22, 2)
	_clock_hand(turn - PI / 2, 32, 1)
	draw_circle(Layout.AXLE, 5, P[1])
	draw_circle(Layout.AXLE, 4, P[10])
	draw_circle(Layout.AXLE, 3, P[8])
	draw_circle(Layout.AXLE, 2, P[13])
	draw_rect(Rect2(Layout.AXLE - Vector2.ONE, Vector2.ONE), P[12])
	var spin := 0.0 if reduced else turn
	for hub in [Vector2(1, 123), Vector2(258, 174), Vector2(292, 159)]:
		draw_set_transform(hub, spin if hub.x > 280 else -spin)
		_hardware("wheel", Vector2(-19, -19))
		draw_set_transform(Vector2.ZERO)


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


func _circuit(index: int, pad: Vector2, door: Vector2, powered: bool) -> void:
	# Two copper paths, each routed to its own lamp on the door jamb.
	var socket := door + Vector2(-20, -9 - index * 9)
	var elbow := Vector2(198 - index * 6, 164 - index * 24)
	var line := PackedVector2Array([pad + Vector2(0, 8)])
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
	var seconds := (Recording.LENGTH - run.time) / 60.0
	_label("%.1fs" % seconds, 160, 11, P[11] if seconds > 2.0 else P[13])
	for x in [125, 195]:
		draw_rect(Rect2(x - 9, 7, 18, 1), P[8])
		draw_rect(Rect2(x - 1, 6, 3, 3), P[10])
	_label("ECHOES", 264, 11, P[15])
	for i in ClockRun.MAX_COPIES:
		var tint: Color = P[15] if run.history.size() > i else P[3]
		draw_rect(Rect2(287 + i * 11, 4, 7, 7), tint)
		draw_rect(Rect2(288 + i * 11, 5, 5, 5), P[14] if run.history.size() > i else P[0])


func _word(value: String, at: Vector2, _size: int, color: Color, _outline := 5) -> void:
	var point := Vector2i((at / GRID).round())
	var shade: Color = P[15] if color == MINT else (P[11] if color == GOLD else P[12])
	var copy := value
	while copy.contains("   "):
		copy = copy.replace("   ", "  ")
	if letters.get_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 312:
		var split := copy.rfind(" ", copy.length() / 2)
		if split > 0:
			draw_rect(Rect2(0, 157, 320, 23), P[0])
			_label(copy.left(split), 160, 167, shade)
			_label(copy.substr(split + 1), 160, 177, shade)
			return
	if point.y < 160:
		# Keep the switch prompt clear of the winding key and the window lights.
		var width := ceili(letters.get_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		draw_rect(Rect2(point.x - width / 2 - 3, point.y - 14, width + 6, 12), P[0])
		_label(copy, point.x, point.y - 5, shade)
	else:
		_label(copy, point.x, 177, shade)


func _draw() -> void:
	if not run:
		return
	_backdrop()
	_machines()
	var tick := run.frame_index()
	for ghost in run.history:
		var frame := ghost.sample(tick)
		_actor(ghost.feet[frame], ghost.pose(tick), ghost, true, ghost.switches[frame] != 0)
	if not reduced:
		_draw_trail()
	_actor(run.pos, run.live_pose, run.recording, false, run.contacts != 0)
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
		_label("Tab Cat   B Backdrop", 160, 119, P[12])
	else:
		super._hud()
	if warp > 0 and not reduced:
		var border := roundi(warp * 3)
		draw_rect(Rect2(0, 0, 320, 180), P[14], false, border + 1)
	if blackout > 0:
		draw_rect(Rect2(0, 0, roundf(320 * blackout), 180), P[0])
