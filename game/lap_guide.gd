extends RefCounted
## Only offer controls when a player stops or asks for help.
const Action := TowerKeys.Action


static func recovery(run: ClockRun, keys: TowerKeys) -> String:
	if run.time == Recording.LENGTH:
		return "Time's up. Your echo stays." if not run.history.is_empty() else "One turn of the clock. Try again."
	if run.history.is_empty():
		return ""
	if run.room.stack_ride and not run.door_open:
		return "Stay on the runner." if run.history.size() == 1 else "Missed the spring."
	if run.room.lower_runway:
		return "Missed the catch. Your echo stays."
	return change_route(keys)


static func change_route(keys: TowerKeys) -> String:
	return "%s   Retry     %s   Change echo" % [keys.label(Action.RETRY), keys.label(Action.UNDO)]


static func hint_key(keys: TowerKeys) -> String:
	return keys.label(Action.HINT) + "  Hint"
