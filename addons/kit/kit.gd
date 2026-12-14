extends Node
## The kit's autoload (add it as `Kit`, first in the autoload list): seeds, deterministic record/replay, checksums.
##
## Record:  game -- --kit-record=<dir>        (kit play does this) writes <dir>/run.kitlog
## Replay:  game -- --kit-replay=<file.kitlog> [--kit-verify]
##          --kit-verify quits when the log ends: exit 0 if every checksum matched, 3 on the first drift.
##
## What is recorded: every InputEvent the window receives, stamped with the 60 Hz physics tick it lands before
## (not per frame), so a replay at --fixed-fps 60 feeds the same events to the same tick. The header has the
## build hash, the game's SIM_VERSION, the seed and the user args. Every CHECKSUM_EVERY ticks the sim's state
## hash is logged (nodes in group "kit_sim" with `func kit_checksum() -> int`); a replay compares them and
## reports the first tick that differs. Games call Kit.event("death", {...}) etc. for `kit report`.
## Randomness: the global RNG is seeded from the build (or --kit-seed=N); ask Kit.rng("name") for more streams.
## Time: games that read real time (idle games) use Kit.now_msec() so it is recorded as an input.

const LOG_VERSION := 1
const CHECKSUM_EVERY := 60
const PRIORITY := -1000000  # runs first in every physics tick

var mode := ""  # "", "record", "replay"
var tick := 0  # physics ticks started
var seed_value := 0
var build := "dev"
var sim_version := 0  # the game sets this in its _ready (its own determinism version)
var log_dir := ""
var log_path := ""
var verify := false
var drift_tick := -1
var checks_matched := 0
var user_root := "user://"  # games load and save under this (a sandbox copy during a replay)
var markers: Array = []
var monkey_left := 0  # --kit-monkey=<ticks>: seeded random presses of real key events, then quit (headless recordings)

var _monkey_rng: RandomNumberGenerator
var _monkey_actions: Array = []
var _held := {}

var _f: FileAccess
var _header_done := false
var _events: Array = []  # replay: [[stamp, InputEvent]] in order
var _ev_i := 0
var _sums := {}  # replay: tick -> hash
var _times := {}  # replay: tick -> msec (Kit.now_msec)
var _end_tick := -1
var _streams := {}
var _flush_at := 0


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = PRIORITY
	var args := _args()
	build = args.get("kit-build", ProjectSettings.get_setting("application/config/version", "dev"))
	if args.has("kit-replay"):
		_load_replay(args["kit-replay"])
		verify = args.has("kit-verify")
	elif args.has("kit-record"):
		mode = "record"
		log_dir = args["kit-record"]
		DirAccess.make_dir_recursive_absolute(log_dir)
		log_path = log_dir.path_join("run.kitlog")
		_f = FileAccess.open(log_path, FileAccess.WRITE)
		_snapshot_user(log_dir.path_join("user0"))
	if mode != "replay":
		seed_value = int(args["kit-seed"]) if args.has("kit-seed") else (hash(build) & 0x7fffffff)
	seed(seed_value)
	if mode == "record":
		get_window().window_input.connect(_on_window_input)
		if args.has("kit-monkey"):
			# a bot recording: it never touches the real save files either
			_sandbox_user(log_dir.path_join("user0"))
			monkey_left = int(args["kit-monkey"])
			_monkey_rng = RandomNumberGenerator.new()
			_monkey_rng.seed = hash([seed_value, "monkey"])
			_monkey_actions = Array(String(args.get("kit-monkey-actions", "ui_left,ui_right,ui_accept")).split(",", false))


## A named, seeded RNG stream (logged in the header). Same name, same build: same numbers.
func rng(stream: String) -> RandomNumberGenerator:
	if not _streams.has(stream):
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed_value, stream])
		_streams[stream] = r
		_write({"t": tick, "rng": stream, "seed": r.seed})
	return _streams[stream]


## Real time as an input: recorded while playing, read back from the log in a replay.
func now_msec() -> int:
	if mode == "replay":
		return _times.get(tick, tick * 1000 / 60)
	var ms := Time.get_ticks_msec()
	if mode == "record":
		_write({"t": tick, "ms": ms})
	return ms


## A game event for `kit report` (deaths, boss kills, rooms...). Ignored outside recording.
func event(kind: String, data: Dictionary = {}) -> void:
	if mode == "record":
		var d := data.duplicate()
		d["t"] = tick
		d["ev"] = kind
		_write(d)


