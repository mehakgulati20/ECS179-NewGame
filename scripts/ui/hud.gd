## In-run HUD.
class_name Hud
extends CanvasLayer

const LOW_LIGHT_RATIO := 0.25
const BAR_COLOR := Color(1.0, 0.78, 0.4)
const LOW_COLOR := Color(1.0, 0.35, 0.3)

var _light_bar: ProgressBar
var _light_fill: StyleBoxFlat
var _light_label: Label
var _purse_label: Label
var _wave_label: Label
var _pulse_label: Label
var _message: Label
var _warning: Label
var _pause_label: Label
var _damage_flash: ColorRect
var _message_left := 0.0
var _time := 0.0
var _low := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_damage_flash = ColorRect.new()
	_damage_flash.color = Color(0.8, 0.1, 0.2, 0.0)
	_damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_damage_flash)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(24, 20)
	root.add_child(top_left)
	_light_label = _make_label(18)
	top_left.add_child(_light_label)
	_light_bar = ProgressBar.new()
	_light_bar.custom_minimum_size = Vector2(320, 18)
	_light_bar.show_percentage = false
	_light_fill = StyleBoxFlat.new()
	_light_fill.bg_color = BAR_COLOR
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.1, 0.1, 0.15, 0.8)
	_light_bar.add_theme_stylebox_override(&"fill", _light_fill)
	_light_bar.add_theme_stylebox_override(&"background", background)
	top_left.add_child(_light_bar)
	_pulse_label = _make_label(14)
	top_left.add_child(_pulse_label)

	var top_right := VBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -284.0
	top_right.offset_right = -24.0
	top_right.offset_top = 20.0
	root.add_child(top_right)
	_wave_label = _make_label(18)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(_wave_label)
	_purse_label = _make_label(18)
	_purse_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(_purse_label)

	_message = _make_centered_label(40, 0.3)
	root.add_child(_message)
	_warning = _make_centered_label(20, 0.78)
	_warning.add_theme_color_override(&"font_color", LOW_COLOR)
	root.add_child(_warning)
	_pause_label = _make_centered_label(36, 0.45)
	_pause_label.text = "Paused\nEsc to resume"
	_pause_label.visible = false
	root.add_child(_pause_label)

	var hint := _make_label(13)
	hint.text = "WASD / stick: row     Space / click / A: pulse (costs light)     Esc: pause"
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 24.0
	hint.offset_top = -34.0
	root.add_child(hint)


func set_light(current: float, maximum: float) -> void:
	_light_bar.max_value = maximum
	_light_bar.value = current
	_light_label.text = "Light  %d / %d" % [ceili(current), roundi(maximum)]
	_low = maximum > 0.0 and current / maximum <= LOW_LIGHT_RATIO
	_warning.text = "Your lantern is guttering - collect embers" if _low else ""


func set_purse(purse: int) -> void:
	_purse_label.text = "Embers  %d" % purse


func set_wave(wave: int, seconds_left: float) -> void:
	_wave_label.text = "Wave %d   %02d s to dawn" % [wave, ceili(seconds_left)]


func set_pulse_status(state: PulseStatus.State, cost: float) -> void:
	_pulse_label.text = PulseStatus.label_for(state, cost)
	match state:
		PulseStatus.State.READY:
			_pulse_label.modulate = Color(1, 0.9, 0.6)
		PulseStatus.State.TOO_DIM:
			_pulse_label.modulate = LOW_COLOR
		_:
			_pulse_label.modulate = Color(0.6, 0.6, 0.7)


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	_message_left = seconds


func set_paused(paused: bool) -> void:
	_pause_label.visible = paused


func flash_damage() -> void:
	_damage_flash.color.a = 0.35


func _process(delta: float) -> void:
	_time += delta
	_damage_flash.color.a = maxf(_damage_flash.color.a - delta * 1.5, 0.0)
	if _message_left > 0.0:
		_message_left -= delta
		_message.modulate.a = clampf(_message_left / 0.4, 0.0, 1.0)
	var color := LOW_COLOR if _low else BAR_COLOR
	if _low and RunSettings.feedback_enabled:
		color = color.lerp(Color.WHITE, 0.3 * (0.5 + 0.5 * sin(_time * 10.0)))
	_light_fill.bg_color = color


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 4)
	return label


func _make_centered_label(size: int, vertical_anchor: float) -> Label:
	var label := _make_label(size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = vertical_anchor
	label.anchor_bottom = vertical_anchor
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
