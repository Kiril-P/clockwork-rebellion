class_name Recording
extends RefCounted

const LENGTH := 600
# Positive poses face right. The original saves used a subset of 1–26
# for idle, stride, rise and fall, in the same order as the cat.
const LAND := 27
const BLINK := 30

# The spring replays the takeoff at the same instant on each lap.
var takeoff := -1
var feet := PackedVector2Array()
var frames := PackedInt32Array()
var switches := PackedByteArray()


func add(pos: Vector2, frame: int, contacts: int) -> void:
	feet.append(pos)
	frames.append(frame)
	switches.append(contacts)


static func reflect(point: Vector2) -> Vector2:
	return Vector2(960 - point.x, point.y)


func playback(room: Chamber) -> Recording:
	if not room.backwards and not room.mirror:
		return self
	var echo := Recording.new()
	for tick in feet.size():
		var i := feet.size() - 1 - tick if room.backwards else tick
		var point := feet[i]
		var pose := frames[i]
		if room.mirror:
			point = reflect(point)
			pose = -pose
		if room.backwards and absi(pose) >= 9 and absi(pose) < LAND:
			pose = -pose
		# A reflection can only stand on hardware on its own side.
		echo.add(point, pose, room.plate_mask(point) if room.mirror else switches[i])
	return echo


func sample(at: int) -> int:
	# A player who finishes early stays where they were standing.
	return mini(at, feet.size() - 1)


func through(last: int) -> Recording:
	var result := Recording.new()
	result.feet = feet.slice(0, last + 1)
	result.frames = frames.slice(0, last + 1)
	result.switches = switches.slice(0, last + 1)
	return result


static func idle_pose(tick: int) -> int:
	# Blink once every four tail sweeps.
	if tick / 8 % 32 == 21:
		return BLINK
	return 1 + tick / 8 % 8


func pose(at: int) -> int:
	var i := sample(at)
	# The ladder stops the recording at the apex, right down to the pose.
	if at == i or absi(frames[i]) in range(19, LAND):
		return frames[i]
	return signi(frames[i]) * idle_pose(at - frames.size())
