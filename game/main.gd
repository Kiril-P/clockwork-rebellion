extends Node2D

enum Route { STORY, THREE_BELLS, RESCUE, THREE_HIGH }

@export var route := Route.STORY

var sound := TowerAudio.new()
@onready var tower := Chamber.tower(route == Route.THREE_BELLS)
var view: TowerView
var room_index := 0
var run: ClockRun
var jump_queued := false
var transition := 0
var save := Keepsake.new()
var file: String
var ending := false
var pendulum := 1
var waiting_for_press := true
var last_direction := 0


func _ready() -> void:
	add_to_group("kit_sim")
	Kit.sim_version = 10
	view = TowerView.new()
	add_child(sound)
	add_child(view)
	if route == Route.THREE_HIGH:
		tower = [Chamber.three_high()]
		file = Kit.user_root.path_join("three-high.sav")
	elif route == Route.RESCUE:
		tower = [Chamber.rescue_ride()]
		file = Kit.user_root.path_join("rescue.sav")
	else:
		file = Kit.user_root.path_join("three-bells.sav" if route == Route.THREE_BELLS else "tower-v1.sav")
	save.load_from(file, tower)
	view.settings = save
	sound.settings = save
	AudioServer.set_bus_mute(0, save.mute)
	view.opening = route == Route.STORY
	enter(save.next_room)


func checkpoint() -> void:
	save.write_to(file, tower)


func _notification(what: int) -> void:
	if not run:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and get_tree().auto_accept_quit and not OS.has_feature("web"):
		# Give the audio mixer time to release the playing streams before shutdown.
		get_tree().auto_accept_quit = false
		sound.stop_all()
		process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().create_timer(0.12).timeout.connect(get_tree().quit)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and (view.opening or ending or transition > 0):
		# Only a playable lap needs an explicit resume.
		_pause(false)


func _pause(paused: bool) -> void:
	view.stopped = paused
	sound.pause_room(paused)
	jump_queued = false
	view.queue_redraw()


func enter(index: int) -> void:
	_begin_lap(index, ClockRun.new(tower[index], save.first))


func _begin_lap(index: int, lap: ClockRun) -> void:
	room_index = index
	run = lap
	ending = false
	view.ending = false
	view.stopped = false
	wait_for_input()
	view.show_room(run, index)
	run.rewound.connect(wait_for_input)
	run.cue.connect(view.effect)
	run.cue.connect(sound.play)
	sound.wind(index if route == Route.STORY else 0)
	sound.pause_room(false)
	transition = 0


func wait_for_input() -> void:
	jump_queued = false
	# A bell or fall must not walk a held direction off the next ledge.
	waiting_for_press = true


func kit_checksum() -> int:
	return hash([
		room_index, view.opening, ending, run.time, run.pos, run.velocity, run.powered,
		run.lift_y, run.history.size(), run.strikes, run.struck_at, run.floor_index, run.door_open
	])


func _turn_page() -> void:
	if view.opening:
		view.opening = false
		_pause(false)
		view.show_room(run, room_index)
		sound.play("low")
	elif ending and view.coda_time >= TowerView.LAST_TICK:
		enter(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_turn_page()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or transition > 0:
		return
	var key: int = event.keycode
	var action := save.keys.action_for(key)
	if key == KEY_F11 or (key == KEY_ENTER and event.alt_pressed):
		var windowed := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if windowed else DisplayServer.WINDOW_MODE_WINDOWED
		)
	elif key == KEY_M:
		save.mute = not save.mute
		AudioServer.set_bus_mute(0, save.mute)
		checkpoint()
	elif key == KEY_T:
		save.quiet = not save.quiet
		sound.refresh()
		checkpoint()
		view.flash("Quiet ticking" if save.quiet else "Normal ticking")
	elif key == KEY_V:
		save.reduced = not save.reduced
		checkpoint()
	elif view.opening or ending:
		if key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or (ending and action == TowerKeys.Action.RETRY):
			_turn_page()
	elif key == KEY_ESCAPE:
		_pause(not view.stopped)
	elif view.stopped:
		if action == TowerKeys.Action.RETRY:
			view.stopped = false
			enter(room_index)
	elif action == TowerKeys.Action.HINT:
		view.next_hint()
	elif action == TowerKeys.Action.UNDO:
		if not run.history.is_empty():
			run.undo()
			view.flash("Last echo removed")
	elif action == TowerKeys.Action.RETRY:
		run.retry()
		# Manual retry is deliberate. Keep steering if the key is held.
		waiting_for_press = false
	elif action in [TowerKeys.Action.LEFT, TowerKeys.Action.RIGHT]:
		last_direction = -1 if action == TowerKeys.Action.LEFT else 1
		waiting_for_press = false
	elif action == TowerKeys.Action.JUMP:
		jump_queued = true
		waiting_for_press = false
	view.queue_redraw()


func movement() -> int:
	var right := save.keys.pressed(TowerKeys.Action.RIGHT)
	var left := save.keys.pressed(TowerKeys.Action.LEFT)
	return last_direction if right and left else int(right) - int(left)


func _tick() -> void:
	sound.pulse(pendulum)
	pendulum = (pendulum + 1) % (8 * ClockRun.BEAT)


func _physics_process(dt: float) -> void:
	if view.stopped:
		return
	if ending:
		view.coda_time += dt
		if view.coda_time >= TowerView.LAST_TICK:
			if route == Route.STORY:
				if view.coda_time - dt < TowerView.LAST_TICK:
					sound.wind(0)
				_tick()
			elif view.coda_time - dt < TowerView.LAST_TICK:
				sound.play("high")
		view.queue_redraw()
		return
	# The pendulum runs through a handoff, even while the next lap waits.
	if not run.freed:
		_tick()
	if view.opening:
		view.age += dt
		view.queue_redraw()
		return
	if transition > 0:
		transition -= 1
		view.blackout = clampf((25 - transition) / 22.0, 0.0, 1.0)
		if transition == 0:
			if room_index == tower.size() - 1:
				ending = true
				view.ending = true
				pendulum = 0
				view.coda_time = 0.0
				sound.music.stop()
			else:
				enter(room_index + 1)
	else:
		var axis := 0 if waiting_for_press else movement()
		var held := save.keys.pressed(TowerKeys.Action.JUMP)
		if not sound.music.playing and not run.freed and (axis != 0 or jump_queued):
			sound.music.play()
		run.advance(axis, jump_queued, held)
		jump_queued = false
		if run.freed and not sound.silent:
			sound.stop_all()
		if run.finished:
			if run.room.title not in save.cleared:
				save.cleared.append(run.room.title)
			if room_index == 0:
				save.first = run.first_helper()
			save.next_room = (room_index + 1) % tower.size()
			if save.next_room == 0:
				save.first = null
			checkpoint()
			transition = 42
		# The first step in a new room must be visible even during the wipe.
		view.blackout = 0.0 if run.active else maxf(0, view.blackout - dt * 3.0)
	view.animate(dt)
