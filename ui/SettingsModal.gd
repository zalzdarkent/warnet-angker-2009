class_name SettingsModal
extends Control

signal closed

var _panel: PanelContainer
var _vol_slider: HSlider
var _vol_val: Label
var _sens_slider: HSlider
var _sens_val: Label
var _shader_chk: CheckButton
var _fs_chk: CheckButton
var _scare_chk: CheckButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.005, 0.01, 0.02, 0.85)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -310
	_panel.offset_top = -250
	_panel.offset_right = 310
	_panel.offset_bottom = 250
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_LG, 28, 24))
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(UITheme.tag("PENGATURAN", UITheme.ACCENT))
	head.add_child(UITheme.spacer(true))
	var close_x := Button.new()
	close_x.text = "✕"
	close_x.focus_mode = Control.FOCUS_NONE
	UITheme.button_variant(close_x, UITheme.ButtonVariant.GHOST)
	close_x.pressed.connect(_save_and_close)
	head.add_child(close_x)

	var title := UITheme.heading("SETEL SHIFT MALAM", UITheme.FS_XL, UITheme.TEXT)
	v.add_child(title)
	v.add_child(UITheme.divider())

	v.add_child(UITheme.tag("AUDIO", UITheme.SUCCESS))
	v.add_child(_slider_row("Volume master", true))

	v.add_child(UITheme.tag("KONTROL", UITheme.ACCENT))
	v.add_child(_slider_row("Sensitivitas mouse", false))

	v.add_child(UITheme.tag("TAMPILAN", UITheme.AMBER))
	_shader_chk = CheckButton.new()
	_shader_chk.text = "Efek layar retro (dithering / CRT)"
	_shader_chk.add_theme_font_size_override("font_size", UITheme.FS_MD)
	_shader_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.retro_shader_enabled = on
		SettingsManager.save_settings()
	)
	v.add_child(_shader_chk)

	_fs_chk = CheckButton.new()
	_fs_chk.text = "Layar penuh (fullscreen)"
	_fs_chk.add_theme_font_size_override("font_size", UITheme.FS_MD)
	_fs_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.fullscreen = on
		SettingsManager.save_settings()
	)
	v.add_child(_fs_chk)

	_scare_chk = CheckButton.new()
	_scare_chk.text = "Jump scare (kilatan & siluet)"
	_scare_chk.add_theme_font_size_override("font_size", UITheme.FS_MD)
	_scare_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.jump_scares_enabled = on
		SettingsManager.save_settings()
	)
	v.add_child(_scare_chk)

	v.add_child(UITheme.spacer(false, true))

	var save_btn := Button.new()
	save_btn.text = "Simpan & Tutup"
	UITheme.button_variant(save_btn, UITheme.ButtonVariant.PRIMARY)
	save_btn.pressed.connect(_save_and_close)
	v.add_child(save_btn)

func _slider_row(title: String, is_volume: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size.x = 170
	UITheme.label_style(lbl, UITheme.FS_MD, UITheme.TEXT)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 24
	slider.add_theme_stylebox_override("slider", UITheme.panel_box(UITheme.SURFACE_3, UITheme.BORDER_SOFT, 3, 0, 3))
	slider.add_theme_stylebox_override("grabber_area", UITheme.panel_box(UITheme.ACCENT_DEEP, UITheme.ACCENT, 3, 0, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", UITheme.panel_box(UITheme.ACCENT, UITheme.ACCENT, 3, 0, 3))
	row.add_child(slider)

	var val := Label.new()
	val.custom_minimum_size.x = 58
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.label_style(val, UITheme.FS_SM, UITheme.TEXT_MUTED)
	row.add_child(val)

	if is_volume:
		_vol_slider = slider
		_vol_val = val
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value_changed.connect(_on_vol_changed)
	else:
		_sens_slider = slider
		_sens_val = val
		slider.min_value = 0.0010
		slider.max_value = 0.0060
		slider.step = 0.0002
		slider.value_changed.connect(_on_sens_changed)
	return row

func open() -> void:
	_vol_slider.set_value_no_signal(SettingsManager.master_volume)
	_vol_val.text = "%d%%" % int(round(SettingsManager.master_volume * 100.0))
	_sens_slider.set_value_no_signal(SettingsManager.mouse_sensitivity)
	_sens_val.text = "%.1fx" % (SettingsManager.mouse_sensitivity / 0.0028)
	_shader_chk.set_pressed_no_signal(SettingsManager.retro_shader_enabled)
	_fs_chk.set_pressed_no_signal(SettingsManager.fullscreen)
	_scare_chk.set_pressed_no_signal(SettingsManager.jump_scares_enabled)
	visible = true
	UITheme.pop_in(_panel, 0.22)

func _save_and_close() -> void:
	AudioManager.play_sfx("click")
	SettingsManager.save_settings()
	visible = false
	emit_signal("closed")

func _on_vol_changed(val: float) -> void:
	SettingsManager.master_volume = val
	_vol_val.text = "%d%%" % int(round(val * 100.0))
	SettingsManager.apply_settings()

func _on_sens_changed(val: float) -> void:
	SettingsManager.mouse_sensitivity = val
	_sens_val.text = "%.1fx" % (val / 0.0028)
	SettingsManager.apply_settings()
