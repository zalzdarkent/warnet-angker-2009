class_name SettingsModal
extends Control

signal closed

var _panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _active_tab: int = 0

var _vol_slider: HSlider
var _vol_val: Label
var _sens_slider: HSlider
var _sens_val: Label
var _shader_chk: CheckButton
var _fs_chk: CheckButton
var _scare_chk: CheckButton

const TAB_NAMES := ["Audio", "Grafis", "Gameplay", "Kontrol"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.012, 0.88)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -350
	_panel.offset_top = -250
	_panel.offset_right = 350
	_panel.offset_bottom = 250
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_LG, 28, 22))
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)

	# Header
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

	# Tab Bar
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	v.add_child(tab_bar)
	for i in range(TAB_NAMES.size()):
		var b := Button.new()
		b.text = TAB_NAMES[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			_select_tab(idx)
		)
		tab_bar.add_child(b)
		_tab_buttons.append(b)

	v.add_child(UITheme.divider())

	# Content Container
	var content_wrap := PanelContainer.new()
	content_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_wrap.add_theme_stylebox_override("panel", UITheme.panel_box(Color(UITheme.BG_2, 0.72), UITheme.BORDER_SOFT, UITheme.R_SM, 18, 16))
	v.add_child(content_wrap)

	_tab_pages.append(_build_audio_page())
	_tab_pages.append(_build_graphics_page())
	_tab_pages.append(_build_gameplay_page())
	_tab_pages.append(_build_controls_page())
	for page in _tab_pages:
		content_wrap.add_child(page)

	# Footer
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	var note := UITheme.mono_label("Perubahan disimpan otomatis", UITheme.FS_XS, UITheme.TEXT_DIM)
	foot.add_child(note)
	foot.add_child(UITheme.spacer(true))
	var save_btn := Button.new()
	save_btn.text = "Simpan & Tutup"
	UITheme.button_variant(save_btn, UITheme.ButtonVariant.PRIMARY)
	save_btn.pressed.connect(_save_and_close)
	foot.add_child(save_btn)

	_select_tab(0)

func _build_audio_page() -> VBoxContainer:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 14)
	p.add_child(UITheme.tag("PENGATURAN SUARA", UITheme.SUCCESS))
	p.add_child(_slider_row("Volume Master", true))
	var tip := UITheme.body("Gunakan headphone untuk mendengar detail dengung CRT, langkah kaki, dan efek suara horor dengan lebih jelas.", UITheme.FS_SM, UITheme.TEXT_DIM)
	p.add_child(tip)
	return p

func _build_graphics_page() -> VBoxContainer:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 14)
	p.add_child(UITheme.tag("TAMPILAN & EFEK VISUAL", UITheme.AMBER))

	_shader_chk = _make_check("Efek layar retro (CRT / dithering / VHS)")
	_shader_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.retro_shader_enabled = on
		SettingsManager.save_settings()
	)
	p.add_child(_shader_chk)

	_fs_chk = _make_check("Layar penuh (Fullscreen)")
	_fs_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.fullscreen = on
		SettingsManager.save_settings()
	)
	p.add_child(_fs_chk)
	return p

func _build_gameplay_page() -> VBoxContainer:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 14)
	p.add_child(UITheme.tag("KENYAMANAN BERMAIN", UITheme.ACCENT))
	p.add_child(_slider_row("Sensitivitas Mouse", false))

	_scare_chk = _make_check("Aktifkan Jump Scare (kilatan & siluet mendadak)")
	_scare_chk.toggled.connect(func(on: bool) -> void:
		SettingsManager.jump_scares_enabled = on
		SettingsManager.save_settings()
	)
	p.add_child(_scare_chk)
	return p

func _build_controls_page() -> VBoxContainer:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 10)
	p.add_child(UITheme.tag("PETUNJUK TOMBOL", UITheme.AMBER))

	var bindings := [
		["W / A / S / D", "Berjalan di dalam warnet"],
		["Mouse / Panah", "Melihat sekeliling (360°)"],
		["F", "Nyalakan / matikan senter"],
		["E", "Interaksi (PC Operator, pelanggan, benda, panel)"],
		["ESC", "Buka menu jeda / lepas kursor mouse"],
	]
	for item in bindings:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var kc := UITheme.keycap(item[0])
		kc.custom_minimum_size.x = 148
		row.add_child(kc)
		var desc := Label.new()
		desc.text = item[1]
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.label_style(desc, UITheme.FS_SM, UITheme.TEXT_MUTED)
		row.add_child(desc)
		p.add_child(row)
	return p

func _make_check(label_text: String) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = label_text
	chk.focus_mode = Control.FOCUS_NONE
	chk.add_theme_font_size_override("font_size", UITheme.FS_MD)
	chk.add_theme_color_override("font_color", UITheme.TEXT)
	chk.add_theme_color_override("font_hover_color", UITheme.TEXT)
	chk.add_theme_color_override("font_pressed_color", UITheme.TEXT)
	return chk

func _select_tab(idx: int) -> void:
	_active_tab = idx
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == idx)
		var variant := UITheme.ButtonVariant.PRIMARY if i == idx else UITheme.ButtonVariant.GHOST
		UITheme.button_variant(_tab_buttons[i], variant)

func _slider_row(title: String, is_volume: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size.x = 175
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
	_select_tab(_active_tab)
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
