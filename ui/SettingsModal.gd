class_name SettingsModal
extends Control

signal closed

var _vol_slider: HSlider
var _vol_val: Label
var _sens_slider: HSlider
var _sens_val: Label
var _shader_chk: CheckButton
var _fs_chk: CheckButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.85)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -280
	panel.offset_top = -205
	panel.offset_right = 280
	panel.offset_bottom = 205
	panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0D131D"), Color("#2E445E"), 12, 28, 24, 2))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PENGATURAN GAME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#38BDF8"))
	vbox.add_child(title)

	# Volume row
	var v_row := HBoxContainer.new()
	v_row.add_theme_constant_override("separation", 12)
	vbox.add_child(v_row)
	var v_lbl := Label.new()
	v_lbl.text = "Volume Suara"
	v_lbl.custom_minimum_size.x = 160
	v_lbl.add_theme_font_size_override("font_size", 15)
	v_row.add_child(v_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(_on_vol_changed)
	v_row.add_child(_vol_slider)
	_vol_val = Label.new()
	_vol_val.custom_minimum_size.x = 54
	_vol_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_row.add_child(_vol_val)

	# Sensitivity row
	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 12)
	vbox.add_child(s_row)
	var s_lbl := Label.new()
	s_lbl.text = "Sensitivitas Mouse"
	s_lbl.custom_minimum_size.x = 160
	s_lbl.add_theme_font_size_override("font_size", 15)
	s_row.add_child(s_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0010
	_sens_slider.max_value = 0.0060
	_sens_slider.step = 0.0002
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sens_slider.value_changed.connect(_on_sens_changed)
	s_row.add_child(_sens_slider)
	_sens_val = Label.new()
	_sens_val.custom_minimum_size.x = 54
	_sens_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s_row.add_child(_sens_val)

	# Retro Shader toggle
	_shader_chk = CheckButton.new()
	_shader_chk.text = "Efek Layar Retro PS1 / Dithering"
	_shader_chk.add_theme_font_size_override("font_size", 15)
	_shader_chk.toggled.connect(func(on: bool):
		SettingsManager.retro_shader_enabled = on
		SettingsManager.save_settings()
	)
	vbox.add_child(_shader_chk)

	# Fullscreen toggle
	_fs_chk = CheckButton.new()
	_fs_chk.text = "Layar Penuh (Fullscreen)"
	_fs_chk.add_theme_font_size_override("font_size", 15)
	_fs_chk.toggled.connect(func(on: bool):
		SettingsManager.fullscreen = on
		SettingsManager.save_settings()
	)
	vbox.add_child(_fs_chk)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "Simpan & Tutup"
	close_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(close_btn, Color("#1D4ED8"), Color("#2563EB"), Color("#1E40AF"))
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		SettingsManager.save_settings()
		visible = false
		emit_signal("closed")
	)
	vbox.add_child(close_btn)

func open() -> void:
	_vol_slider.set_value_no_signal(SettingsManager.master_volume)
	_vol_val.text = "%d%%" % int(round(SettingsManager.master_volume * 100.0))
	_sens_slider.set_value_no_signal(SettingsManager.mouse_sensitivity)
	_sens_val.text = "%.1fx" % (SettingsManager.mouse_sensitivity / 0.0028)
	_shader_chk.set_pressed_no_signal(SettingsManager.retro_shader_enabled)
	_fs_chk.set_pressed_no_signal(SettingsManager.fullscreen)
	visible = true

func _on_vol_changed(val: float) -> void:
	SettingsManager.master_volume = val
	_vol_val.text = "%d%%" % int(round(val * 100.0))
	SettingsManager.apply_settings()

func _on_sens_changed(val: float) -> void:
	SettingsManager.mouse_sensitivity = val
	_sens_val.text = "%.1fx" % (val / 0.0028)
	SettingsManager.apply_settings()
