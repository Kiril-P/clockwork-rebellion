class_name TowerView
extends Node2D

const Guide := preload("res://game/lap_guide.gd")
const Layout := preload("res://game/clock_layout.gd")
const DUSK := preload("res://assets/art/dusk.png")
const BELL_COLLAR := preload("res://assets/art/collar.png")
const PARTS_SHEET := preload("res://assets/art/hardware.png")
const SHADOW := preload("res://assets/art/winder.png")
const LETTERS := preload("res://assets/art/m5x7.ttf")
const Action := TowerKeys.Action
const GRID := 3
const RING_SECONDS := 0.48
const RETRY_SECONDS := 0.2
const LAST_TICK := 2.1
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
var machine_time := 0.0
var warp := 0.0
var resonance := 0.0
var handing_off := false
var retry_left := 0.0
var snap_at := Vector2.ZERO
var rewind_path: Recording
var rewind_end := 0
var entered := 0.0
var still_for := 0.0
var notice := ""
var notice_for := 0.0
var hint_level := 0
var stopped := false
var menu := TowerMenu.new()
var settings: Keepsake
var reduced: bool:
	get:
		return settings.reduced
var chapter := 0
var blackout := 0.0
var trail: Array[Vector2] = []
var prior_pos := Vector2.ZERO
var opening := false
var ending := false
var coda_time := 0.0


func show_room(sim: ClockRun, index: int) -> void:
	run = sim
	chapter = index
	axle = (ClockRun.HAND_AXLE / GRID).round() if run.room.clock_ride and not opening else Layout.AXLE
	entered = age
	still_for = 0.0
	notice_for = 0.0
	hint_level = 0
	warp = 0.0
	resonance = 0.0
	handing_off = false
	retry_left = 0.0
	rewind_path = null
	trail.clear()
	prior_pos = run.pos
	queue_redraw()


func flash(text: String, seconds := 1.8) -> void:
	notice = text
	notice_for = seconds


func effect(name: String) -> void:
	if name in ["toll", "answer", "handoff"]:
		resonance = 1.0
		notice_for = 0.0
		hint_level = 0
		handing_off = name == "handoff"
	elif name in ["rewind", "fall", "keep"]:
		resonance = 0.0
		handing_off = false
		warp = 1.0 if name == "keep" else 0.0
	if name not in ["handoff", "keep", "rewind", "fall"]:
		return
	notice_for = 0
	entered = age
	still_for = 0.0
	hint_level = 0
	prior_pos = run.pos
	trail.clear()
	retry_left = RETRY_SECONDS if name in ["rewind", "fall"] else 0.0
	rewind_path = null
	if name == "rewind":
		snap_at = (run.pos / GRID).round()
	elif name == "fall":
		var message := Guide.recovery(run, settings.keys)
		if message:
			flash(message, 1.45)
		if not run.recording.feet.is_empty():
			rewind_path = run.recording
	if rewind_path:
		# Skip time spent waiting on the switch in the flashback only.
		var feet := rewind_path.feet
		rewind_end = feet.size() - 1
		while rewind_end > 0 and feet[rewind_end - 1] == feet[-1]:
			rewind_end -= 1


func animate(dt: float) -> void:
	age += dt
	still_for = still_for + dt if run.active and run.pos.distance_to(prior_pos) <= 10 else 0.0
	if not reduced and not run.freed:
		machine_time += dt
	if run.active and run.time == 1:
		notice_for = 0
	notice_for = maxf(0, notice_for - dt)
	warp = maxf(0, warp - dt * 3.6)
	resonance = maxf(0, resonance - dt / RING_SECONDS)
	if handing_off and run.active:
		resonance = 0.0
	if resonance == 0:
		handing_off = false
	retry_left = maxf(0, retry_left - dt)
	if reduced or run.active or retry_left == 0:
		rewind_path = null
		retry_left = 0.0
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


func _actor(at: Vector2, pose: int, echo: bool, on_switch: bool, preview := false) -> void:
	var foot := (at / GRID).round()
	if on_switch:
		foot.y -= roundf(ClockRun.PLATE_HEIGHT / GRID)
	var frame := _cell(absi(pose))
	var origin := Vector2i(frame % Layout.COLUMNS, frame / Layout.COLUMNS) * Layout.FRAME
	if echo:
		origin.y += cat_sheet.get_height() / 2
	draw_set_transform(offset + foot, 0, Vector2(signi(pose), 1))
	if preview:
		# Stripes stay on the pixel grid. Only a filled cat has weight.
		for y in range(1, Layout.FRAME.y - 1, 3):
			var row := Rect2i(0, y, Layout.FRAME.x, 2)
			draw_texture_rect_region(cat_sheet, Rect2i(row.position - Layout.FEET, row.size),
				Rect2i(origin + row.position, row.size))
	else:
		draw_texture_rect_region(cat_sheet, Rect2i(-Layout.FEET, Layout.FRAME), Rect2i(origin, Layout.FRAME))
	draw_set_transform(offset)


