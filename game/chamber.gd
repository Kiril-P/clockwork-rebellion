class_name Chamber
extends RefCounted

const FLOORS := ["The Gatehouse", "The Belfry", "The Orrery", "The Glassworks"]
const ROOMS_PER_FLOOR := 6

# Platforms are one-way surfaces, stored as (left, top, width).
var title: String
var start: Vector2
var exit: Vector2
var stone: Array[Vector3]
var plates: Array[Vector2]
var plate_half_width := 35.0
var introduction := false
# A moving platform has a rest position and a powered stop.
var lift := Vector3.ZERO
var low_stop := 0.0
var ferry_stop := 0.0
var backwards := false
var mirror := false
var follow_up := Rect2()
var hand_offset := 0
var hand_direction := 1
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


func on_plate(index: int, feet: Vector2) -> bool:
	var distance := (feet - plates[index]).abs()
	return distance.x <= plate_half_width and distance.y <= 1.0


func plate_mask(feet: Vector2) -> int:
	var mask := 0
	for i in plates.size():
		if on_plate(i, feet):
			mask |= 1 << i
	return mask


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
		"Make a running jump from gold to wind the spring."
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
	var rooms := _gatehouse()
	rooms.append_array(_belfry())
	rooms.append_array(_orrery())
	rooms.append_array(_glassworks(rooms[0]))
	if three_bells:
		return [rooms[2], rooms[6], rooms[22]]
	return rooms


static func _gatehouse() -> Array[Chamber]:
	var entrance := Chamber.new(
		"The first echo",
		Vector2(365, 450),
		Vector2(858, 450),
		[Vector3(-10, 450, 985)],
		[Vector2(97, 450)],
		"Hold left all the way to the wall."
	)
	# Keep the approach edges where they were. Holding left through a
	# lesson should keep the plate down all the way to the wall.
	entrance.plate_half_width = 90.0
	entrance.introduction = true
	entrance.hints.append("After two bells, let go and start right.")
	entrance.hints.append("Run right. Your echo holds the door open.")

	var shoulder := Chamber.new(
		"On your shoulders",
		Vector2(192, 450),
		Vector2(912, 280),
		[Vector3(-10, 450, 985), Vector3(642, 280, 340)],
		[],
		"Make a step out of your echo."
	)
	shoulder.hints.append("Run right and keep going through both bells.")
	shoulder.hints.append("Run and jump with your echo. Jump again from its back.")
	shoulder.solid_echoes = true
	# A full run can stay on the brass for the entire second toll.
	shoulder.bell_zone = Rect2(501, 450, 276, 1)

	var weight := Chamber.new(
		"The counterweight",
		Vector2(348, 450),
		Vector2(861, 193),
		[Vector3(-10, 450, 508), Vector3(732, 193, 246)],
		[Vector2(66, 450)],
		"Watch the lift while you hold the switch."
	)
	weight.plate_half_width = 59.0
	weight.hints.append("Let your echo push the switch for you.")
	weight.hints.append("Run straight onto the lift. Jump at the top.")
	weight.lift = Vector3(498, 246, 177)
	weight.low_stop = 450
	weight.door_mask = 0

	var duet := Chamber.new(
		"A pair of hands",
		Vector2(401, 451),
		Vector2(857, 385),
		[Vector3(-6, 451, 535), Vector3(298, 352, 166), Vector3(-8, 252, 268), Vector3(609, 385, 365)],
		[Vector2(168, 451), Vector2(156, 252)],
		"Reach the high switch via the middle ledge."
	)
	duet.bells = [2, 2]
	duet.hints.append("Leave an echo on each switch, in either order.")
	duet.hints.append("Run right along the bottom. Jump the gap.")

	var relay := Chamber.new(
		"The relay",
		Vector2(377, 450),
		Vector2(844, 363),
		[Vector3(-10, 450, 522), Vector3(603, 363, 380)],
		[Vector2(242, 450)],
		"The wired plate opens the door while you stand on it."
	)
	relay.plate_half_width = 56
	relay.bell_zone = Rect2(0, 450, 102, 1)
	relay.hints.append("Pause on the plate before visiting the bell.")
	relay.hints.append("Give your echo time on the plate while you cross.")

	var steps := Chamber.new(
		"Step by step",
		Vector2(96, 474),
		Vector2(858, 132),
		[Vector3(-12, 474, 459), Vector3(456, 300, 204), Vector3(693, 132, 279)],
		[Vector2(354, 474), Vector2(579, 300)],
		"A cat on the low switch can be your first step."
	)
	steps.solid_echoes = true
	steps.bells = [2, 1]
	steps.hints.append("Use the low switch to reach the high one.")
	steps.hints.append("Jump from each cat in turn.")
	return [entrance, shoulder, weight, duet, relay, steps]


