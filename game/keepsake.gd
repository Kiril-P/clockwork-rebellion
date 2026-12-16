class_name Keepsake
extends RefCounted

const VERSION := 4
const OLD_STORY := [
	"The first echo", "The counterweight", "A pair of hands", "On your shoulders",
	"The echo ladder", "Rescue", "Three high", "The long hand", "The last chime", "The winder"
]
var next_room := 0
var first: Recording
var mute := false
var reduced := false
var quiet := false
var music := 8
var effects := 9
var ticking := 7
var cleared := PackedStringArray()
var keys := TowerKeys.new()


func write_to(path: String, rooms: Array[Chamber] = Chamber.tower()) -> void:
	var record := {
		"version": VERSION,
		"room": rooms[next_room].title,
		"cleared": cleared,
		"keys": keys.codes,
		"music": music,
		"effects": effects,
		"ticking": ticking,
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
	if not data is Dictionary or data.get("version") not in [1, 2, 3, VERSION]:
		return
	var titles := PackedStringArray()
	for room in rooms:
		titles.append(room.title)
	if data.version == VERSION:
		if data.get("room") is String:
			next_room = maxi(0, titles.find(data.room))
		if data.get("cleared") is PackedStringArray:
			for title in data.cleared:
				if title in titles and title not in cleared:
					cleared.append(title)
		keys.restore(data.get("keys"))
		music = _level(data.get("music"), music)
		effects = _level(data.get("effects"), effects)
		ticking = _level(data.get("ticking"), ticking)
	elif data.get("room") is int:
		# Earlier versions stored an offset. Only the story changed order.
		var old := titles.duplicate()
		if rooms.size() > 3:
			old = PackedStringArray(OLD_STORY)
			if data.version < 3:
				old.remove_at(6)
			if data.version == 1:
				old.remove_at(5)
		var index: int = data.room
		if index >= 0 and index < old.size():
			next_room = maxi(0, titles.find(old[index]))
			cleared = old.slice(0, index)
	mute = data.get("mute") == true
	reduced = data.get("reduced") == true
	quiet = data.get("quiet") == true
	if next_room > 0:
		first = _recover(data, rooms[0])


static func _level(value: Variant, fallback: int) -> int:
	return clampi(value, 0, 10) if value is int else fallback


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
			var pose := absi(frames[i])
			if not Rect2(0, 0, 960, 598).has_point(feet[i]) or pose < 1 or pose > Recording.BLINK:
				break
			echo.add(feet[i], frames[i], 0)
		if echo.feet.size() == feet.size() and feet[-1].distance_to(entrance.plates[0]) < 37:
			return echo
	# Keep a player with a missing recording able to finish the story.
	var fallback := ClockRun.new(entrance)
	for tick in 46:
		fallback.advance(-1, false, false)
	return fallback.recording