func _behind_glass() -> void:
	# The first helper's actual route is visible inside the clock before the reveal.
	var memory := run.winder
	if not memory or run.freed:
		return
	# First a glimpse at the bell, then a silhouette, finally a face.
	if chapter < 6 and not handing_off and not run.strikes and not run.finished:
		return
	if chapter < 12 and not run.active and not handing_off:
		return
	var i := run.memory_frame if run.room.rescue else memory.sample(run.frame_index())
	_memory_shadow(memory, i, int(age * 60))


func _memory_shadow(memory: Recording, i: int, tick: int) -> void:
	var travel := memory.feet[i] - memory.feet[-1]
	var foot := axle + Vector2(clampf(-15 + travel.x * 0.14, -16, 16), 15 + travel.y * 0.07)
	var pose := memory.frames[i]
	if i == memory.feet.size() - 1:
		pose = signi(pose) * Recording.idle_pose(tick)
	_shadow(foot, pose)


func _shadow(foot: Vector2, pose: int) -> void:
	var frame := _cell(absi(pose))
	var tile := Vector2i(frame % Layout.COLUMNS, frame / Layout.COLUMNS)
	draw_set_transform(offset + foot.round(), 0, Vector2(signi(pose), 1))
	draw_texture_rect_region(SHADOW, Rect2i(-Layout.FEET, Layout.FRAME), Rect2i(tile * Layout.FRAME, Layout.FRAME))
	var looks_back := chapter >= 18 or (chapter >= 12 and run.strikes > 0)
	if (opening or ending or looks_back) and frame < 8:
		draw_rect(Rect2(-2, -14, 2, 1), P[6])
		draw_rect(Rect2(2, -14, 2, 1), MINT)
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


func _bell_light() -> void:
	var light := MINT if handing_off else GOLD
	if reduced or resonance <= 0:
		return
	var radius := 42 + roundi((1.0 - resonance) * 11)
	var rim: Color = P[14] if handing_off else P[10]
	if resonance > 0.55:
		rim = light
	for side in [-1, 1]:
		var start := 0.0 if side == 1 else PI
		draw_arc(axle, radius, start - 1.4, start + 1.4, 80, rim, 1)
	if handing_off:
		# The bells are painted into the Dusk backdrop, which shifts with the axle.
		for bell in [Vector2(11, 42), Vector2(309, 54)]:
			var origin: Vector2 = bell + axle - Layout.AXLE
			for side in [-1, 1]:
				var angle := 0.0 if side == 1 else PI
				for wave in [0, 5]:
					var r: int = 11 + wave + roundi(9 * (1.0 - resonance))
					draw_arc(origin, r, angle - 0.68, angle + 0.68, 20, rim, 1)


func _backdrop() -> void:
	draw_texture(scenery, axle - Layout.AXLE)
	var lit := chapter + int(run.finished)
	_wake(lit, machine_time)
	_behind_glass()
	var turn := TAU * run.time / Recording.LENGTH
	if run.pulling_back:
		var remaining := float(run.memory_frame) / maxi(1, run.winder.feet.size() - 1)
		turn = TAU * run.release_frame / Recording.LENGTH * remaining
	var short_angle := turn - PI / 2 if run.room.hand_waits else turn / 12.0 - 2.66
	_clock_hand(short_angle, 22, 2)
	if run.room.clock_ride:
		var tip := run.hand_at(run.frame_index()) / GRID - axle
		_clock_hand(tip.angle(), tip.length(), 1)
	else:
		_clock_hand(turn - PI / 2, 32, 1)
	_bell_light()
	_hub_and_gears(machine_time * TAU / 10.0)


func _wake(lit: int, elapsed: float) -> void:
	if lit == 0:
		return
	# More windows wake on each side as the cat climbs the four floors.
	for i in mini(12, lit / 2):
		var window := Vector2(47 + (i % 3) * 3, 90 + (i / 6) * 5)
		if i % 2:
			window.x = 320 - window.x
		draw_rect(Rect2(window + axle - Layout.AXLE, Vector2(1, 2)), GOLD if i < 6 else MINT)
	for i in (0 if run.freed else lit / 2):
		var x := 38 + (i * 43) % 244
		var y := 144 - (i * i * 7 + int(elapsed * (5 + i % 4))) % 119
		draw_rect(Rect2(x, y, 1, 2), P[10] if i % 2 else P[7])
	if lit >= 6:
		_winch(23, 1, elapsed)
	if lit >= 12:
		_winch(296, -1, elapsed)


