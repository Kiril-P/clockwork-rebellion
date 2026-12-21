extends Node2D

const Page := TowerMenu.Page
const Option := TowerMenu.Option
const Action := TowerKeys.Action

enum Route { STORY, THREE_BELLS, RESCUE, THREE_HIGH }

@export var route := Route.STORY

var sound := TowerAudio.new()
@onready var tower := Chamber.tower(route == Route.THREE_BELLS)
var view: TowerView
var menu: TowerMenu
var held_story: ClockRun
var held_tick := 0
var held_hint := 0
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
var focused := true


func _ready() -> void:
	add_to_group("kit_sim")
	Kit.sim_version = 15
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
	if view.opening:
		menu.show(Page.CARD)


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
		focused = false
		if menu.hall:
			menu.hall.launch = false
			menu.hall.drop = false
			menu.hall.enter_buffer = 0
		if menu.page == Page.NONE and not ending and transition == 0:
			menu.show(Page.PAUSE)
		_pause(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		if menu.page in [Page.NONE, Page.CARD]:
			_pause(false)


func _pause(paused: bool) -> void:
	sound.stop_preview()
	view.stopped = paused
	sound.pause_room(paused)
	jump_queued = false
	view.queue_redraw()


func enter(index: int) -> void:
	var memory := save.first
	if tower[index].rescue and memory == null:
		memory = Keepsake._recover({}, tower[0])
	_begin_lap(index, ClockRun.new(tower[index], memory))


func _begin_lap(index: int, lap: ClockRun) -> void:
	sound.stop_preview()
	menu = view.menu
	menu.tower = tower
	menu.practice = held_story != null
	menu.show(Page.NONE)
	room_index = index
	run = lap
	ending = false
	view.ending = false
	view.stopped = false
	wait_for_input()
	view.show_room(run, index)
	if not run.rewound.is_connected(wait_for_input):
		run.rewound.connect(wait_for_input)
		run.cue.connect(view.effect)
		run.cue.connect(sound.play)
	if run.freed:
		sound.stop_all()
	else:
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
		run.lift_x, run.lift_y, run.history.size(), run.strikes, run.struck_at, run.floor_index,
		run.door_open, menu.page, menu.practice,
		[menu.hall.floor_start, menu.hall.pos, menu.hall.velocity, menu.hall.time, menu.hall.echo_ready] if menu.hall else []
	])


func _show(page: TowerMenu.Page, row := 0) -> void:
	if menu.hall and (save.keys.pressed(Action.LEFT) or save.keys.pressed(Action.RIGHT)):
		wait_for_input()
	menu.show(page, row)
	_pause(page not in [Page.CARD, Page.NONE])
	if menu.hall:
		menu.hall.cue.connect(sound.preview)


func _back() -> void:
	match menu.page:
		Page.OPTIONS, Page.ROOMS:
			var row := 1 if menu.page == Page.ROOMS else 2
			_show(menu.parent, row if menu.parent != Page.NONE else 0)
		Page.CONTROLS:
			_show(Page.OPTIONS, Option.CONTROLS)
		Page.PAUSE:
			_show(Page.NONE)
		Page.CARD:
			menu.selection = 0


func _turn_page() -> void:
	if view.opening:
		view.opening = false
		_show(Page.NONE)
		view.show_room(run, room_index)
		sound.play("low")
	elif ending and view.coda_time >= TowerView.LAST_TICK:
		enter(0)


func _visit(index: int) -> void:
	if index == room_index and not ending:
		if view.opening:
			_turn_page()
		else:
			_show(Page.NONE)
		return
	if index == save.next_room:
		if ending:
			enter(0)
		else:
			_restore_story()
		return
	# Keep the actual timeline, including the cat's momentum, rather than
	# serializing a checkpoint or trying to reconstruct it from positions.
	if held_story == null:
		held_story = ClockRun.new(tower[0]) if ending else run
		held_tick = pendulum
		held_hint = 0 if ending else view.hint_level
	view.opening = false
	sound.play("open")
	enter(index)
	view.blackout = 0
	view.flash("Practice    TAB   Rooms", 0.9)


func _restore_story() -> void:
	var story := held_story
	held_story = null
	_begin_lap(save.next_room, story)
	view.hint_level = held_hint
	view.blackout = 0.0
	pendulum = held_tick


func _toggle_screen() -> void:
	var full := DisplayServer.WINDOW_MODE_FULLSCREEN
	var window := DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(window if TowerMenu.fullscreen() else full)
	view.queue_redraw()


func _settings_changed() -> void:
	AudioServer.set_bus_mute(0, save.mute)
	sound.refresh()
	checkpoint()
	view.queue_redraw()


func _set_volume(value: int) -> void:
	var level := clampi(value, 0, 10)
	match menu.selection:
		Option.MUSIC:
			save.music = level
		Option.BELLS:
			save.effects = level
		Option.TICKING:
			save.ticking = level
	_settings_changed()
	sound.preview(["music", "low", "tick"][menu.selection])


