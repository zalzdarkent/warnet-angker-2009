class_name RepairMinigame
extends Control

signal finished(target_id: String)
signal cancelled

const STEPS := ["Cabut & pasang ulang kabel", "Scan error & bad sector", "Reboot perangkat"]

var _target_id: String = ""
var _panel: PanelContainer
var _title_lbl: Label
var _step_lbl: Label
var _progress_lbl: Label
var _bar: ProgressBar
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
	bg.color = Color(0.02, 0.015, 0.012, 0.84)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -300
	_panel.offset_top = -215
	_panel.offset_right = 300
	_panel.offset_bottom = 215
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_LG, 26, 22))
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(UITheme.chip("DIAGNOSTIK", UITheme.ACCENT))
	head.add_child(UITheme.spacer(true))
	head.add_child(UITheme.mono_label("TERMINAL SERVIS v2.1", UITheme.FS_XS, UITheme.TEXT_DIM))

	_title_lbl = UITheme.heading("", UITheme.FS_LG, UITheme.TEXT)
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_title_lbl)

	_step_lbl = UITheme.body("Klik langkah perbaikan secara berurutan (1 → 2 → 3):", UITheme.FS_SM, UITheme.TEXT_MUTED)
	v.add_child(_step_lbl)

	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 12)
	v.add_child(bar_row)
	_bar = ProgressBar.new()
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.custom_minimum_size.y = 10
	_bar.max_value = 100
	_bar.show_percentage = false
	var bar_bg := UITheme.panel_box(UITheme.SURFACE_3, UITheme.BORDER_SOFT, 5, 0, 0)
	var bar_fill := UITheme.panel_box(UITheme.ACCENT, UITheme.ACCENT, 5, 0, 0)
	_bar.add_theme_stylebox_override("background", bar_bg)
	_bar.add_theme_stylebox_override("fill", bar_fill)
	bar_row.add_child(_bar)
	_progress_lbl = UITheme.mono_label("0 / 3", UITheme.FS_XS, UITheme.TEXT_MUTED)
	bar_row.add_child(_progress_lbl)

	v.add_child(UITheme.divider())

	for i in range(3):
		var btn := Button.new()
		btn.text = "%d   %s" % [i + 1, STEPS[i]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		var idx := i
		btn.pressed.connect(func() -> void: _on_step_pressed(idx))
		v.add_child(btn)
		_buttons.append(btn)

	_error_lbl = UITheme.mono_label("", UITheme.FS_XS, UITheme.DANGER)
	_error_lbl.custom_minimum_size.y = 16
	v.add_child(_error_lbl)

	var cancel_btn := Button.new()
	cancel_btn.text = "Batalkan perbaikan  [ESC]"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	UITheme.button_variant(cancel_btn, UITheme.ButtonVariant.GHOST)
	cancel_btn.pressed.connect(func() -> void:
		visible = false
		emit_signal("cancelled")
	)
	v.add_child(cancel_btn)

func open(target_id: String, title: String) -> void:
	_target_id = target_id
	_title_lbl.text = title
	_current_step = 0
	_error_lbl.text = ""
	_update_progress()
	for b in _buttons:
		b.disabled = false
	visible = true
	UITheme.pop_in(_panel, 0.24)

func _update_progress() -> void:
	_bar.value = float(_current_step) / 3.0 * 100.0
	_progress_lbl.text = "%d / 3" % _current_step
	for i in range(_buttons.size()):
		var b := _buttons[i]
		if i < _current_step:
			b.text = "✓   %s" % STEPS[i]
			UITheme.button_variant(b, UITheme.ButtonVariant.SUCCESS)
		elif i == _current_step:
			b.text = "%d   %s" % [i + 1, STEPS[i]]
			UITheme.button_variant(b, UITheme.ButtonVariant.PRIMARY)
		else:
			b.text = "%d   %s" % [i + 1, STEPS[i]]
			UITheme.button_variant(b, UITheme.ButtonVariant.SECONDARY)

func _on_step_pressed(idx: int) -> void:
	AudioManager.play_sfx("click")
	if idx == _current_step:
		_current_step += 1
		_error_lbl.text = ""
		_update_progress()
		if _current_step >= 3:
			_bar.value = 100
			_step_lbl.text = "Perbaikan selesai. Perangkat kembali normal."
			var t := create_tween()
			t.tween_interval(0.55)
			t.tween_callback(func() -> void:
				visible = false
				emit_signal("finished", _target_id)
			)
	else:
		_error_lbl.text = "URUTAN SALAH - diagnostik dimulai ulang dari langkah 1."
		_step_lbl.text = "Klik langkah perbaikan secara berurutan (1 → 2 → 3):"
		_current_step = 0
		_update_progress()
		_shake()

func _shake() -> void:
	var base := _panel.position
	var t := create_tween()
	for i in range(4):
		var dx := 7.0 if i % 2 == 0 else -7.0
		t.tween_property(_panel, "position", base + Vector2(dx, 0), 0.045)
	t.tween_property(_panel, "position", base, 0.05)
