class_name KitTest
extends RefCounted
## The game-side half of `kit test`: the game's own runner scene calls these, so it can't lie.
##   KitTest.begin()                    once, first: installs the error logger
##   names = KitTest.select(names)      TEST_ONLY=a,b (substring) / KIT_JOBS=<file of exact names> / KIT_LIST=1
##   KitTest.started(name)              before each test (a hang is then pinned on it)
##   KitTest.finished(name, ok, secs, messages)   after each; a SCRIPT ERROR logged during the test fails it
##   KitTest.end()                      last; returns the exit code (0 only if every test passed, no errors)
## Results stream to KIT_REPORT (one JSON object per line), so a killed run still says which test hung.

static var _log: KitErrorLogger
static var _f: FileAccess
static var _failed := 0
static var _passed := 0


static func begin() -> void:
	if _log == null:
		_log = KitErrorLogger.new()
		OS.add_logger(_log)
	var path := OS.get_environment("KIT_REPORT")
	if path != "" and _f == null:
		_f = FileAccess.open(path, FileAccess.WRITE)
	_emit({"begin": Time.get_datetime_string_from_system(), "godot": Engine.get_version_info()["string"]})


## Filters the full list of test names. With KIT_LIST=1 it writes them all to the report and returns [].
static func select(names: Array) -> Array:
	if OS.get_environment("KIT_LIST") == "1":
		_emit({"list": names})
		return []
	var jobs := OS.get_environment("KIT_JOBS")
	if jobs != "":
		var want := {}
		for line in FileAccess.get_file_as_string(jobs).split("\n", false):
			want[line.strip_edges()] = true
		names = names.filter(func(n): return want.has(String(n)))
	var only := OS.get_environment("TEST_ONLY")
	if only != "":
		var parts := Array(only.split(",", false))
		names = names.filter(func(n): return parts.any(func(p): return p in String(n)))
	return names


static func started(name: String) -> void:
	if _log:
		_log.take()
	_emit({"start": name})


static func finished(name: String, ok: bool, secs: float, messages: Array = []) -> void:
	var errs: Array = _log.take() if _log else []
	var script_errs := errs.filter(func(e): return e["type"] == "script")
	var msgs := messages.duplicate()
	for e in script_errs:
		msgs.append("SCRIPT ERROR %s (%s:%d)" % [e["msg"], e["file"], e["line"]])
	var pass_ := ok and script_errs.is_empty()
	if pass_:
		_passed += 1
	else:
		_failed += 1
	_emit({"test": name, "ok": pass_, "secs": snappedf(secs, 0.01), "fail": msgs.slice(0, 20),
		"errors": errs.size() - script_errs.size()})


static func end() -> int:
	var late: Array = _log.take() if _log else []
	var script_late := late.filter(func(e): return e["type"] == "script")
	if not script_late.is_empty():
		_failed += 1
		_emit({"test": "(outside any test)", "ok": false, "secs": 0.0,
			"fail": script_late.map(func(e): return "SCRIPT ERROR %s (%s:%d)" % [e["msg"], e["file"], e["line"]])})
	_emit({"end": true, "passed": _passed, "failed": _failed})
	if _f:
		_f.close()
		_f = null
	return 1 if _failed > 0 else 0


static func _emit(d: Dictionary) -> void:
	if _f:
		_f.store_line(JSON.stringify(d))
		_f.flush()
