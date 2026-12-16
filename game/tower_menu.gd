class_name TowerMenu
extends RefCounted

enum Page { NONE, CARD, PAUSE, ROOMS, OPTIONS, CONTROLS }
enum Option { MUSIC, BELLS, TICKING, MOTION, SCREEN, CONTROLS }

const P := preload("res://game/clock_layout.gd").PALETTE
const GOLD := P[11]
const WHITE := P[12]
const MINT := P[15]
const OPTIONS := ["Music", "Bells", "Ticking", "Motion", "Screen", "Controls"]
const PER_FLOOR := Chamber.ROOMS_PER_FLOOR
const BACK := -2
const PREVIOUS := -3
const NEXT := -4
const MUTE := -5
const QUIET := -6
const RESET := -7
const BAR_X := 164
const ROW_TOP := 45
const ROW_HEIGHT := 15

var tower: Array[Chamber]
var page := Page.NONE
var parent := Page.NONE
var selection := 0
var hall: HallRun
var listening := false
var message := ""
var practice := false
var dragging := false
var shown_fullscreen := false


func show(next: Page, row := 0) -> void:
	if next in [Page.OPTIONS, Page.ROOMS] and page != Page.CONTROLS:
		parent = page
	page = next
	selection = row
	hall = HallRun.new(row) if page == Page.ROOMS else null
	listening = false
	message = ""
	dragging = false


func choices() -> PackedStringArray:
	if page == Page.CARD:
		return PackedStringArray(["Play", "Rooms", "Options"])
	var rows := PackedStringArray(["Resume", "Rooms", "Options", "Restart room"])
	if tower.size() < PER_FLOOR:
		rows[1] = "Controls"
	if practice:
		rows.append("Back to story")
	return rows


func move(step: int) -> void:
	var total := choices().size()
	match page:
		Page.OPTIONS:
			total = OPTIONS.size()
		Page.CONTROLS:
			total = TowerKeys.ACTIONS.size() + 1
	selection = posmod(selection + step, total)
	message = ""


func pause_y() -> int:
	return 56 if practice else 63


func hit(at: Vector2) -> int:
	if page == Page.CARD:
		if at.y >= 150:
			return clampi(int((at.x - 10) / 100), 0, 2)
	elif page == Page.PAUSE:
		for i in choices().size():
			if Rect2(86, pause_y() + i * 16 - 10, 148, 16).has_point(at):
				return i
		if at.y >= 150:
			return BACK
	elif page == Page.ROOMS:
		if at.y < 27:
			return PREVIOUS if at.x < 160 else NEXT
		if at.y >= 154:
			return BACK if at.x < 77 else hall.door_at_feet()
		for i in PER_FLOOR:
			var foot := HallRun.door_foot(i)
			if Rect2(foot.x - 22, foot.y - 44, 45, 50).has_point(at):
				return hall.floor_start + i
	elif page in [Page.OPTIONS, Page.CONTROLS]:
		if at.y >= 158:
			if page == Page.OPTIONS and at.x > 218:
				return QUIET
			if page == Page.OPTIONS and at.x > 89:
				return MUTE
			return BACK
		if Rect2(70, ROW_TOP, 180, 6 * ROW_HEIGHT).has_point(at):
			return int((at.y - ROW_TOP) / ROW_HEIGHT)
		if page == Page.CONTROLS and Rect2(70, 135, 180, 21).has_point(at):
			return RESET
	return -1


static func fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	]


func _arrow(v: TowerView, x: int, y: int, dir: int) -> void:
	for i in 5:
		v.draw_rect(Rect2(x + dir * i, y + i - 4, 2, 9 - i * 2), GOLD)


func _strip(v: TowerView, y: int, h: int) -> void:
	var edge := h - 1 if y == 0 else y
	v.draw_rect(Rect2(0, y, 320, h), P[0])
	v.draw_rect(Rect2(0, edge, 320, 1), P[8])
	for x in [6, 312]:
		v.draw_rect(Rect2(x, edge - 1, 3, 3), P[10])


func _sign(v: TowerView, x: int, y: int, w: int, h: int) -> void:
	v.draw_rect(Rect2(x - 3, y + 1, w + 6, h + 5), P[0])
	v.draw_rect(Rect2(x, y - 2, w, h + 4), P[8])
	v.draw_rect(Rect2(x - 2, y, w + 4, h), P[8])
	v.draw_rect(Rect2(x - 1, y, w + 2, h), P[9])
	v.draw_rect(Rect2(x, y, w, h), P[1])
	v.draw_rect(Rect2(x + 3, y, w - 6, 1), P[10])
	v.draw_rect(Rect2(x + 3, y + h - 1, w - 6, 1), P[8])
	for a in [x, x + w - 5]:
		for b in [y, y + h - 5]:
			v.draw_rect(Rect2(a, b, 5, 5), P[8])
			v.draw_rect(Rect2(a + 1, b + 1, 3, 3), P[10])
			v.draw_rect(Rect2(a + 1, b + 1, 2, 1), GOLD)


