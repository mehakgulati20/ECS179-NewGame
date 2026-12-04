## Title screen.
extends Control

var _column: VBoxContainer


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.02, 0.03, 0.06)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.custom_minimum_size = Vector2(520, 0)
	_column.add_theme_constant_override(&"separation", 10)
	center.add_child(_column)
	_build()


func _build() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_label("LANTERN DRIFT", 48, Color(1, 0.85, 0.55))
	_label("Your light is your health, your weapon and your eyes.\nSpend it to survive the night.", 16, Color(0.85, 0.85, 0.9))
	var start := _button("Set sail", _on_start)
	_label("Playtest condition (facilitator only)", 13, Color(0.55, 0.55, 0.65))
	_button("Economy: %s" % RunSettings.tuning_key, _cycle.bind(&"tuning"))
	_button("Spawn director: %s" % RunSettings.director_name(), _cycle.bind(&"director"))
	_button("Feedback: %s" % ("on" if RunSettings.feedback_enabled else "off"), _cycle.bind(&"feedback"))
	_button("Quit", get_tree().quit)
	start.grab_focus.call_deferred()


func _cycle(which: StringName) -> void:
	match which:
		&"tuning":
			RunSettings.cycle_tuning()
		&"director":
			RunSettings.cycle_director()
		&"feedback":
			RunSettings.feedback_enabled = not RunSettings.feedback_enabled
	var index := _column.get_children().find(get_viewport().gui_get_focus_owner())
	_build()
	if index >= 0:
		(_column.get_child(index) as Control).grab_focus.call_deferred()


func _on_start() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _label(text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	_column.add_child(label)


func _button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 42)
	button.pressed.connect(on_pressed)
	_column.add_child(button)
	return button
