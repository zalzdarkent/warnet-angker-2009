class_name RepairMinigame
extends Control

signal finished(target_id: String)
signal cancelled

const STEPS := ["Cabut & pasang ulang kabel", "Scan error & bad sector", "Reboot perangkat"]

var _target_id: String = ""
var _title_lbl: Label
var _step_lbl: Label
var _progress: ProgressBar
var _progress_lbl: Label
var _buttons: Array[Button] = []
var _current_step: int = 0
var _error_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_CENTER)
	margin.offset_left = -235
	margin.offset_top = -175
	margin.offset_right = 235
	margin.offset_bottom = 175
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("Diagnostik & Perbaikan")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_cancel)

	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 12)
	body.add_theme_constant_override("margin_right", 12)
	body.add_theme_constant_override("margin_top", 8)
	body.add_theme_constant_override("margin_bottom", 10)
	root.add_child(body)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	body.add_child(col)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(_title_lbl, UITheme.FS_MD, UITheme.BLACK, true)
	col.add_child(_title_lbl)

	_step_lbl = Label.new()
	_step_lbl.text = "Klik langkah perbaikan berurutan (1 - 2 - 3):"
	UITheme.label_style(_step_lbl, UITheme.FS_SM, UITheme.TEXT_MUTED)
	col.add_child(_step_lbl)

	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 16
	_progress.max_value = 100
	_progress.show_percentage = false
	_progress.add_theme_stylebox_override("background", UITheme.field_box(0, 0))
	_progress.add_theme_stylebox_override("fill", UITheme.flat_box(UITheme.NAVY, 0, 0))
	col.add_child(_progress)

	_progress_lbl = Label.new()
	UITheme.label_style(_progress_lbl, UITheme.FS_XS, UITheme.TEXT_DIM)
	col.add_child(_progress_lbl)

	for i in range(3):
		var btn := Button.new()
		btn.text = "%d.  %s" % [i + 1, STEPS[i]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size.y = 28
		UITheme.style_button(btn)
		var idx := i
		btn.pressed.connect(func() -> void: _on_step_pressed(idx))
		col.add_child(btn)
		_buttons.append(btn)

	_error_lbl = Label.new()
	UITheme.label_style(_error_lbl, UITheme.FS_SM, UITheme.DANGER, true)
	col.add_child(_error_lbl)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(actions)
	var cancel_btn := Button.new()
	cancel_btn.text = "Batal"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.custom_minimum_size.x = 90
	UITheme.style_button(cancel_btn)
	cancel_btn.pressed.connect(_cancel)
	actions.add_child(cancel_btn)

func open(target_id: String, title: String) -> void:
	_target_id = target_id
	_title_lbl.text = title
	_current_step = 0
	_error_lbl.text = ""
	for b in _buttons:
		b.disabled = false
	_update_progress()
	visible = true

func _update_progress() -> void:
	_progress.value = float(_current_step) / 3.0 * 100.0
	_progress_lbl.text = "%d dari 3 langkah selesai" % _current_step
	for i in range(_buttons.size()):
		var b := _buttons[i]
		if i < _current_step:
			b.text = "OK  %s" % STEPS[i]
			b.add_theme_color_override("font_color", UITheme.SUCCESS)
		elif i == _current_step:
			b.text = "%d.  %s" % [i + 1, STEPS[i]]
			b.add_theme_color_override("font_color", UITheme.NAVY)
		else:
			b.text = "%d.  %s" % [i + 1, STEPS[i]]
			b.add_theme_color_override("font_color", UITheme.BLACK)

func _on_step_pressed(idx: int) -> void:
	AudioManager.play_sfx("click")
	if idx == _current_step:
		_current_step += 1
		_error_lbl.text = ""
		_update_progress()
		if _current_step >= 3:
			_progress.value = 100
			_step_lbl.text = "Perbaikan selesai."
			await get_tree().create_timer(0.45).timeout
			visible = false
			emit_signal("finished", _target_id)
	else:
		_error_lbl.text = "Urutan salah - mulai dari langkah 1."
		_current_step = 0
		_update_progress()

func _cancel() -> void:
	visible = false
	emit_signal("cancelled")
