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
var hovered := -1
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
	hovered = -1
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
		for i in 3:
			if Rect2(15 + i * 100, 152, 90, 18).has_point(at):
				return i
	elif page == Page.PAUSE:
		for i in choices().size():
			if Rect2(86, pause_y() + i * 16 - 10, 148, 16).has_point(at):
				return i
		if at.y >= 150:
			return BACK
	elif page == Page.ROOMS:
		if at.y < 22:
			if at.x < 85:
				return PREVIOUS
			if at.x > 235:
				return NEXT
		elif at.y >= 163:
			if at.x < 43:
				return BACK
			if at.x > 222:
				return hall.door_at_feet()
		else:
			for i in PER_FLOOR:
				var foot: Vector2 = HallRun.DOORS[i]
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


func _row(v: TowerView, index: int, rect: Rect2) -> void:
	if selection == index:
		v.draw_rect(rect, P[8])
		_arrow(v, int(rect.position.x) + 5, int(rect.position.y) + 7, 1)
	elif hovered == index:
		v.draw_rect(rect, P[3], false, 1)


func draw_card(v: TowerView) -> void:
	var rows := choices()
	if v.ending:
		rows[0] = "Play again"
	elif v.chapter > 0:
		rows[0] = "Continue"
	_strip(v, 151, 29)
	for i in rows.size():
		var x := 60 + i * 100
		_row(v, i, Rect2(x - 45, 154, 90, 14))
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
		_row(v, i, Rect2(86, y - 10, 148, 14))
		v._label(rows[i], 160, y, GOLD if selection == i else WHITE)
	v._label("ESC  Resume     F11  Full", 160, 139, P[7])
	if selection == 3:
		v._label("Restart clears every echo in this room.", 160, 176, GOLD)
	else:
		v._label(v._pause_controls(), 160, 176, WHITE)


func draw_panel(v: TowerView) -> void:
	var prior := v.axle
	v.offset = Vector2.ZERO
	v.axle = v.Layout.AXLE
	v.draw_texture(v.scenery, Vector2.ZERO)
	var turn := TAU * hall.time / Recording.LENGTH if hall and not v.reduced else 0.0
	if hall:
		v._wake(v.settings.cleared.size(), 0.0 if v.reduced else hall.time * ClockRun.DT)
	v._clock_hand(-2.61 + turn, 22, 2)
	v._clock_hand(-0.74, 32, 1)
	if hall:
		var arm := hall.hand_at(hall.time) / v.GRID - v.axle
		v._clock_hand(arm.angle(), arm.length(), 1)
	v._hub_and_gears(0.7 + turn)
	if page == Page.ROOMS:
		_gallery(v)
	else:
		_settings(v)
	v.axle = prior


func _gallery(v: TowerView) -> void:
	var nearby := hall.door_at_feet()
	for stair in hall.room.stone:
		v._stone(stair)
	v._hardware("ivy", Vector2(63, 91))
	v._hardware("ivy", Vector2(236, 91))
	var count := 0
	for slot in PER_FLOOR:
		var number := hall.floor_start + slot
		var done := tower[number].title in v.settings.cleared
		if done:
			count += 1
		_arch(v, number, done, number == nearby)
	# Paint the cap at the exact position the rider is standing on.
	var tip := hall.hand_at(hall.time) / v.GRID
	v._cap(tip, hall.hand_width)
	if hall.echo_time > 0:
		_vault(v)
	if hall.impact > 0 and not v.reduced:
		v._draw_snap((hall.landed_at / v.GRID).round(), 1.0 - float(hall.impact) / HallRun.IMPACT_FRAMES)
	v._actor(hall.pos, hall.live_pose, false, false)
	_hall_labels(v, nearby, count)