func _option(step: int) -> void:
	match menu.selection:
		Option.MUSIC, Option.BELLS, Option.TICKING:
			var current: int = [save.music, save.effects, save.ticking][menu.selection]
			_set_volume(current + step)
		Option.MOTION:
			save.reduced = not save.reduced
			_settings_changed()
		Option.SCREEN:
			_toggle_screen()
		Option.CONTROLS:
			_show(Page.CONTROLS)


func _capture_key(key: int) -> void:
	if key == KEY_ESCAPE:
		menu.message = ""
	elif not save.keys.bind(menu.selection, key):
		menu.message = "Reserved. Try another key."
		return
	else:
		menu.message = "Saved"
		checkpoint()
		sound.preview("low")
	menu.listening = false


func _choose() -> void:
	match menu.page:
		Page.CARD, Page.PAUSE:
			match menu.selection:
				0:
					if menu.page == Page.CARD:
						_turn_page()
					else:
						_show(Page.NONE)
				1:
					if route == Route.STORY:
						_show(Page.ROOMS, room_index)
					else:
						_show(Page.OPTIONS, Option.CONTROLS)
						_show(Page.CONTROLS)
				2:
					_show(Page.OPTIONS)
				3:
					enter(room_index)
				4:
					_restore_story()
		Page.OPTIONS:
			_option(1)
		Page.CONTROLS:
			if menu.selection == TowerKeys.ACTIONS.size():
				save.keys.restore(PackedInt32Array(TowerKeys.DEFAULTS))
				menu.message = "Defaults restored"
				checkpoint()
			else:
				menu.listening = true
				menu.message = ""


func _hall_key(key: int, action: int) -> void:
	var hall := menu.hall
	if key == KEY_ESCAPE:
		_back()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		var door := hall.door_at_feet()
		if door >= 0:
			_visit(door)
		elif hall.floor_index < 0 and hall.velocity.y > 0:
			hall.enter_buffer = 8
	elif action == Action.JUMP:
		hall.launch = true
	elif action in [Action.LEFT, Action.RIGHT]:
		hall.direction = -1 if action == Action.LEFT else 1
	elif key in [KEY_S, KEY_DOWN, KEY_CTRL]:
		hall.drop = true
	elif key in [KEY_Q, KEY_PAGEUP]:
		hall.change_floor(-1)
	elif key in [KEY_E, KEY_PAGEDOWN]:
		hall.change_floor(1)


func _navigate(key: int) -> void:
	var start := menu.selection
	var page := menu.page
	if key == KEY_ESCAPE:
		_back()
	elif key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_choose()
	elif key in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
		var step := -1 if key in [KEY_LEFT, KEY_A] else 1
		if menu.page == Page.OPTIONS:
			_option(step)
		else:
			menu.move(step)
	elif key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		var step := -1 if key in [KEY_UP, KEY_W] else 1
		menu.move(step)
	elif menu.page == Page.PAUSE:
		var action := save.keys.action_for(key)
		if action in [Action.RETRY, Action.UNDO, Action.HINT]:
			_show(Page.NONE)
			_lap_action(action)
	if page == menu.page and start != menu.selection:
		sound.preview("step")


func _unhandled_input(event: InputEvent) -> void:
	if menu.page == Page.NONE:
		if ending and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_turn_page()
		return
	if transition:
		return
	if menu.listening:
		if event is InputEventMouseButton and event.pressed and menu.hit(event.position) == TowerMenu.BACK:
			_capture_key(KEY_ESCAPE)
			view.queue_redraw()
		return
	if event is InputEventMouseMotion:
		if menu.hall:
			return
		if menu.dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_set_volume(floori((event.position.x - TowerMenu.BAR_X) / 7.0) + 1)
		elif event.relative != Vector2.ZERO:
			var row := menu.hit(event.position)
			if row == TowerMenu.RESET:
				row = TowerKeys.ACTIONS.size()
			# Window focus can generate mouse motion without a deliberate choice.
			if row != menu.hovered:
				menu.hovered = row
				view.queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		menu.dragging = false
		if event.pressed:
			_click(event.position)
			view.queue_redraw()


