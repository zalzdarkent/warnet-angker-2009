class_name DialogueBox
extends Control

signal closed

const CHARS_PER_SEC := 42.0

var _panel: PanelContainer
var _speaker_lbl: Label
var _avatar_lbl: Label
var _text_lbl: Label
var _next_btn: Button
var _dots: HBoxContainer
var _hint: Label
var _lines: Array = []
var _index: int = 0
var _reveal_t: float = 0.0
var _revealing: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	set_process(false)

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.012, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_left = 120
	margin.offset_right = -120
	margin.offset_top = -240
	margin.offset_bottom = -34
	add_child(margin)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(UITheme.SURFACE, 0.97), Color(UITheme.ACCENT, 0.40), UITheme.R_LG, 24, 18))
	margin.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)

	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(38, 38)
	avatar.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color(UITheme.ACCENT, 0.12), Color(UITheme.ACCENT, 0.32), 19, 0, 0))
	top.add_child(avatar)
	_avatar_lbl = Label.new()
	_avatar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avatar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.label_style(_avatar_lbl, UITheme.FS_MD, UITheme.ACCENT, true)
	avatar.add_child(_avatar_lbl)

	_speaker_lbl = Label.new()
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.label_style(_speaker_lbl, UITheme.FS_MD, UITheme.ACCENT, true)
	top.add_child(_speaker_lbl)

	_dots = HBoxContainer.new()
	_dots.add_theme_constant_override("separation", 4)
	top.add_child(_dots)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.custom_minimum_size.y = 64
	UITheme.label_style(_text_lbl, UITheme.FS_MD, UITheme.TEXT)
	v.add_child(_text_lbl)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	v.add_child(bottom)

	_hint = UITheme.mono_label("[E] / [ENTER]", UITheme.FS_XS, UITheme.TEXT_DIM)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(_hint)

	_next_btn = Button.new()
	_next_btn.text = "Lanjut  →"
	UITheme.button_variant(_next_btn, UITheme.ButtonVariant.PRIMARY)
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.pressed.connect(_on_next)
	bottom.add_child(_next_btn)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next()

func open(speaker: String, lines: Array) -> void:
	_speaker_lbl.text = speaker
	_avatar_lbl.text = speaker.substr(0, 1).to_upper()
	_lines = lines
	_index = 0
	visible = true
	_rebuild_dots()
	_show_line()
	UITheme.slide_in(_panel, Vector2(0, 26), 0.28)

func _rebuild_dots() -> void:
	for c in _dots.get_children():
		c.queue_free()
	for i in range(_lines.size()):
		var d := PanelContainer.new()
		var active := i == _index
		var col := UITheme.ACCENT if active else UITheme.BORDER
		var sb := UITheme.panel_box(Color(col, 0.9 if active else 0.6), Color(col, 0.9), 3, 0, 0)
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		d.add_theme_stylebox_override("panel", sb)
		d.custom_minimum_size = Vector2(14 if active else 6, 6)
		_dots.add_child(d)

func _show_line() -> void:
	if _index >= _lines.size():
		_close()
		return
	_text_lbl.text = _lines[_index]
	_text_lbl.visible_characters = 0
	_reveal_t = 0.0
	_revealing = true
	set_process(true)
	_next_btn.text = "Lewati" if _index < _lines.size() - 1 else "Tutup"
	_rebuild_dots()

func _process(delta: float) -> void:
	if not _revealing:
		return
	_reveal_t += delta * CHARS_PER_SEC
	_text_lbl.visible_characters = int(_reveal_t)
	if _text_lbl.visible_characters >= _text_lbl.get_total_character_count():
		_finish_reveal()

func _finish_reveal() -> void:
	_revealing = false
	_text_lbl.visible_characters = -1
	set_process(false)
	_next_btn.text = "Tutup" if _index >= _lines.size() - 1 else "Lanjut  →"

func _on_next() -> void:
	AudioManager.play_sfx("click")
	if _revealing:
		_finish_reveal()
		return
	_index += 1
	if _index >= _lines.size():
		_close()
	else:
		_show_line()

func _close() -> void:
	var t := create_tween()
	t.tween_property(_panel, "modulate:a", 0.0, 0.12)
	t.tween_callback(func() -> void:
		visible = false
		_panel.modulate.a = 1.0
		emit_signal("closed")
	)