func _arch(v: TowerView, number: int, done: bool, focus: bool) -> void:
	var foot: Vector2 = HallRun.DOORS[number % PER_FLOOR]
	var x := int(foot.x)
	var y := int(foot.y)
	v._hardware("open" if done or focus else "closed", foot - Vector2(16, 41))
	if focus:
		v.draw_rect(Rect2(x - 7, y - 25, 15, 23), P[1])
		v.draw_rect(Rect2(x - 7, y - 3, 15, 2), P[10])
		v.draw_rect(Rect2(x - 18, y, 37, 2), GOLD)
		for side in [-1, 1]:
			for j in 3:
				v.draw_rect(Rect2(x + (18 + j) * side, y - 25 + j, 1, 14 - 2 * j), WHITE if j == 0 else P[10])
	if done:
		v.draw_rect(Rect2(x - 10, y - 2, 21, 2), P[14])
		v.draw_rect(Rect2(x - 9, y - 3, 19, 1), MINT)
	if number == v.settings.next_room:
		var wave := 0 if v.reduced else roundi(1.7 * sin(hall.time * 0.1))
		for j in 4:
			v.draw_rect(Rect2(x - 3 + j, y - 48 + j + wave, 7 - 2 * j, 1), GOLD)
	# Brass plaque above the cat's head, clear even at the centre of the door.
	var color: Color = MINT if done else (GOLD if focus else WHITE)
	v.draw_rect(Rect2(x - 15, y - 36, 30, 4), P[0])
	v.draw_rect(Rect2(x - 12, y - 41, 25, 14), P[0])
	v.draw_rect(Rect2(x - 11, y - 40, 23, 12), P[10] if focus else P[8])
	v.draw_rect(Rect2(x - 10, y - 39, 21, 10), P[1])
	for side in [-1, 1]:
		v.draw_rect(Rect2(x + side * 14 - 1, y - 35, 2, 2), P[10])
	v._label("%02d" % (number + 1), x, y - 31, color)


func _vault(v: TowerView) -> void:
	var age := HallRun.ECHO_FRAMES - hall.echo_time
	var feet := hall.echo_at + Vector2.DOWN * ClockRun.ECHO_HEIGHT
	feet.y = minf(feet.y, hall.room.stone[0].y)
	var pose := 21 if v.reduced else 21 + mini(5, age / 4)
	v._actor(feet, hall.echo_facing * pose, true, false)
	var origin := (hall.echo_at / v.GRID).round()
	origin.y = minf(origin.y, roundf(feet.y / v.GRID) - 21)
	v._cap(origin, ClockRun.ECHO_WIDTH)
	if v.reduced:
		return
	for i in 7:
		var ray := Vector2.UP.rotated((i - 3) * 0.45)
		var point := origin + (ray * (4 + age * 0.85)).round()
		v.draw_rect(Rect2(point, Vector2(2 if age < 10 else 1, 1)), MINT if age < 15 else P[14])


func _hall_labels(v: TowerView, nearby: int, count: int) -> void:
	var floor_index := hall.floor_start / PER_FLOOR
	var names := ["I", "II", "III", "IV"]
	var keys := v.settings.keys
	var prev := _shortcut(keys, [KEY_Q, KEY_PAGEUP])
	var next := _shortcut(keys, [KEY_E, KEY_PAGEDOWN])
	_strip(v, 0, 17)
	v._label(prev + "   " + names[floor_index - 1], 36, 12, P[7])
	_arrow(v, 70, 8, -1)
	v._label(names[floor_index] + "    " + Chamber.FLOORS[floor_index].to_upper(), 160, 12, GOLD)
	_arrow(v, 247, 8, 1)
	v._label(names[(floor_index + 1) % names.size()] + "   " + next, 284, 12, P[7])
	_strip(v, 163, 17)
	v._label("Esc", 21, 175, P[7])
	if nearby >= 0:
		v._label("%d/%d" % [count, PER_FLOOR], 57, 175, MINT)
		v._label(tower[nearby].title, 153, 175, GOLD)
		v._label("ENTER   Story" if nearby == v.settings.next_room else "ENTER   Play", 275, 175, WHITE)
		return
	var jump := TowerKeys.short_name(keys.codes[TowerKeys.Action.JUMP])
	var drop := _shortcut(keys, [KEY_S, KEY_DOWN, KEY_CTRL])
	if hall.on_hand():
		v._label("%s   Jump off         %s   Drop" % [jump, drop], 171, 175, MINT)
		return
	var controls := "%s %s  Run    %s x2  Hall jump    %s  Drop" % [
		TowerKeys.short_name(keys.codes[TowerKeys.Action.LEFT]), TowerKeys.short_name(keys.codes[TowerKeys.Action.RIGHT]), jump, drop
	]
	if v.letters.get_string_size(controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 271:
		controls = "%s x2  Hall jump      %s  Drop" % [jump, drop]
	v._label(controls, 178, 175, WHITE)


func _shortcut(keys: TowerKeys, candidates: Array) -> String:
	for key in candidates:
		if keys.action_for(key) not in [TowerKeys.Action.LEFT, TowerKeys.Action.RIGHT, TowerKeys.Action.JUMP]:
			return TowerKeys.short_name(key)
	return ""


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
		_row(v, i, Rect2(71, y - 10, 178, 14))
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
		_row(v, TowerKeys.ACTIONS.size(), Rect2(71, 137, 178, 14))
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