func _click(at: Vector2) -> void:
	var row := menu.hit(at)
	match row:
		TowerMenu.BACK:
			_back()
		TowerMenu.PREVIOUS, TowerMenu.NEXT:
			menu.hall.change_floor(-1 if row == TowerMenu.PREVIOUS else 1)
		TowerMenu.MUTE:
			save.mute = not save.mute
			_settings_changed()
		TowerMenu.QUIET:
			save.quiet = not save.quiet
			_settings_changed()
			sound.preview("tick")
		TowerMenu.RESET:
			menu.selection = TowerKeys.ACTIONS.size()
			_choose()
		-1:
			if menu.page == Page.CARD:
				_turn_page()
		_:
			if menu.hall:
				_visit(row)
				return
			menu.selection = row
			if menu.page == Page.OPTIONS and row <= Option.TICKING:
				if at.x >= TowerMenu.BAR_X and at.x < TowerMenu.BAR_X + 70:
					menu.dragging = true
					_set_volume(floori((at.x - TowerMenu.BAR_X) / 7.0) + 1)
				elif at.x > 150:
					_option(1 if at.x > TowerMenu.BAR_X else -1)
			else:
				_choose()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or transition > 0:
		return
	menu.hovered = -1
	var key: int = event.keycode
	var action := save.keys.action_for(key)
	if menu.listening:
		_capture_key(key)
	elif key == KEY_F11 or (key == KEY_ENTER and event.alt_pressed):
		_toggle_screen()
	elif key == KEY_M:
		save.mute = not save.mute
		_settings_changed()
		view.flash("Sound off" if save.mute else "Sound on")
	elif key == KEY_T:
		save.quiet = not save.quiet
		_settings_changed()
		view.flash("Quiet ticking" if save.quiet else "Normal ticking")
		if menu.page == Page.OPTIONS:
			sound.preview("tick")
	elif key == KEY_V:
		save.reduced = not save.reduced
		_settings_changed()
		view.flash("Reduced motion" if save.reduced else "Full motion")
	elif ending and (view.coda_time < TowerView.LAST_TICK or route != Route.STORY):
		if key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or action == Action.RETRY:
			_turn_page()
	elif key == KEY_TAB and route == Route.STORY and menu.page not in [Page.OPTIONS, Page.CONTROLS]:
		if menu.page == Page.ROOMS:
			_back()
		else:
			_show(Page.ROOMS, room_index)
	elif ending and menu.page == Page.CARD and action == Action.RETRY:
		_turn_page()
	elif menu.hall:
		_hall_key(key, action)
	elif menu.page != Page.NONE:
		_navigate(key)
	elif key == KEY_ESCAPE:
		_show(Page.PAUSE)
	else:
		_lap_action(action)
	view.queue_redraw()


func _lap_action(action: int) -> void:
	if action != Action.HINT and action != -1:
		view.hint_level = 0
	if action == Action.HINT:
		jump_queued = false
		view.next_hint()
	elif action == Action.UNDO:
		if not run.history.is_empty():
			run.undo()
			view.flash("Last echo removed.", 0.9)
		else:
			view.flash("No saved echo yet.", 0.8)
	elif action == Action.RETRY:
		run.retry()
		# Manual retry is deliberate. Keep steering if the key is held.
		waiting_for_press = false
	elif action in [Action.LEFT, Action.RIGHT]:
		last_direction = -1 if action == Action.LEFT else 1
		waiting_for_press = false
	elif action == Action.JUMP:
		jump_queued = true
		waiting_for_press = false


func movement() -> int:
	var right := save.keys.pressed(Action.RIGHT)
	var left := save.keys.pressed(Action.LEFT)
	if right and left:
		return menu.hall.direction if menu.hall else last_direction
	return int(right) - int(left)


func _tick() -> void:
	sound.pulse(pendulum)
	pendulum = (pendulum + 1) % (8 * ClockRun.BEAT)


func _physics_process(dt: float) -> void:
	if view.stopped:
		if menu.hall and focused:
			sound.hall_tick(pendulum + menu.hall.time)
			var door := menu.hall.walk(movement(), save.keys.pressed(Action.JUMP))
			if door >= 0:
				_visit(door)
			view.queue_redraw()
		elif menu.page == Page.OPTIONS and TowerMenu.fullscreen() != menu.shown_fullscreen:
			# The browser may accept fullscreen after the input frame.
			view.queue_redraw()
		return
	if ending:
		view.coda_time += dt
		if view.coda_time >= TowerView.LAST_TICK:
			if route == Route.STORY:
				if view.coda_time - dt < TowerView.LAST_TICK:
					menu.show(Page.CARD)
					sound.wind(0)
				_tick()
			elif view.coda_time - dt < TowerView.LAST_TICK:
				sound.play("high")
		view.queue_redraw()
		return
	if view.hint_level:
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
			if held_story:
				var next := (room_index + 1) % tower.size()
				_restore_story()
				_show(Page.ROOMS, next)
			elif room_index == tower.size() - 1:
				ending = true
				view.ending = true
				pendulum = 0
				view.coda_time = 0.0
				sound.music.stop()
			else:
				enter(room_index + 1)
	else:
		var axis := 0 if waiting_for_press else movement()
		var held := save.keys.pressed(Action.JUMP)
		if not sound.music.playing and not run.freed and (axis != 0 or jump_queued):
			sound.music.play()
		var counting := run.strikes > 0
		run.advance(axis, jump_queued, held)
		if counting and run.active and not run.strikes and not run.finished:
			view.flash("Stay for both bells.", 1.15)
		jump_queued = false
		if run.freed and not sound.silent:
			sound.stop_all()
		if run.finished:
			if run.room.title not in save.cleared:
				save.cleared.append(run.room.title)
			if not held_story:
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