func _winch(x: int, direction: int, elapsed: float) -> void:
	var link := posmod(int(elapsed * 12) * direction, 7)
	for y in range(8 + link, 127, 7):
		draw_rect(Rect2(x - 2, y, 5, 6), P[0])
		draw_rect(Rect2(x - 1, y, 3, 5), P[9])
		draw_rect(Rect2(x, y + 1, 1, 3), P[1])
		draw_rect(Rect2(x, y + 4, 1, 3), P[10])
	var hub := Vector2(x, 128)
	draw_set_transform(offset + hub, direction * elapsed * TAU / 8.0)
	_hardware("wheel", Vector2(-19, -19))
	draw_set_transform(offset)
	draw_circle(hub, 5, P[0])
	draw_circle(hub, 4, P[14])
	draw_circle(hub, 3, MINT)
	draw_rect(Rect2(x - 1, 127, 1, 1), WHITE)


func _hub_and_gears(turn: float) -> void:
	draw_circle(axle, 5, P[1])
	draw_circle(axle, 4, P[10])
	draw_circle(axle, 3, P[8])
	draw_circle(axle, 2, P[13])
	draw_rect(Rect2(axle - Vector2.ONE, Vector2.ONE), P[12])
	var spin := 0.0 if reduced else turn
	var in_room := not opening and not ending and menu.page in [TowerMenu.Page.NONE, TowerMenu.Page.PAUSE]
	var left := Vector2(-4, 154) if in_room and chapter >= 6 else Vector2(1, 123)
	var margin := Vector2(19, 13) if not in_room or chapter >= 12 else Vector2.ZERO
	for hub in [left, Vector2(258, 174) + margin, Vector2(292, 159) + margin]:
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
	if run.room.ferry_stop > 0:
		var y := roundf(lift.y / GRID) + 7
		var left := Vector2(roundf((lift.x + lift.z / 2) / GRID), y)
		var right := Vector2(roundf((run.room.ferry_stop + lift.z / 2) / GRID), y)
		draw_line(left, right, P[0], 3)
		draw_dashed_line(left, right, MINT if run.powered & 1 else P[9], 1, 3)
		for point in [left, right]:
			draw_circle(point, 4, P[0])
			draw_circle(point, 3, P[9])
			draw_circle(point, 1, GOLD)
	else:
		_guides(lift)
	_stone(Vector3(run.lift_x, run.lift_y, lift.z))
	_cap(Vector2(run.lift_x + lift.z / 2, run.lift_y) / GRID, lift.z)


func _guides(lift: Vector3) -> void:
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
	var socket := door + Vector2(20 * side, -7 - index * 6)
	var base := 169 - 6 * index
	var riser := 98 if door.x < 160 else 222
	if socket.y > axle.y + 43:
		riser = 187 if door.x > pad.x else 198
	riser -= side * index * 5
	if run.room.introduction or run.room.rescue:
		riser = roundi(socket.x)
	var line := PackedVector2Array([pad + Vector2(0, 7)])
	# The wire runs under the masonry and climbs outside the clock.
	if index == 0 and run.room.ferry_stop > 0:
		var lift := run.room.lift
		socket = Vector2(roundf((lift.x + lift.z / 2) / GRID), roundf(lift.y / GRID) + 7)
		riser = roundi(socket.x)
	elif run.room.lift.z > 0 and index == 0:
		socket = Vector2(roundf(run.room.lift.x / GRID) + 3, roundf(run.lift_y / GRID) + 6)
		riser = roundi(socket.x) - 9
	if pad.y < 115:
		# Take a high switch directly to the nearest shaft.
		var shaft := pad.x + 37 if pad.x < 90 else pad.x
		line.append(Vector2(pad.x, pad.y + 16))
		line.append(Vector2(shaft, pad.y + 16))
		line.append(Vector2(shaft, base))
	else:
		line.append(Vector2(pad.x, base))
	line.append(Vector2(riser, base))
	line.append(Vector2(riser, socket.y))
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