static func _belfry() -> Array[Chamber]:
	var spire := Chamber.new(
		"The echo ladder",
		Vector2(783, 469),
		Vector2(103, 181),
		[Vector3(294, 469, 684), Vector3(-10, 181, 272)],
		[],
		"The gold strip listens for a leap."
	)
	spire.solid_echoes = true
	spire.bell_zone = Rect2(294, 469, 159, 1)
	spire.jump_floor = 0
	spire.hints.append("The second bell catches you in midair.")
	spire.hints.append("Board before your echo jumps. Ride up, leap left.")
	var jump := Chamber.new(
		"Long jump",
		Vector2(84, 465),
		Vector2(867, 270),
		[Vector3(-12, 465, 396), Vector3(627, 270, 345)],
		[],
		"Distance matters as much as height."
	)
	jump.jump_floor = 0
	jump.solid_echoes = true
	jump.bell_zone = Rect2(315, 465, 69, 1)
	jump.hints.append("Record a running jump near the very edge.")
	jump.hints.append("Jump onto the runner. Let it take you out.")

	var leapfrog := Chamber.new(
		"Leapfrog",
		Vector2(81, 474),
		Vector2(882, 144),
		[Vector3(-12, 474, 372), Vector3(405, 327, 234), Vector3(756, 144, 216)],
		[],
		"Jump right near the end of the lower strip."
	)
	leapfrog.jump_floor = 0
	leapfrog.solid_echoes = true
	leapfrog.bells = [2, 2]
	leapfrog.bell_zone = Rect2(216, 474, 126, 1)
	leapfrog.follow_up = Rect2(525, 327, 114, 1)
	leapfrog.hints.append("Climb the first jump to the second strip.")
	leapfrog.hints.append("Jump from the first cat onto the second runner.")

	var reverse := Chamber.new(
		"Backwards bell",
		Vector2(333, 237),
		Vector2(759, 132),
		[Vector3(270, 237, 144), Vector3(-12, 459, 507), Vector3(471, 132, 501)],
		[Vector2(141, 459)],
		"What would a fall look like in reverse?"
	)
	reverse.backwards = true
	reverse.solid_echoes = true
	reverse.door_mask = 0
	reverse.hints.append("Run off the left edge onto the switch.")
	reverse.hints.append("Jump straight up. Ride the fall backwards.")
	return [spire, rescue_ride(), jump, three_high(), leapfrog, reverse]


static func _orrery() -> Array[Chamber]:
	var minute := Chamber.new(
		"The long hand",
		Vector2(681, 432),
		Vector2(108, 167),
		[Vector3(372, 432, 606), Vector3(-8, 167, 248)],
		[Vector2(833, 432)],
		"The long hand can carry you."
	)
	minute.hints.append("Two bells on the right. Wait under the clock.")
	minute.hints.append("Jump at six o'clock. Ride up and leap left.")
	minute.hand_offset = Recording.LENGTH / 4
	minute.clock_ride = true
	var ferry := Chamber.new(
		"Night ferry",
		Vector2(201, 453),
		Vector2(858, 318),
		[Vector3(-12, 453, 270), Vector3(765, 318, 207)],
		[Vector2(63, 453)],
		"What leaves the dock when you walk away?"
	)
	ferry.lift = Vector3(282, 408, 159)
	ferry.ferry_stop = 618
	ferry.hints.append("Leave your echo on the switch to send the ferry.")
	ferry.hints.append("Jump right as the new lap begins. Ride across.")

	var strokes := Chamber.new(
		"Two strokes",
		Vector2(204, 456),
		Vector2(462, 144),
		[Vector3(-12, 456, 279), Vector3(711, 321, 261), Vector3(303, 144, 312)],
		[Vector2(60, 456), Vector2(744, 321)],
		"The ferry goes out. How will you come back?"
	)
	strokes.lift = Vector3(282, 411, 156)
	strokes.ferry_stop = 594
	strokes.bells = [2, 1]
	strokes.solid_echoes = true
	strokes.hints.append("Sail to the switch on the far side.")
	strokes.hints.append("Return on the next lap. Leap left off that cat.")

	var escape := Chamber.new(
		"The escapement",
		Vector2(78, 480),
		Vector2(858, 144),
		[Vector3(-12, 480, 363), Vector3(753, 144, 219)],
		[],
		"Even at six the hand is out of reach."
	)
	escape.clock_ride = true
	escape.solid_echoes = true
	escape.bell_zone = Rect2(216, 480, 84, 1)
	escape.jump_floor = 0
	escape.hand_offset = 420
	escape.hand_direction = -1
	escape.hints.append("Ride a running jump up towards the dial.")
	escape.hints.append("Land on the hand below you. Ride it right.")

	var undertow := Chamber.new(
		"Undertow",
		Vector2(210, 465),
		Vector2(858, 303),
		[Vector3(-9, 465, 309), Vector3(762, 303, 210)],
		[Vector2(159, 465)],
		"The plate brings the ferry in. Leaving sends it back."
	)
	undertow.plate_half_width = 47
	undertow.bell_zone = Rect2(0, 465, 78, 1)
	undertow.lift = Vector3(624, 387, 141)
	undertow.ferry_stop = 315
	undertow.door_mask = 0
	undertow.hints.append("Call the ferry all the way in, then ring the bell.")
	undertow.hints.append("Meet the ferry as your echo calls it in.")

	var tide := Chamber.new(
		"High tide",
		Vector2(435, 450),
		Vector2(876, 141),
		[Vector3(-12, 450, 546), Vector3(687, 141, 285)],
		[Vector2(135, 450), Vector2(411, 450)],
		"Each cat winds half a turn."
	)
	tide.clock_ride = true
	tide.hand_waits = true
	tide.solid_echoes = true
	tide.bells = [2, 1]
	tide.hints.append("Put a cat on both switches before the hand rises.")
	tide.hints.append("Jump from the right cat onto the rising hand.")
	return [minute, ferry, strokes, escape, undertow, tide]


