extends CanvasLayer

var _status: Label
var _message: Label
var _panel: PanelContainer
var _panel_text: Label


func _ready() -> void:
	_status = _label(24)
	_status.position = Vector2(24, 18)
	add_child(_status)

	_message = _label(34)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 110
	add_child(_message)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.05, 0.05, 0.82)
	style.border_color = Color("c79a3a")
	style.set_border_width_all(2)
	style.set_content_margin_all(36)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(_panel)
	_panel_text = _label(26)
	_panel_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_panel_text)


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("f5ead0"))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func status(text: String) -> void:
	_status.text = text


func message(text: String) -> void:
	_message.text = text


func panel(text: String) -> void:
	_panel_text.text = text
	_panel.visible = text != ""
