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
var hints: Array[String] = []
var solid_echoes := false
var clock_ride := false
var hand_waits := false
var rescue := false


func _init(
	name_: String, spawn: Vector2, door: Vector2, ledges: Array[Vector3], switches: Array[Vector2], clue: String
) -> void:
	title = name_
	start = spawn
	exit = door
	stone = ledges
	plates = switches
	door_mask = (1 << plates.size()) - 1
	hints.append(clue)


static func tower(three_bells := false) -> Array[Chamber]:
	var entrance := Chamber.new(
		"The first echo",
		Vector2(365, 450),
		Vector2(858, 362),
		[Vector3(-10, 450, 546), Vector3(575, 362, 400)],
		[Vector2(152, 450)],
		"Stand on the left switch. Leave an echo there, then jump to the door."
	)
	var weight := Chamber.new(
		"The counterweight",
		Vector2(348, 450),
		Vector2(861, 193),
		[Vector3(-10, 450, 439), Vector3(732, 193, 246)],
		[Vector2(90, 450)],
		"Watch the lift when you leave the switch."
	)
	weight.hints.append("Your echo can let go, too.")
	weight.hints.append("Lower it. Step off. E saves both moves.")
	weight.lift = Vector3(510, 246, 165)
	weight.low_stop = 446
	weight.door_mask = 0
	var duet := Chamber.new(
		"A pair of hands",
		Vector2(401, 451),
		Vector2(857, 385),
		[Vector3(-6, 451, 535), Vector3(298, 352, 166), Vector3(-8, 252, 268), Vector3(609, 385, 365)],
		[Vector2(168, 451), Vector2(156, 252)],
		"Leave one echo on each switch. Use the middle step to reach the upper one."
	)
	var shoulder := Chamber.new(
		"On your shoulders",
		Vector2(192, 450),
		Vector2(862, 280),
		[Vector3(-10, 450, 620), Vector3(642, 280, 340)],
		[],
		"Leave an echo near the edge. Jump onto its blue step, then jump to the door."
	)
	shoulder.solid_echoes = true
	var spire := Chamber.new(
		"The echo ladder",
		Vector2(783, 469),
		Vector2(103, 175),
		[Vector3(294, 469, 684), Vector3(-10, 175, 272)],
		[],
		"The blue line above an echo is solid."
	)
	spire.solid_echoes = true
	spire.hints.append("What if your foothold could jump?")
	spire.hints.append("Jump near the edge. Even if you fall, E saves the jump. Ride it and leap left.")
	var minute := Chamber.new(
		"The long hand",
		Vector2(681, 447),
		Vector2(108, 167),
		[Vector3(372, 447, 606), Vector3(-8, 167, 248)],
		[Vector2(833, 447)],
		"Power the hand with an echo. Jump onto its tip below six, then ride it to the left balcony."
	)
	minute.clock_ride = true
	var chime := Chamber.new(
		"The last chime",
		Vector2(744, 465),
		Vector2(852, 170),
		[Vector3(-9, 465, 834), Vector3(756, 170, 222), Vector3(-8, 269, 173)],
		[Vector2(123, 465), Vector2(78, 269)],
		"The hand waits for both switches."
	)
	chime.hints.append("Use one echo twice. Where does it run?")
	chime.hints.append("Climb the first cat to the high switch. On lap three, jump off a running cat onto the hand.")
	chime.solid_echoes = true
	chime.clock_ride = true
	chime.hand_waits = true
	var return_room := Chamber.new(
		"The winder",
		entrance.exit,
		entrance.start,
		[entrance.stone[1], entrance.stone[0]],
		[Vector2(716, 362)],
		"Keep the light on until the chain lets go."
	)
	return_room.rescue = true
	if three_bells:
		return [weight, spire, chime]
	return [entrance, weight, duet, shoulder, spire, minute, chime, return_room]
