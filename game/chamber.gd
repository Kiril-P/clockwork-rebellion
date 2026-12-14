class_name Chamber
extends RefCounted

# Platforms are one-way surfaces, stored as (left, top, width).
var title: String
var start: Vector2
var exit: Vector2
var stone: Array[Vector3]
var plates: Array[Vector2]
var lift := Vector3.ZERO
var low_stop := 0.0
var door_mask := 0
var hint: String


func _init(name_: String, spawn: Vector2, door: Vector2, ledges: Array[Vector3],
		switches: Array[Vector2], clue: String) -> void:
	title = name_
	start = spawn
	exit = door
	stone = ledges
	plates = switches
	door_mask = (1 << plates.size()) - 1
	hint = clue


static func tower() -> Array[Chamber]:
	var entrance := Chamber.new("The first echo", Vector2(365, 450), Vector2(858, 362),
		[Vector3(-10, 450, 546), Vector3(575, 362, 400)],
		[Vector2(152, 450)], "Stand on the left switch. Leave an echo there, then jump to the door.")
	var weight := Chamber.new("The counterweight", Vector2(306, 450), Vector2(861, 193),
		[Vector3(-10, 450, 363), Vector3(612, 193, 370)],
		[Vector2(128, 450)], "Hold the switch, then step off. Record both moves. Ride the lift as your echo repeats them.")
	weight.lift = Vector3(396, 231, 154)
	weight.low_stop = 446
	weight.door_mask = 0
	var duet := Chamber.new("A pair of hands", Vector2(401, 451), Vector2(857, 385),
		[Vector3(-6, 451, 535), Vector3(298, 352, 166), Vector3(-8, 252, 268), Vector3(609, 385, 365)],
		[Vector2(168, 451), Vector2(156, 252)], "Leave one echo on each switch. Use the middle step to reach the upper one.")
	return [entrance, weight, duet]
