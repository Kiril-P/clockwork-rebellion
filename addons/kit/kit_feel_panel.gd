class_name KitFeelPanel
extends CanvasLayer
## The F1 feel panel, the same in every game (ONE MORE HIT's tuning panel, generalised; same look).
## One row per float/int script variable of `target` (a Resource such as the game's Tuning/feel.gd), grouped by
## its @export_group headers, edited live. Buttons: Save (to save_path), Defaults, Copy (every value to the
## clipboard as `name = value` lines, ready to paste into feel.gd). Keys (shared keymap, see the kit README):
## F1 opens/closes it (and turns hitboxes on with it), F2 toggles hitboxes alone. Games subclass it for their own
## buttons (_add_buttons) and gate it to dev builds themselves.

var target: Resource
var defaults: Resource  # a fresh instance for Defaults; null = target's script .new()
var save_path := ""  # "" hides Save
var toggle_action := "kit_feel"  # bound to F1 when the game hasn't bound it
var on_change: Callable  # func(name: String): after a value changes (re-apply upgrades etc.)
var on_hitboxes: Callable  # func(on: bool)
var panel: PanelContainer
var _list: VBoxContainer
var _boxes := false


func _ready() -> void:
	if not InputMap.has_action(toggle_action):
		InputMap.add_action(toggle_action)
		var k := InputEventKey.new()
		k.physical_keycode = KEY_F1
		InputMap.action_add_event(toggle_action, k)
	layer = 10
	scale = Vector2(2, 2)
	var theme := Theme.new()
	theme.default_font_size = 8
	panel = PanelContainer.new()
	panel.theme = theme
	panel.position = Vector2(4, 30)
	panel.size = Vector2(200, 230)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.07, 0.92)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	var buttons := HBoxContainer.new()
	outer.add_child(buttons)
	if save_path != "":
		_button(buttons, "Save", save, "Write the values to " + save_path)
	_button(buttons, "Defaults", reset_defaults, "Back to the values in the script")
	_button(buttons, "Copy", copy_values, "Every value to the clipboard, as name = value lines")
	_add_buttons(buttons)
	var hint := Label.new()
	hint.text = "F1 close"
	buttons.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(192, 200)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	refill()
	panel.visible = false


## Game-specific buttons go here (subclasses).
func _add_buttons(_box: HBoxContainer) -> void:
	pass


func _button(box: HBoxContainer, text: String, fn: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(fn)
	box.add_child(b)
	return b


## The tunables of `target`: [name, type] for every float/int script variable, groups as [name, -1].
func tunables() -> Array:
	var out := []
	if target == null:
		return out
	for prop in target.get_property_list():
		if prop.usage & PROPERTY_USAGE_GROUP:
			out.append([prop.name, -1])
		elif prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.type in [TYPE_FLOAT, TYPE_INT]:
			out.append([prop.name, prop.type])
	return out


func refill() -> void:
	for c in _list.get_children():
		c.queue_free()
	for t in tunables():
		if t[1] == -1:
			var head := Label.new()
			head.text = "— " + t[0]
			head.modulate = Color(1, 0.8, 0.4)
			_list.add_child(head)
			continue
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = t[0]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var spin := SpinBox.new()
		spin.min_value = -10000
		spin.max_value = 10000
		spin.step = 1.0 if t[1] == TYPE_INT else 0.01
		spin.custom_minimum_size = Vector2(70, 0)
		spin.value = target.get(t[0])
		var key: String = t[0]
		var is_int: bool = t[1] == TYPE_INT
		spin.value_changed.connect(func(v: float) -> void:
			target.set(key, int(v) if is_int else v)
			if on_change.is_valid():
				on_change.call(key))
		row.add_child(spin)
		_list.add_child(row)


## `name = value` lines for every tunable (what Copy puts on the clipboard).
func values_text() -> String:
	var lines := []
	for t in tunables():
		if t[1] != -1:
			lines.append("%s = %s" % [t[0], var_to_str(target.get(t[0]))])
	return "\n".join(lines)


func copy_values() -> void:
	DisplayServer.clipboard_set(values_text())


func save() -> void:
	if save_path != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save_path.get_base_dir()))
		ResourceSaver.save(target, save_path)


func reset_defaults() -> void:
	var fresh: Resource = defaults if defaults else target.get_script().new()
	for t in tunables():
		if t[1] != -1:
			target.set(t[0], fresh.get(t[0]))
	if on_change.is_valid():
		on_change.call("")
	refill()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F2:
		_boxes = not _boxes
		if on_hitboxes.is_valid():
			on_hitboxes.call(_boxes)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(toggle_action):
		panel.visible = not panel.visible
		_boxes = panel.visible
		if on_hitboxes.is_valid():
			on_hitboxes.call(_boxes)
		get_viewport().set_input_as_handled()
