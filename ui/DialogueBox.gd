class_name DialogueBox
extends Control

signal closed

var _speaker_lbl: Label
var _text_lbl: Label
var _next_btn: Button
var _lines: Array = []
var _index: int = 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.03, 0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 120
	panel.offset_right = -120
	panel.offset_top = -230
	panel.offset_bottom = -36
	panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0A0F18", 0.96), Color("#38BDF8", 0.45), 10, 24, 18, 2))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 18)
	_speaker_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	vbox.add_child(_speaker_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text_lbl.add_theme_font_size_override("font_size", 17)
	_text_lbl.add_theme_color_override("font_color", Color("#F1F5F9"))
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_text_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "Lanjut >>"
	_next_btn.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(_next_btn, Color("#1D4ED8"), Color("#2563EB"), Color("#1E40AF"))
	_next_btn.pressed.connect(_on_next)
	btn_row.add_child(_next_btn)

func open(speaker: String, lines: Array) -> void:
	_speaker_lbl.text = speaker
	_lines = lines
	_index = 0
	_show_line()
	visible = true

func _show_line() -> void:
	if _index < _lines.size():
		_text_lbl.text = _lines[_index]
		_next_btn.text = "Tutup" if _index == _lines.size() - 1 else "Lanjut >>"

func _on_next() -> void:
	AudioManager.play_sfx("click")
	_index += 1
	if _index >= _lines.size():
		visible = false
		emit_signal("closed")
	else:
		_show_line()