func _spring() -> void:
	var pad := (run.room.bell_zone.get_center() / GRID).round()
	var edge := (Vector2(run.room.stone[2].x, run.room.stone[2].y) / GRID).round()
	var elbow := edge.x - 16
	var wire := PackedVector2Array([
		pad, pad + Vector2(0, 7), Vector2(elbow, pad.y + 7),
		Vector2(elbow, edge.y + 5), edge + Vector2(0, 5)
	])
	draw_polyline(wire, P[0], 3.0)
	draw_polyline(wire, MINT if run.door_open else P[8], 1.0)
	_hardware("switch", pad - Vector2(10, 4 if run.door_open else 6))
	if run.door_open:
		draw_rect(Rect2(pad - Vector2(9, 2), Vector2(18, 3)), P[14])
		draw_rect(Rect2(pad - Vector2(9, 2), Vector2(18, 1)), MINT)
	for i in 3:
		var lamp := edge - Vector2(5, 6 + i * 7)
		var lit := run.door_open or i < run.history.size()
		var aboard := i == run.history.size() and (run.riding_stack() or run.strikes > 0)
		draw_circle(lamp, 3, P[0])
		draw_circle(lamp, 2, MINT if lit else GOLD if aboard else P[8])
		if lit or aboard:
			draw_rect(Rect2(lamp - Vector2.ONE, Vector2.ONE), WHITE)


func _door(foot: Vector2) -> void:
	var part := "open" if run.door_open else "closed"
	var region: Rect2i = Layout.HARDWARE[part]
	var height := mini(region.size.y, int(foot.y) - 16)
	var top := foot - Vector2(16, height)
	if height == region.size.y:
		_hardware(part, top)
		return
	# Keep the keystone and the threshold at native pixel size. Only
	# shorten the uprights where the arch would reach into the timer.
	var cap := Rect2i(region.position, Vector2i(region.size.x, 16))
	var base := Rect2i(region.position + Vector2i(0, 57 - height), Vector2i(region.size.x, height - 16))
	draw_texture_rect_region(PARTS_SHEET, Rect2(top, cap.size), cap)
	draw_texture_rect_region(PARTS_SHEET, Rect2(top + Vector2(0, 16), base.size), base)


func _switch(index: int) -> void:
	var pad := (run.room.plates[index] / GRID).round()
	var on := bool(run.powered & (1 << index))
	var width := roundi(2 * run.room.plate_half_width / GRID)
	var left := pad - Vector2(width / 2, 2 if on else 4)
	var wired := run.room.bell_zone.has_area() or run.room.rescue
	var metal: Color = WHITE if wired else GOLD
	draw_rect(Rect2(left - Vector2.ONE, Vector2(width + 2, 6)), P[0])
	draw_rect(Rect2(left, Vector2(width, 4)), P[3] if wired else P[8])
	draw_rect(Rect2(left, Vector2(width, 2)), MINT if on else metal)
	for x in range(3, width - 2, 5):
		var stud: Color = P[6] if wired else P[10]
		draw_rect(Rect2(left + Vector2(x, 1), Vector2(2, 2)), P[14] if on else stud)
	if wired:
		draw_rect(Rect2(pad - Vector2(4, 3), Vector2(8, 6)), P[0])
		draw_rect(Rect2(pad - Vector2(3, 2), Vector2(6, 4)), MINT if on else P[5])
	for x in [0, width - 2]:
		draw_rect(Rect2(left + Vector2(x, 1), Vector2(2, 2)), P[4] if wired else P[9])


