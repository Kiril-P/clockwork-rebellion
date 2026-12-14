extends Node2D

var sound := TowerAudio.new()
var tower := Chamber.tower()
var view := TowerView.new()
var room_index := 0
var run: ClockRun
var jump_queued := false
var transition := 0
var save := Keepsake.new()
var file: String
var ending := false
var still_frames := 0


func _ready() -> void:
	add_to_group("kit_sim")
	Kit.sim_version = 2
	add_child(sound)
	add_child(view)
	file = Kit.user_root.path_join("tower-v1.sav")
	save.load_from(file,tower)
	view.muted = save.mute
	view.reduced = save.reduced
	sound.quiet_clock = save.quiet
	AudioServer.set_bus_mute(0,save.mute)
	enter(save.next_room)


func checkpoint() -> void:
	save.mute = view.muted
	save.reduced = view.reduced
	save.quiet = sound.quiet_clock
	save.write_to(file)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and run and run.active and not ending and not transition:
		view.stopped = true
		sound.pause_room(true)
		jump_queued = false
		view.queue_redraw()



func enter(index: int) -> void:
	room_index = index
	run = ClockRun.new(tower[index], save.first)
	ending = false
	view.ending = false
	view.stopped = false
	still_frames = 0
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
	if ending:
		if view.coda_time >= 2.1 and key in [KEY_SPACE, KEY_ENTER, KEY_R]:
			save.first = null
			enter(0)
			sound.pause_room(false)
		return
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
		checkpoint()
	elif key == KEY_T:
		sound.quiet_clock = not sound.quiet_clock
		checkpoint()
		view.flash("Quiet ticking" if sound.quiet_clock else "Normal ticking")
	elif key == KEY_V:
		view.reduced = not view.reduced
		checkpoint()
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
		elif run.room.rescue:
			view.flash("Something is already turning the wheel.")
		elif not run.active or (run.recording.touched == 0 and not run.room.solid_echoes):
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
	if ending:
		view.coda_time += dt
		if view.coda_time>=2.1 and view.coda_time-dt<2.1:
			sound.play("tick")
			sound.music.stop()
		view.queue_redraw()
		return
	if transition > 0:
		transition -= 1
		view.blackout = clampf((25 - transition) / 22.0,0.0,1.0)
		if transition == 0:
			if room_index == tower.size()-1:
				ending = true
				view.ending = true
				view.coda_time = 0.0
				sound.music.stop()
			else:
				enter(room_index + 1)
	else:
		var axis := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
		var held := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
		if not sound.music.playing and not run.freed and (axis != 0 or jump_queued):
			sound.music.play()
		if not run.active and not run.history.is_empty() and not jump_queued and axis == 0:
			still_frames += 1
			if still_frames % 50 == 0:
				sound.play("tick" if still_frames % 100 == 0 else "tock")
		run.advance(axis,jump_queued,held)
		jump_queued = false
		if run.freed and sound.music.playing:
			sound.music.stop()
		if run.finished:
			if room_index == 0:
				save.first = run.first_helper()
			save.next_room = (room_index + 1) % tower.size()
			if save.next_room == 0:
				save.first = null
			checkpoint()
			transition = 42
		view.blackout = maxf(0,view.blackout - dt*3.0)
	view.animate(dt)
