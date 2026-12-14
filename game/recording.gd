class_name Recording
extends RefCounted

const LENGTH := 600
var feet := PackedVector2Array()
var frames := PackedInt32Array()
var switches := PackedByteArray()
var touched := 0


func add(pos: Vector2, frame: int, contacts: int) -> void:
	feet.append(pos)
	frames.append(frame)
	switches.append(contacts)
	touched |= contacts


func sample(at: int) -> int:
	# A player who finishes early stays where they were standing.
	return mini(at, feet.size() - 1)


func through(last: int) -> Recording:
	var result := Recording.new()
	result.feet = feet.slice(0, last+1)
	result.frames = frames.slice(0, last+1)
	result.switches = switches.slice(0, last+1)
	result.touched = touched
	return result


func pose(at: int) -> int:
	var i := sample(at)
	if at == i:
		return frames[i]
	return signi(frames[i]) * (1 + (at / 13) % 4)
