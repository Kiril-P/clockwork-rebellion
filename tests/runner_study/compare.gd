extends "res://game/main.gd"

const Preview := preload("res://tests/runner_study/runner_view.gd")
const DUET := 2


class StudyRun:
	extends ClockRun

	# Store progress through the action so switching artists can also switch
	# all existing echoes, even when their drawings have different counts.
	func _animate_step(distance: float) -> void:
		var previous := absi(live_pose)
		if floor_index == -1:
			var progress := inverse_lerp(-JUMP, JUMP, velocity.y)
			live_pose = Preview.AIR + clampi(int(progress * 100), 0, 99)
		elif previous >= Preview.AIR and previous < Preview.LAND:
			live_pose = Preview.LAND
		elif previous >= Preview.LAND and previous < Preview.LAND + 5:
			live_pose = previous + 1
		elif absf(velocity.x) > 1:
			var old_step := int(stride / Preview.STEP)
			stride += distance
			live_pose = Preview.RUN + int(stride) % (2 * Preview.STEP)
			if int(stride / Preview.STEP) != old_step:
				cue.emit("step")
		else:
			live_pose = 1 + time
		live_pose *= facing


func _ready() -> void:
	view = Preview.new()
	add_child(sound)
	add_child(view)
	view.settings = save
	sound.settings = save
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	enter(DUET)
	(view as Preview).change_runner(0)
	view.flash("TAB   Runner     B   Backdrop     H   Hint", 3.0)


func enter(_index: int) -> void:
	_begin_lap(DUET, StudyRun.new(tower[DUET]))


func checkpoint() -> void:
	# Leave the campaign save alone even on door entry and settings changes.
	pass


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	var preview := view as Preview
	if event.keycode == KEY_TAB:
		preview.change_runner((preview.runner + 1) % Preview.CAST.size())
		preview.flash(preview.actor.name, 1.0)
	elif event.keycode == KEY_B:
		preview.backdrop = (preview.backdrop + 1) % Preview.ROOMS.size()
		preview.queue_redraw()
	else:
		super._unhandled_key_input(event)
