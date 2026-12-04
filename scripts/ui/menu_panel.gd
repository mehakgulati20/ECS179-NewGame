## Shared base for full-screen menus: a dimmed backdrop with a centered column.
class_name MenuPanel
extends CanvasLayer

var column: VBoxContainer
var _root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	column = VBoxContainer.new()
	column.custom_minimum_size = Vector2(560, 0)
	column.add_theme_constant_override(&"separation", 10)
	center.add_child(column)
	hide_menu()


func show_menu() -> void:
	_root.visible = true
	_focus_first_button.call_deferred()


func is_open() -> bool:
	return _root.visible


func hide_menu() -> void:
	_root.visible = false


func clear_column() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()


func add_label(text: String, size: int = 18, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	column.add_child(label)
	return label


func add_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override(&"font_size", 18)
	button.pressed.connect(on_pressed)
	column.add_child(button)
	return button


## Gamepad and keyboard players need a focused control or menus are unusable.
func _focus_first_button() -> void:
	for child in column.get_children():
		var button := child as Button
		if button != null and not button.disabled and button.is_inside_tree():
			button.grab_focus()
			return