func _machines() -> void:
	var door := (run.room.exit / GRID).round()
	if run.room.rescue and not run.freed:
		_chain()
	for i in run.room.plates.size():
		var pad := (run.room.plates[i] / GRID).round()
		var latched := run.room.backwards and run.door_open
		_circuit(i, pad, door, latched or bool(run.powered & (1 << i)))
	if run.room.lift.z > 0:
		_lift()
	for ledge in run.room.stone:
		_stone(ledge)
	if run.room.bell_zone.has_area() and run.trigger() in [ClockRun.Trigger.STAND, ClockRun.Trigger.JUMP]:
		var zone := run.gold_strip()
		var left := (zone.position / GRID).round()
		var width := roundf(zone.size.x / GRID)
		if run.room.catch_jump:
			draw_rect(Rect2(left, Vector2(width, 5)), P[0])
			draw_rect(Rect2(left, Vector2(width, 4)), P[10])
			for x in range(3, int(width) - 1, 5):
				draw_rect(Rect2(left + Vector2(x, 2), Vector2(2, 2)), P[8])
				if not reduced and not run.active:
					var height := int(age * 18 + x) % 12
					if height < 7:
						draw_rect(Rect2(left + Vector2(x, -height - 2), Vector2.ONE), GOLD)
			for x in range(5, int(width) - 3, 10):
				for j in 3:
					draw_rect(Rect2(left + Vector2(x - j, j - 4), Vector2(1 + 2 * j, 1)), GOLD)
		else:
			draw_rect(Rect2(left, Vector2(width, 3)), P[8])
			for x in range(3, int(width) - 2, 5):
				draw_rect(Rect2(left + Vector2(x, 1), Vector2(2, 1)), P[10])
		draw_rect(Rect2(left, Vector2(width, 1)), GOLD)
		for edge in [left, left + Vector2(width, 0)]:
			draw_rect(Rect2(edge - Vector2(1, 3), Vector2(3, 4)), P[8])
			draw_rect(Rect2(edge - Vector2(0, 3), Vector2(1, 3)), GOLD)
	if run.room.stack_ride:
		_spring()
		_hardware("ivy", Vector2(20, 110))
		_hardware("ivy", Vector2(271, 69))
	else:
		_hardware("ivy", Vector2(10, 89))
		_hardware("ivy", Vector2(300, 133))
	_door(door)
	for i in run.room.plates.size():
		_switch(i)
	if run.room.clock_ride:
		_cap(run.hand_at(run.frame_index()) / GRID, run.hand_width, run.room.hand_waits or run.door_open)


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
	if run.finished:
		_label("CLEAR", 160, 11, MINT)
	elif handing_off:
		_label("ECHO MADE", 160, 11, MINT)
	elif run.strikes > 0:
		_label("BELL %d/%d" % [run.strikes, run.bell_count()], 160, 11, GOLD)
	elif not run.active:
		_label("READY", 160, 11, GOLD)
	else:
		var seconds := (Recording.LENGTH - run.time) / 60.0
		_label("%.1fs" % seconds, 160, 11, GOLD if seconds > 2.0 else P[13])
	for x in [122, 198]:
		draw_rect(Rect2(x - 5, 7, 10, 1), P[8])
		draw_rect(Rect2(x - 1, 6, 3, 3), P[10])
	if not run.room.rescue:
		_label("ECHO %d/%d" % [run.history.size(), run.room.bells.size()], 232, 11, MINT)
	var key := TowerKeys.short_name(settings.keys.codes[Action.HINT])
	_label(key + " Hint", 286, 11, WHITE)


# Only bells record. The dots are the number of tolls needed here.
func _bell(at: Vector2, ringing: bool) -> void:
	var center := (at / GRID).round() - Vector2(0, 38 if run.room.catch_jump else 31)
	if ringing and not reduced:
		center.x += roundf(2 * resonance * sin(resonance * TAU))
	var x := int(center.x)
	var y := int(center.y)
	draw_rect(Rect2(x - 1, y - 7, 3, 3), P[9])
	const BRASS := [1, 3, 4, 4, 4, 4, 5, 6, 6]
	for j in BRASS.size():
		var w: int = BRASS[j]
		draw_rect(Rect2(x - w - 1, y + j - 6, 2 * w + 3, 4), P[0])
	for j in BRASS.size():
		var w: int = BRASS[j]
		draw_rect(Rect2(x - w, y + j - 5, w * 2 + 1, 1), P[10] if j != 7 else P[8])
		draw_rect(Rect2(x - w, y + j - 5, w + 1, 1), GOLD)
	draw_rect(Rect2(x - 6, y + 3, 13, 1), GOLD)
	draw_rect(Rect2(x - 1, y + 5, 3, 2), P[10])
	draw_rect(Rect2(x - 3, y - 2, 1, 3), WHITE)
	for side in [-1, 1]:
		var radius := 8 if not ringing or reduced else 9 + int(resonance * 4)
		draw_rect(Rect2(x + radius * side, y - 2, 1, 4), WHITE if ringing else P[10])
	var count := run.bell_count()
	for j in count:
		var dot := Vector2(x + j * 7 - (count - 1) * 3, y - 12)
		var lit := ringing and j < run.strikes
		draw_rect(Rect2(dot - Vector2(3, 3), Vector2(7, 7)), P[0])
		draw_rect(Rect2(dot - Vector2(2, 2), Vector2(5, 5)), GOLD if lit else P[9])
		draw_rect(Rect2(dot - Vector2.ONE, Vector2(3, 3)), WHITE if lit else P[1])