## A playtest marker (F9). `note` is optional.
func mark(note: String = "") -> void:
	markers.append([tick, note])
	if mode == "record":
		_write({"t": tick, "mark": note})


func is_replay() -> bool:
	return mode == "replay"


func _physics_process(_delta: float) -> void:
	tick += 1
	if mode == "record" and not _header_done:
		_write_header()
	if mode == "replay":
		# events stamped tick-1 arrived before this tick in the recording: feed them now, ahead of every
		# other node's _physics_process, and flush so is_action_just_pressed sees them in this tick
		while _ev_i < _events.size() and _events[_ev_i][0] <= tick - 1:
			Input.parse_input_event(_events[_ev_i][1])
			_ev_i += 1
		Input.flush_buffered_events()
	if tick % CHECKSUM_EVERY == 0:
		var h := checksum()
		if mode == "record":
			_write({"t": tick, "sum": h})
		elif mode == "replay" and _sums.has(tick):
			if _sums[tick] == h:
				checks_matched += 1
			elif drift_tick < 0:
				drift_tick = tick
				print("KIT DRIFT at tick %d: recorded %d, replayed %d" % [tick, _sums[tick], h])
				if verify:
					get_tree().quit(3)
	if mode == "replay" and verify and _end_tick >= 0 and tick >= _end_tick:
		print("KIT REPLAY %s: %d ticks, %d checksums matched, first drift %s" % [
			"OK" if drift_tick < 0 else "DRIFT", tick, checks_matched, str(drift_tick) if drift_tick >= 0 else "none"])
		get_tree().quit(0 if drift_tick < 0 and checks_matched > 0 else 3)
	if monkey_left > 0:
		_monkey_step()
	if mode == "record" and tick >= _flush_at:
		_flush_at = tick + 60
		_f.flush()


## The combined state hash of every "kit_sim" node (0 when the game has none).
func checksum() -> int:
	var h := 0
	for n in get_tree().get_nodes_in_group("kit_sim"):
		if n.has_method("kit_checksum"):
			h = hash([h, n.kit_checksum()])
	return h


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_close()


func _exit_tree() -> void:
	_close()


func _close() -> void:
	if _f:
		_write({"t": tick, "end": true})
		_f.close()
		_f = null


func _write_header() -> void:
	_header_done = true
	var streams := {}
	_write({"kit": LOG_VERSION, "game": ProjectSettings.get_setting("application/config/name", ""), "build": build,
		"sim_version": sim_version, "seed": seed_value, "args": Array(OS.get_cmdline_user_args()).filter(
			func(a): return not String(a).begins_with("--kit-")), "checksum_every": CHECKSUM_EVERY,
		"started": Time.get_datetime_string_from_system(), "godot": Engine.get_version_info()["string"]})


func _write(d: Dictionary) -> void:
	if _f:
		_f.store_line(JSON.stringify(d))


func _on_window_input(e: InputEvent) -> void:
	var d := encode_event(e)
	if d.is_empty():
		return
	d["t"] = tick
	_write(d)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F9:
		mark("")


func _load_replay(path: String) -> void:
	mode = "replay"
	log_path = path
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("kit: can't open replay log %s" % path)
		return
	var head: Dictionary = {}
	while not f.eof_reached():
		var line := f.get_line()
		if line == "":
			continue
		var d: Dictionary = JSON.parse_string(line)
		if d.has("kit"):
			head = d
			seed_value = int(d["seed"])
		elif d.has("sum"):
			_sums[int(d["t"])] = int(d["sum"])
		elif d.has("ms"):
			_times[int(d["t"])] = int(d["ms"])
		elif d.has("end"):
			_end_tick = int(d["t"])
		elif d.has("e"):
			var ev := decode_event(d)
			if ev:
				_events.append([int(d["t"]), ev])
	if head.is_empty():
		push_error("kit: %s has no header" % path)
	# the save files as they were when the recording started, in a sandbox (the real saves stay untouched)
	_sandbox_user(path.get_base_dir().path_join("user0"))
	print("KIT REPLAY of %s: build %s, sim %s, seed %d, %d events, %d checksums" % [
		path, head.get("build", "?"), head.get("sim_version", "?"), seed_value, _events.size(), _sums.size()])


## One bot tick: now and then press or release one action's first key, through Input like a real key would.
func _monkey_step() -> void:
	monkey_left -= 1
	if monkey_left == 0:
		for a in _held.keys():
			_monkey_key(a, false)
		get_tree().quit()
		return
	if _monkey_rng.randf() < 0.12:
		var a: String = _monkey_actions[_monkey_rng.randi() % _monkey_actions.size()]
		_monkey_key(a, not _held.has(a))


