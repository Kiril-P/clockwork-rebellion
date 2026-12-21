class_name KitErrorLogger
extends Logger
## Catches every engine and script error inside the run (Godot 4.5+ Logger), so a SCRIPT ERROR fails the test
## it happened in instead of scrolling past in stdout. Errors can arrive from other threads: guarded by a Mutex.

var _lock := Mutex.new()
var _errs: Array = []


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var kind := "error"
	if error_type == ERROR_TYPE_WARNING:
		return
	if error_type == ERROR_TYPE_SCRIPT:
		kind = "script"
	elif error_type == ERROR_TYPE_SHADER:
		kind = "shader"
	_lock.lock()
	if _errs.size() < 200:
		_errs.append({"type": kind, "msg": rationale if rationale != "" else code, "file": file, "line": line,
			"fn": function})
	_lock.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


## The errors since the last take().
func take() -> Array:
	_lock.lock()
	var out := _errs
	_errs = []
	_lock.unlock()
	return out
