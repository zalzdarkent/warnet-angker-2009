class_name RepairMinigame
extends Control

signal finished(target_id: String)
signal cancelled

var _target_id: String = ""
var _title_lbl: Label
var _step_lbl: Label
var _progress_lbl: Label
var _buttons: Array[Button] = []
var _current_step: int = 0
const STEPS := ["1. Cabut & Pasang Ulang Kabel", "2. Scan Error & Bad Sector", "3. Reboot Perangkat"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 0.84)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_top = -175
	panel.offset_right = 250
	panel.offset_bottom = 175
	panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0D131D"), Color("#2E445E"), 10, 24, 20, 2))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
	vbox.add_child(_title_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 14)
	_progress_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	vbox.add_child(_progress_lbl)

	_step_lbl = Label.new()
	_step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_lbl.add_theme_font_size_override("font_size", 15)
	_step_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	vbox.add_child(_step_lbl)

	for i in range(3):
		var btn := Button.new()
		btn.text = STEPS[i]
		btn.add_theme_font_size_override("font_size", 15)
		UITheme.style_button(btn, Color("#1E293B"), Color("#334155"), Color("#0F172A"))
		var idx := i
		btn.pressed.connect(func(): _on_step_pressed(idx))
		vbox.add_child(btn)
		_buttons.append(btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Batal (ESC)"
	cancel_btn.add_theme_font_size_override("font_size", 14)
	UITheme.style_button(cancel_btn, Color("#3F1D24"), Color("#632934"), Color("#2A1116"), Color("#FCA5A5"))
	cancel_btn.pressed.connect(func():
		visible = false
		emit_signal("cancelled")
	)
	vbox.add_child(cancel_btn)

func open(target_id: String, title: String) -> void:
	_target_id = target_id
	_title_lbl.text = "DIAGNOSTIK & PERBAIKAN: " + title
	_step_lbl.text = "Klik langkah perbaikan secara berurutan (1 -> 2 -> 3):"
	_step_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	_current_step = 0
	_update_progress()
	for b in _buttons:
		b.disabled = false
	visible = true

func _update_progress() -> void:
	_progress_lbl.text = "Progres: %d / 3 selesai" % _current_step

func _on_step_pressed(idx: int) -> void:
	AudioManager.play_sfx("click")
	if idx == _current_step:
		_buttons[idx].disabled = true
		_current_step += 1
		_update_progress()
		if _current_step >= 3:
			visible = false
			emit_signal("finished", _target_id)
	else:
		_step_lbl.text = "Urutan salah! Mulai ulang dari langkah 1."
		_step_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
		_current_step = 0
		_update_progress()
		for b in _buttons:
			b.disabled = false
