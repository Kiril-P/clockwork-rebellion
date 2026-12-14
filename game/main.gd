extends Node2D

var sound := TowerAudio.new()
var tower := Chamber.tower()
var view := TowerView.new()
var room_index := 0
var run: ClockRun
var jump_queued := false
var transition := 0


func _ready() -> void:
	add_to_group("kit_sim")
	Kit.sim_version = 1
	add_child(sound)
	add_child(view)
	enter(0)


func enter(index: int) -> void:
	room_index = index
	run = ClockRun.new(tower[index])
	view.show_room(run,index)
	run.cue.connect(view.effect)
	run.cue.connect(sound.play)
	sound.pause_room(false)
	transition = 0
	jump_queued = false


func kit_checksum() -> int:
	return hash([room_index,run.time,run.pos,run.velocity,run.powered,run.lift_y,run.history.size()])


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or transition > 0:
		return
	var key: int = event.keycode
	if key == KEY_ESCAPE:
		view.stopped = not view.stopped
		sound.pause_room(view.stopped)
		jump_queued = false
	elif key == KEY_F11 or (key == KEY_ENTER and event.alt_pressed):
		var windowed := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if windowed else DisplayServer.WINDOW_MODE_WINDOWED)
	elif key == KEY_M:
		view.muted = not view.muted
		AudioServer.set_bus_mute(0,view.muted)
	elif key == KEY_T:
		sound.quiet_clock = not sound.quiet_clock
		view.flash("Quiet ticking" if sound.quiet_clock else "Normal ticking")
	elif key == KEY_V:
		view.reduced = not view.reduced
	elif view.stopped:
		if key == KEY_R:
			view.stopped = false
			enter(room_index)
	elif key == KEY_H:
		view.hint = not view.hint
		view.notice_for = 0
	elif key == KEY_BACKSPACE:
		if not run.history.is_empty():
			run.undo()
			view.flash("Last echo removed")
	elif key == KEY_R:
		enter(room_index)
		sound.play("rewind")
	elif key == KEY_E:
		if run.history.size() >= ClockRun.MAX_COPIES:
			view.flash("Backspace removes the last echo")
		elif run.recording.touched == 0:
			view.flash("Step on a switch first")
		elif run.room.lift.z > 0 and run.contacts:
			view.flash("Step off first so the lift can rise")
		elif run.floor_index < 0:
			view.flash("Land to leave an echo")
		else:
			run.rewind(true)
			view.notice_for = 0
	elif key in [KEY_SPACE, KEY_UP, KEY_W]:
		jump_queued = true
	view.queue_redraw()


func _physics_process(dt: float) -> void:
	if view.stopped:
		return
	if transition > 0:
		transition -= 1
		view.blackout = clampf((25 - transition) / 22.0,0.0,1.0)
		if transition == 0:
			enter((room_index + 1) % tower.size())
	else:
		var axis := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
		var held := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
		run.advance(axis,jump_queued,held)
		jump_queued = false
		if run.finished:
			transition = 42
		view.blackout = maxf(0,view.blackout - dt*3.0)
	view.animate(dt)
