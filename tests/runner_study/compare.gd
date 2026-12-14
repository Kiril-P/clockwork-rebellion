extends "res://game/main.gd"

const Preview := preload("res://tests/runner_study/runner_view.gd")
const DUET := 2


class StudyRun:
	extends ClockRun

	func _animate_step(distance: float) -> void:
		if floor_index == -1:
			live_pose = 20 if velocity.y < -530 else 21
			if velocity.y >= 340:
				live_pose = 25
			elif velocity.y >= 170:
				live_pose = 23
			elif velocity.y >= -100:
				live_pose = 22
		elif absf(velocity.x) > 1:
			stride += distance
			live_pose = 9 + int(stride / 14) % 8
			if int(stride / 56) != int((stride - distance) / 56):
				cue.emit("step")
		else:
			live_pose = 1 + (time / 9) % 8
		live_pose *= facing


func _ready() -> void:
	view = Preview.new()
	add_child(sound)
	add_child(view)
	view.settings = save
	sound.settings = save
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	enter(DUET)
	(view as Preview).change_runner(false)


func enter(_index: int) -> void:
	_begin_lap(DUET, StudyRun.new(tower[DUET]))
	view.glass_tint = Color("fffaff")


func checkpoint() -> void:
	# Leave the campaign save alone even on door entry and settings changes.
	pass


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_TAB:
		var preview := view as Preview
		preview.change_runner(not preview.mantle)
	else:
		super._unhandled_key_input(event)
