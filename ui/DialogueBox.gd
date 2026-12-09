class_name DialogueBox
extends Control

signal closed

var _panel: PanelContainer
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
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_left = 130
	margin.offset_right = -130
	margin.offset_top = -232
	margin.offset_bottom = -36
	add_child(margin)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_panel.add_child(v)

	var bar := UITheme.titlebar("Percakapan")
	v.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_close)

	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 10)
	body.add_theme_constant_override("margin_right", 10)
	body.add_theme_constant_override("margin_top", 8)
	body.add_theme_constant_override("margin_bottom", 10)
	v.add_child(body)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	body.add_child(col)

	_speaker_lbl = Label.new()
	UITheme.label_style(_speaker_lbl, UITheme.FS_MD, UITheme.NAVY, true)
	col.add_child(_speaker_lbl)

	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", UITheme.field_box(10, 8))
	col.add_child(field)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.label_style(_text_lbl, UITheme.FS_MD, UITheme.BLACK)
	field.add_child(_text_lbl)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	actions.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(actions)

	var hint := Label.new()
	hint.text = "[ENTER] / [E]"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.label_style(hint, UITheme.FS_XS, UITheme.TEXT_DIM)
	actions.add_child(hint)

	_next_btn = Button.new()
	_next_btn.text = "Lanjut >"
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.custom_minimum_size = Vector2(110, 26)
	UITheme.style_button(_next_btn, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.NAVY)
	_next_btn.pressed.connect(_on_next)
	actions.add_child(_next_btn)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next()

func open(speaker: String, lines: Array) -> void:
	_speaker_lbl.text = speaker
	_lines = lines
	_index = 0
	visible = true
	_show_line()

func _show_line() -> void:
	_text_lbl.text = str(_lines[_index])
	_next_btn.text = "Tutup" if _index >= _lines.size() - 1 else "Lanjut >"

func _on_next() -> void:
	AudioManager.play_sfx("click")
	_index += 1
	if _index >= _lines.size():
		_close()
	else:
		_show_line()

func _close() -> void:
	visible = false
	emit_signal("closed")
