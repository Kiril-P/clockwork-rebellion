extends RefCounted
## Directions describe the current lap. The optional hints supply the route.

const Action := TowerKeys.Action
const Trigger := ClockRun.Trigger


static func direction(run: ClockRun, keys: TowerKeys) -> String:
	var room := run.room
	var jump := keys.label(Action.JUMP)
	if room.rescue:
		if run.freed:
			return "The ticking stopped. The door is open."
		if run.pulling_back:
			return "Stay on the switch. The chain is unwinding."
		if run.contacts:
			return "Wait here. Someone is still inside."
		return "You left someone behind."
	if run.finished:
		return ""
	if run.strikes:
		if run.trigger() == Trigger.RIDE:
			return "Stay aboard. The bell saves both jumps."
		if run.trigger() == Trigger.JUMP:
			return "The next bell catches your jump."
		if run.bell_count() == 3:
			return "Stay here. Bell two launches you." if run.strikes == 1 else "Bell three saves the leap."
		return "Stay here. The next bell saves your echo."
	if run.floor_index >= 0 and run.floor_index < room.stone.size() and run.pos.y == room.exit.y:
		if run.door_open:
			return "Run into the lit door."
		if not run.history.is_empty():
			return "Wait at the door for your echo."
	if room.jump_mark:
		if run.history.is_empty():
			return keys.label(Action.LEFT) + "  Run left. Two bells make an echo."
		if run.floor_index == 0:
			return keys.label(Action.RIGHT) + "  Run right.  " + jump + "  Jump at the arrow."
		return "Your echo holds the switch. Run into the door." if run.door_open else "Keep moving right."
	if room.stack_ride and not run.history.is_empty():
		if run.riding_stack():
			if run.door_open and run.frame_index() >= run.history[0].feet.size() - 1:
				return jump + "  Leap right from the top."
			return "Stay aboard. The runner will jump."
		if run.trigger() == Trigger.RIDE:
			return "Land on the runner before it jumps."
		return "Ride both echoes to the spring."
	if run.trigger() == Trigger.JUMP:
		if room.follow_up.has_area() and not run.history.is_empty():
			return jump + "  Jump from the higher gold strip."
		if room.lower_runway or room.stack_ride:
			return "Run right. Jump from gold to record a catch."
		return jump + "  Jump from gold to save a leap."
	if run.trigger() == Trigger.STAND:
		if run.bell_count() == 1:
			return "One bell. Touch gold to save an echo."
		if run.bell_count() == 3:
			return "Stand on gold. Bell two launches you."
		if not run.history.is_empty():
			return "Stand on the free switch for two bells."
		if room.mirror:
			return "Stand on gold. The glass swaps sides."
		if room.backwards:
			return "Reach the switch. Your echo runs backwards."
		if room.plates.size() == 2:
			return "Two bells here. Leave one echo per switch."
		if room.bell_zone.has_area():
			return "Let go on gold. Stand for two bells."
		return "Stand on gold for two bells."
	return _replay(run, keys)


static func _replay(run: ClockRun, keys: TowerKeys) -> String:
	var room := run.room
	var jump := keys.label(Action.JUMP)
	var support := run.floor_index - room.stone.size()
	var helper := run.echo_underfoot()
	if helper >= 0:
		if (room.catch_jump or room.backwards) and run.frame_index() < run.history[helper].feet.size() - 1:
			return "Stay aboard. Your echo will lift you."
		return jump + "  Jump again from your echo."
	if room.clock_ride:
		if support >= 0:
			return "Ride up. Jump as the hand nears the door."
		var passed := run.time > absi(Recording.LENGTH / 2 - room.hand_offset) + 22
		if not room.hand_waits and passed and run.floor_index == 0:
			return keys.label(Action.RETRY) + "  Retry with your echo."
		return "Ride the end of the clock hand."
	if room.lift.z > 0:
		if support == 0:
			if room.ferry_stop:
				return jump + "  Jump off when you reach the far side."
			return "Ride up. Jump right at the top."
		if room.ferry_stop:
			if run.floor_index == 1 and room.solid_echoes:
				return "Climb your echo to the high door."
			return "Jump onto the ferry. It follows the switch."
		return "Jump onto the lift as your echo lowers it."
	if room.backwards:
		return jump + "  Jump straight up. Ride time backwards."
	if room.mirror:
		return "Your echo changed sides. Land on its back."
	if room.lower_runway:
		return "Leap from the edge. Your echo will catch you."
	if room.solid_echoes:
		if room.bell_zone.has_area() and not room.catch_jump:
			return jump + "  Land on the blue line. Jump again."
		return "Jump onto a blue line to ride your echo."
	return "Your echoes hold the switches. Reach the door."


static func miss(run: ClockRun, keys: TowerKeys) -> String:
	if run.time == Recording.LENGTH:
		if run.strikes:
			return "Out of time. Reach gold a little earlier."
		if run.history.is_empty():
			return "Time ran out. You get 10 seconds per lap."
		return "Time ran out. Your echoes stay."
	if run.history.is_empty():
		if run.room.catch_jump:
			return "Jump from gold. The bells save your leap."
		return "Try again. Move when ready."
	if run.room.stack_ride and not run.door_open:
		if run.history.size() == 1:
			return "Missed the ride. Jump straight up this time."
		return "Get on the top cat before the spring fires."
	if run.room.lower_runway:
		return "Missed the catch. Jump from the balcony edge."
	if run.room.jump_mark:
		return "Echo kept. Jump at the arrow with " + keys.label(Action.JUMP) + "."
	return "Echoes kept. " + keys.label(Action.UNDO) + "  Undo the last one."
