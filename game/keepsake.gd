class_name Keepsake
extends RefCounted

const VERSION := 1
var next_room := 0
var first: Recording
var mute := false
var reduced := false
var quiet := false


func write_to(path: String) -> void:
	var record := {
		"version": VERSION,
		"room": next_room,
		"mute": mute,
		"reduced": reduced,
		"quiet": quiet,
	}
	if first:
		record["feet"] = first.feet
		record["poses"] = first.frames
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return
	file.store_var(record)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if ok:
		DirAccess.rename_absolute(temporary, path)


func load_from(path: String, rooms: Array[Chamber]) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > 32000 or file.get_length() < 12:
		return
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version") != VERSION:
		return
	if data.get("room") is int and data.room >= 0 and data.room < rooms.size():
		next_room = data.room
	mute = data.get("mute") == true
	reduced = data.get("reduced") == true
	quiet = data.get("quiet") == true
	if next_room > 0:
		first = _recover(data, rooms[0])


static func _recover(data: Dictionary, entrance: Chamber) -> Recording:
	var echo := Recording.new()
	var feet = data.get("feet")
	var frames = data.get("poses")
	if (
		feet is PackedVector2Array
		and frames is PackedInt32Array
		and feet.size() == frames.size()
		and feet.size() in range(1, Recording.LENGTH + 1)
	):
		for i in feet.size():
			if (
				not Rect2(0, 0, 960, 598).has_point(feet[i])
				or absi(frames[i]) not in [1, 2, 3, 4, 9, 10, 11, 12, 13, 14, 21, 25]
			):
				break
			echo.add(feet[i], frames[i], 0)
		if echo.feet.size() == feet.size() and feet[-1].distance_to(entrance.plates[0]) < 37:
			return echo
	# Keep a player with a missing recording able to finish the story.
	var fallback := ClockRun.new(entrance)
	for tick in 46:
		fallback.advance(-1, false, false)
	return fallback.recording
