extends "res://game/main.gd"

const Preview := preload("res://tests/runner_study/runner_view.gd")
const DUET := 3


func _ready() -> void:
	view = Preview.new()
	add_child(sound)
	add_child(view)
	view.settings = save
	sound.settings = save
	enter(DUET)
	(view as Preview).change_runner(2)
	view.flash("TAB   Cat     B   Backdrop     H   Hint", 3.0)


func enter(_index: int) -> void:
	_begin_lap(DUET, ClockRun.new(tower[DUET]))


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
