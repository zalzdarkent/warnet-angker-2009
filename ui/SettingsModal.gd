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
	bg.color = Color(0, 0, 0, 0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_CENTER)
	margin.offset_left = -250
	margin.offset_top = -175
	margin.offset_right = 250
	margin.offset_bottom = 175
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("Pengaturan")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_save_and_close)

	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 14)
	body.add_theme_constant_override("margin_top", 10)
	body.add_theme_constant_override("margin_bottom", 12)
	root.add_child(body)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	body.add_child(col)

	col.add_child(UITheme.tag("AUDIO", UITheme.TEXT_DIM))
	col.add_child(_slider_row("Volume suara", true))
	col.add_child(UITheme.tag("KONTROL", UITheme.TEXT_DIM))
	col.add_child(_slider_row("Sensitivitas mouse", false))
	col.add_child(UITheme.divider(UITheme.BORDER, 4))

	_shader_chk = CheckButton.new()
	_shader_chk.text = "Efek layar retro (dithering / CRT)"
	UITheme.label_style(_shader_chk, UITheme.FS_MD, UITheme.BLACK)
	_shader_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.retro_shader_enabled = on
		SettingsManager.save_settings()
	)
	col.add_child(_shader_chk)

	_fs_chk = CheckButton.new()
	_fs_chk.text = "Layar penuh (fullscreen)"
	UITheme.label_style(_fs_chk, UITheme.FS_MD, UITheme.BLACK)
	_fs_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.fullscreen = on
		SettingsManager.save_settings()
	)
	col.add_child(_fs_chk)

	col.add_child(UITheme.spacer(false, true))

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(actions)
	var save_btn := Button.new()
	save_btn.text = "Simpan & Tutup"
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.custom_minimum_size = Vector2(130, 28)
	UITheme.style_button(save_btn, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.NAVY)
	save_btn.pressed.connect(_save_and_close)
	actions.add_child(save_btn)

func _slider_row(title: String, is_volume: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size.x = 130
	UITheme.label_style(lbl, UITheme.FS_MD, UITheme.BLACK)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 20
	row.add_child(slider)

	var val := Label.new()
	val.custom_minimum_size.x = 48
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
	visible = true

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