func _key(action: int, x: int, y: int, arrow := 0) -> void:
	var key := TowerKeys.short_name(settings.keys.codes[action])
	var width := roundi(letters.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	var half := maxi(9, width / 2 + 5)
	x = clampi(x, half + 10, 310 - half)
	draw_rect(Rect2(x - half - 1, y - 11, 2 * half + 2, 16), P[0])
	draw_rect(Rect2(x - half, y - 10, 2 * half, 14), P[8])
	draw_rect(Rect2(x - half, y - 10, 2 * half, 12), GOLD)
	draw_string(letters, Vector2(x - width / 2, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, P[0])
	if arrow:
		for j in 4:
			for side in [-1, 1]:
				draw_rect(Rect2(x + (half + 7 - j) * arrow, y - 4 + j * side, 2, 1), GOLD)


func _markers() -> void:
	if run.finished or rewind_path or run.freed or run.room.rescue:
		return
	var room := run.room
	var action := run.trigger()
	if action == ClockRun.Trigger.STAND:
		if room.bell_zone.has_area():
			_bell(run.gold_strip().get_center(), run.strikes > 0)
		else:
			for i in room.plates.size():
				if not run.plate_recorded(i):
					_bell(room.plates[i], run.strikes > 0 and bool(run.contacts & (1 << i)))
	elif action == ClockRun.Trigger.JUMP and run.strikes == 0:
		_bell(run.gold_strip().get_center(), false)
	elif action == ClockRun.Trigger.RIDE:
		# The second bell travels with the runner. Ring it by staying aboard.
		_bell(run.echo_top(run.history.back(), run.frame_index()), run.strikes > 0)
	if hint_level or notice_for > 0:
		return
	if room.introduction and not run.active:
		if run.history.is_empty():
			_key(Action.LEFT, 78, 137, -1)
		else:
			_key(Action.RIGHT, 198, 137, 1)
	elif action == ClockRun.Trigger.RIDE and not run.active:
		_key(Action.JUMP, roundi(run.pos.x / GRID), roundi(run.pos.y / GRID) - 27)
	elif chapter == 1 and room.solid_echoes and not room.catch_jump:
		if not run.active:
			_key(Action.RIGHT if action == ClockRun.Trigger.STAND else Action.JUMP, 104, 133, 1)
		elif run.echo_underfoot() >= 0:
			_key(Action.JUMP, roundi(run.pos.x / GRID) - 49, roundi(run.pos.y / GRID) - 6, 1)
	elif room.low_stop > 0 and run.floor_index == room.stone.size() and run.lift_y == room.lift.y:
		_key(Action.JUMP, roundi(run.pos.x / GRID) - 49, roundi(run.pos.y / GRID) - 6, 1)
	elif action == ClockRun.Trigger.JUMP and run.floor_index >= 0 and run.gold_strip().has_point(run.pos):
		_key(Action.JUMP, roundi(run.pos.x / GRID), roundi(run.pos.y / GRID) - 62)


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
		draw_rect(Rect2(0, 166, 320, 14), P[0])
		_label(copy, 160, 177, color)


func _hint_index() -> int:
	# The last clue is for the crossing. Skip instructions for switches
	# and jumps the player has already recorded.
	if run.freed or (not run.room.rescue and not run.bell_count()):
		return run.room.hints.size() - 1
	return run.history.size() + hint_level - 1


func _has_more_hints() -> bool:
	return _hint_index() < run.room.hints.size() - 2


func next_hint() -> void:
	if hint_level and not _has_more_hints():
		hint_level = 0
	else:
		hint_level += 1
	notice_for = 0


func _held_input() -> bool:
	var keys := settings.keys
	return keys.pressed(Action.LEFT) or keys.pressed(Action.RIGHT) or keys.pressed(Action.JUMP)


func _hud() -> void:
	if run.finished:
		return
	if hint_level:
		var action := "  More" if _has_more_hints() else "  Close"
		draw_rect(Rect2(0, 0, 320, 15), P[0])
		_label(run.room.title, 160, 11, GOLD)
		_label(TowerKeys.short_name(settings.keys.codes[Action.HINT]) + action, 282, 11, P[7])
		_prompt(run.room.hints[_hint_index()], WHITE)
	elif notice_for > 0.0:
		_prompt(notice, GOLD)
	elif run.freed:
		_prompt("You can go now.", WHITE)
	elif run.active:
		var left := Recording.LENGTH - run.time
		if left <= ClockRun.BEAT * 3 and not run.room.rescue:
			_label("%.1f" % (left / 60.0), 160, 177, GOLD)
		elif still_for >= 2.5:
			var missed := not run.history.is_empty() and run.time > run.history[-1].feet.size()
			if missed and not run.door_open and run.bell_count() == 0:
				_prompt(Guide.change_route(settings.keys), WHITE)
			else:
				_label(Guide.hint_key(settings.keys), 160, 177, P[7])
	elif age - entered > 1.3 and _held_input():
		_prompt("Release, then move or jump.", WHITE)
	elif age - entered > 4.0:
		_prompt(Guide.hint_key(settings.keys), P[7])
	elif run.history.is_empty() and not run.room.introduction and age - entered < 2.4:
		_label(run.room.title, 160, 177, P[7])


func _title() -> void:
	const NAME := "CLOCKWORK REBELLION"
	var width := roundi(letters.get_string_size(NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x)
	var at := Vector2(160 - width / 2, 142)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2(0, 3)]:
		draw_string(letters, at + d, NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, P[0])
	draw_string(letters, at + Vector2(0, 2), NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, P[8])
	draw_string(letters, at, NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, GOLD)


func _opening_shadow(tick: int) -> void:
	# Two steps across the dial, then a pause to look back at the cat.
	var phase := tick % 240
	var direction := -1 if phase < 120 else 1
	var walk := clampi(phase % 120 - 42, 0, 50)
	var x := 160 + direction * (walk * 0.6 - 15)
	var pose := 9 + (walk / 3) % 10 if walk > 0 and walk < 50 else Recording.idle_pose(tick)
	_shadow(Vector2(x, 79), direction * pose)


func _tower_card() -> void:
	# The room and its ten-second recording stay still behind the title.
	var elapsed := age if opening else maxf(0.0, coda_time - LAST_TICK)
	var tick := 0 if reduced else int(elapsed * 60)
	var turn := TAU * (tick + 390) / Recording.LENGTH
	draw_texture(scenery, Vector2.ZERO)
	if opening:
		_opening_shadow(tick)
	elif coda_time >= LAST_TICK:
		var memory := run.winder
		var frame := memory.feet.size() - 1 if reduced else memory.sample(tick)
		_memory_shadow(memory, frame, tick)
	_clock_hand(turn / 12.0 - 2.66, 22, 2)
	_clock_hand(turn - PI / 2, 32, 1)
	_hub_and_gears(turn)
	_stone(Vector3(-12, 312, 258))
	_stone(Vector3(723, 312, 252))
	_hardware("ivy", Vector2(56, 109))
	_hardware("ivy", Vector2(245, 109))
	_hardware("open", Vector2(252, 63))
	if opening:
		_actor(Vector2(205, 312), Recording.idle_pose(tick), false, false)
		_title()
		menu.draw_card(self)
	elif coda_time < LAST_TICK:
		_label("You both left.", 160, 142, GOLD)
	else:
		_label("You both left. The clock kept ticking.", 160, 142, MINT)
		menu.draw_card(self)


func _end_card() -> void:
	draw_rect(Rect2(Vector2.ZERO, Layout.SCREEN), P[0])
	if coda_time < 0.7:
		return
	if run.room.rescue:
		_tower_card()
		return
	_label("CLOCKWORK REBELLION", 160, 81, GOLD)
	if coda_time >= LAST_TICK:
		var line := "You caught yourself." if run.room.lower_runway else "Behind the glass, a fourth bell."
		if run.room.stack_ride:
			line = "Three cats. One jump."
		_label(line, 160, 101, MINT)
		_label("SPACE   Play again", 160, 158, WHITE)


func _pause_controls() -> String:
	var keys := settings.keys
	return "%s  Retry with echoes     %s  Undo last echo" % [
		TowerKeys.short_name(keys.codes[Action.RETRY]), TowerKeys.short_name(keys.codes[Action.UNDO])
	]


func _echoes() -> void:
	var tick := run.frame_index()
	if run.room.mirror and run.history.is_empty():
		var glass := Recording.reflect(run.pos)
		if absf(glass.x - run.pos.x) > 48:
			var aligned := run.room.plate_mask(glass) != 0
			_actor(glass, -run.live_pose, true, aligned, true)
			if aligned:
				var center := (glass / GRID).round()
				for side in [-1, 1]:
					draw_rect(Rect2(center + Vector2(8 * side, -6), Vector2(2, 4)), MINT)
	if run.room.rescue and not run.freed:
		var memory := run.winder
		var i := run.memory_frame
		var winding := i == memory.feet.size() - 1
		var pose := memory.frames[i]
		if winding:
			pose = signi(pose) * Recording.idle_pose(int(age * 60))
		_actor(memory.feet[i], pose, true, winding)
	for echo in run.history:
		if not run.active:
			_preview(echo)
			# Most routes start inside the live cat. Never draw a second
			# silhouette there or move a helper when the player starts.
			if run.pos.distance_to(echo.feet[0]) < 30:
				continue
		var i := echo.sample(tick)
		_actor(run.echo_feet(echo, tick), echo.pose(tick), true, echo.switches[i] != 0)
		if run.room.solid_echoes and run.can_ride(echo, tick):
			_cap(run.echo_top(echo, tick) / GRID, ClockRun.ECHO_WIDTH)


func _preview(echo: Recording) -> void:
	# Plot the finished playback so mirror rooms and rewinds tell the truth.
	# Spacing by distance skips every frame spent standing on a switch.
	var last := echo.feet[0]
	var end := echo.feet.size() - 1
	var elapsed := int((age - entered) * 60)
	var playhead := elapsed % (echo.feet.size() + 30)
	var hold := 0
	for tick in echo.feet.size():
		var feet := run.echo_feet(echo, tick)
		if run.room.bell_zone.has_area() and echo.switches[tick]:
			hold += 1
			if hold == ClockRun.BEAT:
				var stop := (feet / GRID).round() - Vector2(0, 15)
				draw_rect(Rect2(stop - Vector2(6, 6), Vector2(13, 12)), P[0])
				for x in [-3, 1]:
					draw_rect(Rect2(stop + Vector2(x, -3), Vector2(2, 6)), MINT)
		else:
			hold = 0
		if feet.distance_squared_to(last) < 400:
			continue
		last = feet
		var point := (feet / GRID).round() - Vector2(1, 5)
		var lit := not reduced and playhead >= tick and playhead < tick + 10
		draw_rect(Rect2(point - Vector2.ONE, Vector2(5, 4)), P[0])
		draw_rect(Rect2(point, Vector2(3, 2 if lit else 1)), MINT if lit else P[14])
	if not reduced and run.history.size() == 1 and run.pos.distance_to(echo.feet[0]) < 30:
		var i := echo.sample(playhead)
		var feet := run.echo_feet(echo, i)
		if feet.distance_to(run.pos) > 48:
			_actor(feet, echo.pose(playhead), true, echo.switches[i] != 0, true)
	elif not reduced and playhead <= end:
		var bead := (run.echo_feet(echo, playhead) / GRID).round() - Vector2(0, 5)
		draw_rect(Rect2(bead - Vector2(2, 2), Vector2(5, 5)), P[0])
		draw_rect(Rect2(bead - Vector2.ONE, Vector2(3, 3)), MINT)
	if run.room.solid_echoes and run.can_ride(echo, end):
		var top := (run.echo_top(echo, end) / GRID).round()
		for x in range(-7, 7, 4):
			draw_rect(Rect2(top + Vector2(x - 1, -1), Vector2(5, 3)), P[0])
			draw_rect(Rect2(top + Vector2(x, 0), Vector2(3, 1)), MINT)
	else:
		var tip := (echo.feet[end] / GRID).round() - Vector2(0, 5)
		for y in range(-3, 4):
			var radius := 3 - absi(y)
			draw_rect(Rect2(tip + Vector2(-radius, y), Vector2(radius * 2 + 1, 1)), MINT)
		draw_rect(Rect2(tip - Vector2.ONE, Vector2(3, 3)), P[1])


func _draw_snap(at: Vector2, progress: float) -> void:
	var radius := roundf(6 + progress * 16)
	for side in [-1, 1]:
		for i in 3:
			var rise := roundf(4 * sin(progress * PI) + i * i * progress * 2) + i
			var dot := at + Vector2(side * (radius - 3 * i), -rise)
			var width := 1 if progress > 0.5 else 2
			draw_rect(Rect2(dot, Vector2(width, 1)), GOLD if i < 2 else P[10])
		if progress < 0.7:
			var length := roundf(11 * (1.0 - progress))
			var x := -radius if side < 0 else radius - length
			draw_rect(Rect2(at + Vector2(x, -1), Vector2(length, 1)), GOLD)


func _draw() -> void:
	if not run:
		return
	if menu.page in [TowerMenu.Page.ROOMS, TowerMenu.Page.OPTIONS, TowerMenu.Page.CONTROLS]:
		menu.draw_panel(self)
		return
	if opening:
		_tower_card()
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
	if rewind_path and not reduced:
		var memory := rewind_path
		var progress := retry_left / RETRY_SECONDS
		var i := roundi(rewind_end * smoothstep(0.0, 1.0, progress))
		for j in range(i + 2, mini(i + 13, rewind_end), 2):
			var spark := ((memory.feet[j] - Vector2(0, 18)) / GRID).round()
			draw_rect(Rect2(spark, Vector2.ONE), GOLD)
		_actor(memory.feet[i], memory.frames[i], false, memory.switches[i] != 0)
	else:
		if retry_left > 0.0 and not reduced:
			_draw_snap(snap_at, 1.0 - retry_left / RETRY_SECONDS)
		_actor(run.pos, pose, false, run.contacts != 0)
	if menu.page != TowerMenu.Page.PAUSE:
		_markers()
	draw_set_transform(Vector2.ZERO)
	if menu.page == TowerMenu.Page.PAUSE:
		draw_rect(Rect2(0, 166, 320, 14), P[0])
		_header()
		menu.draw_pause(self)
		return
	_hud()
	if warp > 0 and not reduced:
		var border := roundi(warp * 3)
		draw_rect(Rect2(0, 0, 320, 180), P[14], false, border + 1)
	if blackout > 0:
		draw_rect(Rect2(0, 0, roundf(320 * blackout), 180), P[0])
