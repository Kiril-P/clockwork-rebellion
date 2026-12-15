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
# Number of strikes for each recording. Empty means the tower is silent.
var bells: Array[int] = [2]
var bell_zone := Rect2()
var jump_floor := -1
var catch_jump: bool:
	get:
		return jump_floor >= 0
var lower_runway: bool:
	get:
		return jump_floor > 0 and not stack_ride
var solid_echoes := false
var middle_start_x := 0.0
var stack_ride: bool:
	get:
		return middle_start_x > 0.0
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


static func rescue_ride() -> Chamber:
	var gap := Chamber.new(
		"Rescue",
		Vector2(125, 231),
		Vector2(854, 228),
		[Vector3(-9, 231, 262), Vector3(-9, 465, 566), Vector3(639, 228, 334)],
		[],
		"Who could catch you halfway across?"
	)
	gap.solid_echoes = true
	gap.bell_zone = Rect2(392, 465, 100, 1)
	gap.jump_floor = 1
	gap.hints.append("Run right. Jump from the lower gold strip.")
	gap.hints.append("Leap from the edge, then off your echo.")
	return gap


static func three_high() -> Chamber:
	var spring := Chamber.new(
		"Three high",
		Vector2(84, 321),
		Vector2(843, 195),
		[Vector3(-12, 321, 234), Vector3(-18, 462, 654), Vector3(747, 195, 252)],
		[],
		"Only three cats can trip the spring."
	)
	spring.solid_echoes = true
	spring.middle_start_x = 237
	spring.jump_floor = 1
	spring.bells = [2, 2]
	spring.bell_zone = Rect2(426, 462, 72, 1)
	spring.hints.append("Jump straight up. Let the runner catch you.")
	spring.hints.append("Run off the balcony with a jump. Ride both up.")
	return spring


static func tower(three_bells := false) -> Array[Chamber]:
	var entrance := Chamber.new(
		"The first echo",
		Vector2(365, 450),
		Vector2(858, 362),
		[Vector3(-10, 450, 546), Vector3(575, 362, 400)],
		[Vector2(152, 450)],
		"Try the switch on the left."
	)
	entrance.hints.append("Stay on the switch for two bells.")
	entrance.hints.append("Your echo holds it. Run right and jump.")
	var weight := Chamber.new(
		"The counterweight",
		Vector2(348, 450),
		Vector2(861, 193),
		[Vector3(-10, 450, 439), Vector3(732, 193, 246)],
		[Vector2(90, 450)],
		"The switch on the left wakes the bells."
	)
	weight.bells = [3]
	weight.hints.append("Wait for all three bells, even after the kick.")
	weight.hints.append("Jump on as your echo lowers the lift.")
	weight.lift = Vector3(510, 246, 165)
	weight.low_stop = 446
	weight.door_mask = 0
	var duet := Chamber.new(
		"A pair of hands",
		Vector2(401, 451),
		Vector2(857, 385),
		[Vector3(-6, 451, 535), Vector3(298, 352, 166), Vector3(-8, 252, 268), Vector3(609, 385, 365)],
		[Vector2(168, 451), Vector2(156, 252)],
		"Two switches. Two echoes."
	)
	duet.bells = [2, 2]
	duet.hints.append("Wait two bells on each switch.")
	duet.hints.append("Jump up to the middle step, then left.")
	var shoulder := Chamber.new(
		"On your shoulders",
		Vector2(192, 450),
		Vector2(862, 280),
		[Vector3(-10, 450, 620), Vector3(642, 280, 340)],
		[],
		"That door is a whole cat too high."
	)
	shoulder.hints.append("Wait between the gold marks for two bells.")
	shoulder.hints.append("Land on the blue line. Jump again.")
	shoulder.solid_echoes = true
	shoulder.bell_zone = Rect2(501, 450, 109, 1)
	var spire := Chamber.new(
		"The echo ladder",
		Vector2(783, 469),
		Vector2(103, 175),
		[Vector3(294, 469, 684), Vector3(-10, 175, 272)],
		[],
		"The gold strip listens for a leap."
	)
	spire.solid_echoes = true
	spire.bell_zone = Rect2(294, 469, 159, 1)
	spire.jump_floor = 0
	spire.hints.append("The second bell catches you in midair.")
	spire.hints.append("Board before your echo jumps. Ride up, leap left.")
	var minute := Chamber.new(
		"The long hand",
		Vector2(681, 447),
		Vector2(108, 167),
		[Vector3(372, 447, 606), Vector3(-8, 167, 248)],
		[Vector2(833, 447)],
		"The long hand can carry you."
	)
	minute.hints.append("Two bells on the right. Wait under the clock.")
	minute.hints.append("Jump at 5s remaining. Ride up and leap left.")
	minute.clock_ride = true
	var chime := Chamber.new(
		"The last chime",
		Vector2(744, 465),
		Vector2(852, 170),
		[Vector3(-9, 465, 834), Vector3(756, 170, 222), Vector3(-8, 269, 173)],
		[Vector2(123, 465), Vector2(78, 269)],
		"The hand waits for both switches."
	)
	chime.bells = [1, 2]
	chime.hints.append("Climb the first echo to the high switch.")
	chime.hints.append("Leap from a running echo to the hand. Ride up.")
	chime.solid_echoes = true
	chime.clock_ride = true
	chime.hand_waits = true
	var return_room := Chamber.new(
		"The winder",
		entrance.exit,
		entrance.start,
		[entrance.stone[1], entrance.stone[0]],
		[Vector2(716, 362)],
		"Do you remember that first walk to the switch?"
	)
	return_room.hints.append("Stay on the switch until the chain unwinds.")
	return_room.hints.append("When time stops, follow your echo to the door.")
	return_room.rescue = true
	return_room.bells = []
	if three_bells:
		return [weight, spire, chime]
	return [entrance, weight, duet, shoulder, spire, rescue_ride(), three_high(), minute, chime, return_room]