func _monkey_key(action: String, down: bool) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := InputEventKey.new()
			k.keycode = e.keycode
			k.physical_keycode = e.physical_keycode if e.physical_keycode != 0 else e.keycode
			k.pressed = down
			Input.parse_input_event(k)
			if down:
				_held[action] = true
			else:
				_held.erase(action)
			return


## Saves for a run that must not touch the real ones: copy them to user://kit_replay/ and play there.
func _sandbox_user(src: String) -> void:
	user_root = "user://kit_replay/"
	_clear_dir(user_root)
	DirAccess.make_dir_recursive_absolute(user_root)
	if DirAccess.dir_exists_absolute(src):
		for fn in DirAccess.get_files_at(src):
			DirAccess.copy_absolute(src.path_join(fn), user_root.path_join(fn))


func _snapshot_user(dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for fn in DirAccess.get_files_at("user://"):
		if fn.get_extension() in ["json", "cfg", "save", "dat", "tres", "res"]:
			DirAccess.copy_absolute("user://".path_join(fn), dst.path_join(fn))


func _clear_dir(p: String) -> void:
	if DirAccess.dir_exists_absolute(p):
		for fn in DirAccess.get_files_at(p):
			DirAccess.remove_absolute(p.path_join(fn))


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kit-"):
			var kv := a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


static func encode_event(e: InputEvent) -> Dictionary:
	if e is InputEventKey:
		return {"e": "k", "kc": e.keycode, "pk": e.physical_keycode, "u": e.unicode, "p": e.pressed, "x": e.echo,
			"m": _mods(e)}
	if e is InputEventMouseButton:
		return {"e": "mb", "b": e.button_index, "p": e.pressed, "d": e.double_click, "x": e.position.x,
			"y": e.position.y, "f": e.factor, "m": _mods(e)}
	if e is InputEventMouseMotion:
		return {"e": "mm", "x": e.position.x, "y": e.position.y, "rx": e.relative.x, "ry": e.relative.y,
			"bm": e.button_mask}
	if e is InputEventJoypadButton:
		return {"e": "jb", "dv": e.device, "b": e.button_index, "p": e.pressed, "pr": e.pressure}
	if e is InputEventJoypadMotion:
		return {"e": "jm", "dv": e.device, "a": e.axis, "v": e.axis_value}
	if e is InputEventAction:
		return {"e": "a", "n": String(e.action), "p": e.pressed, "s": e.strength}
	return {}


static func decode_event(d: Dictionary) -> InputEvent:
	match d["e"]:
		"k":
			var k := InputEventKey.new()
			k.keycode = int(d["kc"]); k.physical_keycode = int(d["pk"]); k.unicode = int(d["u"])
			k.pressed = d["p"]; k.echo = d["x"]
			_set_mods(k, int(d["m"]))
			return k
		"mb":
			var b := InputEventMouseButton.new()
			b.button_index = int(d["b"]); b.pressed = d["p"]; b.double_click = d["d"]; b.factor = d["f"]
			b.position = Vector2(d["x"], d["y"]); b.global_position = b.position
			_set_mods(b, int(d["m"]))
			return b
		"mm":
			var m := InputEventMouseMotion.new()
			m.position = Vector2(d["x"], d["y"]); m.global_position = m.position
			m.relative = Vector2(d["rx"], d["ry"]); m.button_mask = int(d["bm"])
			return m
		"jb":
			var j := InputEventJoypadButton.new()
			j.device = int(d["dv"]); j.button_index = int(d["b"]); j.pressed = d["p"]; j.pressure = d["pr"]
			return j
		"jm":
			var a := InputEventJoypadMotion.new()
			a.device = int(d["dv"]); a.axis = int(d["a"]); a.axis_value = d["v"]
			return a
		"a":
			var ac := InputEventAction.new()
			ac.action = d["n"]; ac.pressed = d["p"]; ac.strength = d["s"]
			return ac
	return null


static func _mods(e: InputEventWithModifiers) -> int:
	return int(e.shift_pressed) | int(e.ctrl_pressed) << 1 | int(e.alt_pressed) << 2 | int(e.meta_pressed) << 3


static func _set_mods(e: InputEventWithModifiers, m: int) -> void:
	e.shift_pressed = m & 1 != 0
	e.ctrl_pressed = m & 2 != 0
	e.alt_pressed = m & 4 != 0
	e.meta_pressed = m & 8 != 0