func draw_card(v: TowerView) -> void:
	var rows := choices()
	if v.ending:
		rows[0] = "Play again"
	elif v.chapter > 0:
		rows[0] = "Continue"
	_strip(v, 151, 29)
	for i in rows.size():
		var x := 60 + i * 100
		if selection == i:
			v.draw_rect(Rect2(x - 45, 154, 90, 14), P[8])
			_arrow(v, x - 40, 161, 1)
		v._label(rows[i], x, 165, GOLD if selection == i else WHITE)
	var hint := "SPACE   Select     TAB   Rooms"
	if v.chapter > 0 and not v.ending and selection == 0:
		hint = v.run.room.title
	v._label(hint, 160, 177, P[7])


func draw_pause(v: TowerView) -> void:
	_sign(v, 79, 24, 162, 122)
	v._label("TIME STANDS STILL", 160, 40, GOLD)
	var rows := choices()
	for i in rows.size():
		var y := pause_y() + i * 16
		if selection == i:
			v.draw_rect(Rect2(86, y - 10, 148, 14), P[8])
			_arrow(v, 92, y - 3, 1)
		v._label(rows[i], 160, y, GOLD if selection == i else WHITE)
	v._label(v._pause_controls(), 160, 139, P[7])
	v._label("ESC   Resume        F11   Fullscreen", 160, 176, WHITE)


func draw_panel(v: TowerView) -> void:
	var prior := v.axle
	v.offset = Vector2.ZERO
	v.axle = v.Layout.AXLE
	v.draw_texture(v.scenery, Vector2.ZERO)
	var turn := TAU * hall.time / Recording.LENGTH if hall and not v.reduced else 0.0
	if hall:
		v._wake(v.settings.cleared.size(), 0.0 if v.reduced else hall.time * ClockRun.DT)
	v._clock_hand(-2.61 + turn / 12.0, 22, 2)
	v._clock_hand(-0.74 + turn, 32, 1)
	v._hub_and_gears(0.7 + turn)
	if page == Page.ROOMS:
		_gallery(v)
	else:
		_settings(v)
	v.axle = prior


