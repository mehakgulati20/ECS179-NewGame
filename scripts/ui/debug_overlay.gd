## F3 overlay: live numbers from every system plus per-shade state labels, aggro distances and HP rings.
class_name DebugOverlay
extends CanvasLayer

var _label: Label
var _main: Node


func setup(main: Node) -> void:
	_main = main


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(24, 130)
	_label.add_theme_font_size_override(&"font_size", 13)
	_label.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.7))
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 4)
	_label.visible = false
	add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_overlay"):
		_label.visible = not _label.visible
		Shade.debug_visible = _label.visible


func _process(_delta: float) -> void:
	if _label.visible and _main != null and _main.has_method(&"debug_lines"):
		var lines: PackedStringArray = _main.call(&"debug_lines")
		_label.text = "\n".join(lines)


func _exit_tree() -> void:
	Shade.debug_visible = false
