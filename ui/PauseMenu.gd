class_name PauseMenu
extends Control

signal resumed
signal settings_requested
signal exit_to_menu_requested
signal quit_game_requested

var _status_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.80)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220
	panel.offset_top = -185
	panel.offset_right = 220
	panel.offset_bottom = 185
	panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0A0F17", 0.96), Color("#2E445E"), 12, 28, 24, 2))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "JEDA PERMAINAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#F8FAFC"))
	vbox.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
	vbox.add_child(_status_lbl)

	var btn_resume := Button.new()
	btn_resume.text = "Lanjutkan Shift"
	btn_resume.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(btn_resume, Color("#0EA5E9"), Color("#38BDF8"), Color("#0284C7"), Color("#04121C"))
	btn_resume.pressed.connect(func():
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("resumed")
	)
	vbox.add_child(btn_resume)

	var btn_settings := Button.new()
	btn_settings.text = "Pengaturan"
	btn_settings.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(btn_settings, Color("#1E293B"), Color("#334155"), Color("#0F172A"))
	btn_settings.pressed.connect(func():
		AudioManager.play_sfx("click")
		emit_signal("settings_requested")
	)
	vbox.add_child(btn_settings)

	var btn_menu := Button.new()
	btn_menu.text = "Simpan & Ke Menu Utama"
	btn_menu.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(btn_menu, Color("#1E293B"), Color("#334155"), Color("#0F172A"))
	btn_menu.pressed.connect(func():
		AudioManager.play_sfx("click")
		emit_signal("exit_to_menu_requested")
	)
	vbox.add_child(btn_menu)

	var btn_quit := Button.new()
	btn_quit.text = "Simpan & Keluar Game"
	btn_quit.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(btn_quit, Color("#7F1D1D"), Color("#991B1B"), Color("#450A0A"), Color("#FECACA"))
	btn_quit.pressed.connect(func():
		AudioManager.play_sfx("click")
		emit_signal("quit_game_requested")
	)
	vbox.add_child(btn_quit)

func open() -> void:
	_status_lbl.text = "Progres Malam %d tersimpan otomatis" % GameState.current_night
	visible = true