func _gallery(v: TowerView) -> void:
	var floor_index := hall.floor_start / PER_FLOOR
	var nearby := hall.door_at_feet()
	var names := ["I", "II", "III", "IV"]
	_strip(v, 0, 20)
	v._label(names[floor_index] + "    " + Chamber.FLOORS[floor_index].to_upper(), 160, 13, GOLD)
	var keys := v.settings.keys
	var prev := _shortcut(keys, [KEY_Q, KEY_PAGEUP])
	var next := _shortcut(keys, [KEY_E, KEY_PAGEDOWN])
	v._label(prev, 40, 13, WHITE)
	_arrow(v, 62, 10, -1)
	_arrow(v, 252, 10, 1)
	v._label(next, 276, 13, WHITE)
	# Small brass links join the stone sections of each walkable deck.
	for y in [HallRun.UPPER, HallRun.LOWER]:
		for x in [92, 202]:
			v.draw_rect(Rect2(x - 1, y - 1, 28, 6), P[0])
			v.draw_rect(Rect2(x, y, 26, 4), P[8])
			for j in range(0, 26, 4):
				v.draw_rect(Rect2(x + j, y, 3, 2), P[10])
				v.draw_rect(Rect2(x + j, y, 3, 1), GOLD)
	var count := 0
	for i in PER_FLOOR:
		var number := hall.floor_start + i
		var point := HallRun.door_foot(i)
		var x := int(point.x)
		var y := int(point.y)
		var done := tower[number].title in v.settings.cleared
		var focus := number == nearby
		v._stone(Vector3((x - 42) * v.GRID, y * v.GRID, 84 * v.GRID))
		if i in [0, 2, 5]:
			v._hardware("ivy", Vector2(x + 11, y + 4))
		v._hardware("open" if done or focus else "closed", Vector2(x - 16, y - 41))
		if focus:
			# Leave light at the jambs but give the cream cat a dark silhouette.
			v.draw_rect(Rect2(x - 7, y - 23, 15, 21), P[1])
			v.draw_rect(Rect2(x - 7, y - 3, 15, 2), P[10])
		if done:
			count += 1
			v.draw_rect(Rect2(x - 8, y - 2, 17, 2), P[14])
			v.draw_rect(Rect2(x - 8, y - 3, 17, 1), MINT)
		if number == v.settings.next_room:
			v.draw_rect(Rect2(x - 2, y - 45, 5, 1), GOLD)
			v.draw_rect(Rect2(x - 1, y - 44, 3, 1), GOLD)
			v.draw_rect(Rect2(x, y - 43, 1, 1), WHITE)
		if focus:
			_arrow(v, x - 40, y - 12, 1)
			v.draw_rect(Rect2(x - 38, y, 76, 2), GOLD)
		v.draw_rect(Rect2(x - 12, y - 36, 25, 12), P[0])
		var color: Color = MINT if done else (GOLD if focus else WHITE)
		v._label("%02d" % (number + 1), x, y - 27, color)
	if hall.impact > 0 and not v.reduced:
		v._draw_snap((hall.landed_at / v.GRID).round(), 1.0 - float(hall.impact) / HallRun.IMPACT_FRAMES)
	v._actor(hall.pos, hall.live_pose, false, false)
	_strip(v, 154, 26)
	v._label("%d / %d" % [count, PER_FLOOR], 284, 178, MINT)
	v._label("ESC   Back", 36, 167, P[7])
	if nearby >= 0:
		v._label(tower[nearby].title, 160, 167, GOLD)
		v._label("ENTER   Story" if nearby == v.settings.next_room else "ENTER   Play", 278, 167, WHITE)
	else:
		v._label("Run to a door", 160, 167, WHITE)
	var drop := _shortcut(keys, [KEY_S, KEY_DOWN, KEY_CTRL])
	var controls := "%s %s  Run     %s  Jump     %s  Drop" % [
		_key_name(keys.codes[TowerKeys.Action.LEFT]), _key_name(keys.codes[TowerKeys.Action.RIGHT]),
		_key_name(keys.codes[TowerKeys.Action.JUMP]), drop
	]
	if v.letters.get_string_size(controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 248:
		controls = controls.replace("     ", "  ")
	v._label(controls, 128, 178, P[7])


func _shortcut(keys: TowerKeys, candidates: Array) -> String:
	for key in candidates:
		if keys.action_for(key) not in [TowerKeys.Action.LEFT, TowerKeys.Action.RIGHT, TowerKeys.Action.JUMP]:
			return _key_name(key)
	return ""


func _key_name(key: int) -> String:
	match key:
		KEY_PAGEUP:
			return "PgUp"
		KEY_PAGEDOWN:
			return "PgDn"
		KEY_BACKSPACE:
			return "Bksp"
	return OS.get_keycode_string(key)


func _settings(v: TowerView) -> void:
	v._stone(Vector3(-12, 404, 217))
	v._stone(Vector3(783, 404, 190))
	v._hardware("ivy", Vector2(7, 139))
	v._actor(Vector2(111, 404), 7, false, false)
	v._hardware("open", Vector2(274, 94))
	_sign(v, 64, 20, 192, 137)
	var options := page == Page.OPTIONS
	v._label("OPTIONS" if options else "CONTROLS", 160, 36, GOLD)
	v.draw_rect(Rect2(78, 42, 164, 1), P[8])
	var labels := OPTIONS if options else TowerKeys.ACTIONS
	for i in labels.size():
		var y := ROW_TOP + 10 + i * ROW_HEIGHT
		var focus := selection == i
		if focus:
			v.draw_rect(Rect2(71, y - 10, 178, 14), P[8])
			_arrow(v, 76, y - 3, 1)
		v.draw_string(v.letters, Vector2(88, y), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD if focus else WHITE)
		if options:
			_option_value(v, i, y)
		else:
			v.draw_rect(Rect2(161, y - 10, 74, 13), P[10] if focus else P[3])
			v.draw_rect(Rect2(161, y - 10, 74, 11), GOLD if focus else P[2])
			var key := "Press key" if listening and focus else v.settings.keys.label(i)
			v._label(key, 198, y, P[0] if focus else MINT)
	_strip(v, 160, 20)
	v._label("ESC   Cancel" if listening else "ESC   Back", 40, 174, WHITE)
	if options:
		v._label("Left / Right   Adjust" if selection < Option.MOTION else "ENTER   Select", 160, 148, P[7])
		v._label("M   Muted" if v.settings.mute else "M   Sound on", 153, 174, GOLD if v.settings.mute else MINT)
		v._label("T   Quiet tick" if v.settings.quiet else "T   Full tick", 267, 174, MINT)
	else:
		if selection == TowerKeys.ACTIONS.size():
			_arrow(v, 76, 144, 1)
		v._label("Restore defaults", 160, 148, GOLD if selection == TowerKeys.ACTIONS.size() else P[7])
		var help := "Press a new key" if listening else "ENTER   Change"
		v._label(message if message else help, 202, 174, GOLD if message or listening else MINT)


func _option_value(v: TowerView, row: int, y: int) -> void:
	if row <= Option.TICKING:
		var levels := [v.settings.music, v.settings.effects, v.settings.ticking]
		v._label("-", 157, y, WHITE)
		v._label("+", 240, y, WHITE)
		for b in 10:
			var color: Color = MINT if b < levels[row] else P[3]
			v.draw_rect(Rect2(BAR_X + b * 7, y - 7, 5, 7), color)
	elif row == Option.MOTION:
		v._label("Reduced" if v.reduced else "Full", 197, y, MINT)
	elif row == Option.SCREEN:
		shown_fullscreen = fullscreen()
		v._label("Full" if shown_fullscreen else "Window", 197, y, MINT)
	else:
		v._label("Edit", 197, y, MINT)