static func _glassworks(entrance: Chamber) -> Array[Chamber]:
	var glass := Chamber.new(
		"Through glass",
		Vector2(381, 456),
		Vector2(873, 294),
		[Vector3(-12, 456, 492), Vector3(654, 456, 318), Vector3(711, 294, 261)],
		[Vector2(762, 456)],
		"Which way does the cat in the glass walk?"
	)
	glass.solid_echoes = true
	glass.mirror = true
	glass.plate_half_width = 60
	glass.bell_zone = Rect2(78, 456, 255, 1)
	glass.hints.append("Stop when your reflection is on the plate.")
	glass.hints.append("Jump the gap. Climb your reflection to the door.")

	var march := Chamber.new(
		"Countermarch",
		Vector2(480, 459),
		Vector2(93, 192),
		[Vector3(177, 459, 795), Vector3(-12, 192, 216)],
		[],
		"Two cats can run in opposite directions."
	)
	march.solid_echoes = true
	march.mirror = true
	march.jump_floor = 0
	march.bell_zone = Rect2(663, 459, 120, 1)
	march.hints.append("Run right and jump. Your echo will leap left.")
	march.hints.append("Run left with it. Board early and ride up.")

	var wind := Chamber.new(
		"Second wind",
		Vector2(138, 369),
		Vector2(846, 123),
		[Vector3(-12, 369, 417), Vector3(588, 465, 384), Vector3(654, 123, 318)],
		[Vector2(768, 465)],
		"A jump played backwards still has a peak."
	)
	wind.backwards = true
	wind.solid_echoes = true
	wind.door_mask = 0
	wind.hints.append("Run and jump across the gap to the low switch.")
	wind.hints.append("Ride back up. Jump right at the top of the arc.")

	var crossing := Chamber.new(
		"The crossing",
		Vector2(639, 246),
		Vector2(105, 138),
		[Vector3(492, 246, 309), Vector3(-12, 465, 984), Vector3(-12, 138, 225)],
		[Vector2(168, 465)],
		"The glass turns a fall both ways."
	)
	crossing.backwards = true
	crossing.mirror = true
	crossing.solid_echoes = true
	crossing.door_mask = 0
	crossing.hints.append("Drop to the left switch. Look across the glass.")
	crossing.hints.append("Jump in place. Ride back up, then leap left.")

	var chime := Chamber.new(
		"The last chime",
		Vector2(744, 465),
		Vector2(852, 170),
		[Vector3(-9, 465, 834), Vector3(756, 170, 222), Vector3(-8, 269, 173)],
		[Vector2(123, 465), Vector2(78, 269)],
		"Save the low switch first. Approach at a run."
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
		entrance.stone.duplicate(),
		[Vector2(716, 450)],
		"Do you remember that first walk to the switch?"
	)
	return_room.hints.append("Stay on the switch until the chain unwinds.")
	return_room.hints.append("When time stops, follow your echo to the door.")
	return_room.rescue = true
	return_room.bells = []
	return [glass, march, wind, crossing, chime, return_room]
