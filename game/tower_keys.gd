class_name TowerKeys
extends RefCounted

const ACTIONS := ["Left", "Right", "Jump", "Retry lap", "Undo echo", "Hint"]
const DEFAULTS := [KEY_A, KEY_D, KEY_SPACE, KEY_R, KEY_BACKSPACE, KEY_H]
const ALTERNATES := {KEY_LEFT: 0, KEY_RIGHT: 1, KEY_UP: 2, KEY_W: 2}
enum Action { LEFT, RIGHT, JUMP, RETRY, UNDO, HINT }

var codes := PackedInt32Array(DEFAULTS)


func action_for(key: int) -> int:
	var primary := codes.find(key)
	return primary if primary >= 0 else ALTERNATES.get(key, -1)


func pressed(action: int) -> bool:
	if Input.is_key_pressed(codes[action]):
		return true
	for key in ALTERNATES:
		if ALTERNATES[key] == action and action_for(key) == action and Input.is_key_pressed(key):
			return true
	return false


func label(action: int) -> String:
	return OS.get_keycode_string(codes[action])


static func short_name(key: int) -> String:
	if key > KEY_SPACE and key <= KEY_ASCIITILDE:
		return String.chr(key)
	match key:
		KEY_PAGEUP:
			return "PgUp"
		KEY_PAGEDOWN:
			return "PgDn"
		KEY_BACKSPACE:
			return "Bksp"
	return OS.get_keycode_string(key)


static func assignable(key: int) -> bool:
	if key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11, KEY_M, KEY_T, KEY_V, KEY_TAB]:
		return false
	return key in [
		KEY_BACKSPACE, KEY_DELETE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
		KEY_SHIFT, KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN
	] or (key >= KEY_SPACE and key <= KEY_ASCIITILDE and OS.get_keycode_string(key) != "")


func bind(action: int, key: int) -> bool:
	if not assignable(key):
		return false
	var other := codes.find(key)
	if other >= 0:
		codes[other] = codes[action]
	codes[action] = key
	return true


func restore(saved: Variant) -> void:
	if not saved is PackedInt32Array or saved.size() != DEFAULTS.size():
		return
	for key in saved:
		if not assignable(key) or saved.count(key) != 1:
			return
	codes = saved
