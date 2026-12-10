class_name PauseMenu
extends Control

signal resumed
signal settings_requested
signal exit_to_menu_requested
signal quit_game_requested

var _panel: PanelContainer
var _status_lbl: Label
var _chapter_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.012, 0.82)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -230
	_panel.offset_top = -210
	_panel.offset_right = 230
	_panel.offset_bottom = 210
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_LG, 28, 24))
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(UITheme.tag("JEDA PERMAINAN", UITheme.ACCENT))
	head.add_child(UITheme.spacer(true))
	head.add_child(UITheme.mono_label("[ESC]", UITheme.FS_XS, UITheme.TEXT_DIM))

	var title := UITheme.heading("SHIFT DIJEDA", UITheme.FS_XXL, UITheme.TEXT)
	v.add_child(title)
	_chapter_lbl = UITheme.body("", UITheme.FS_SM, UITheme.TEXT_MUTED)
	v.add_child(_chapter_lbl)

	_status_lbl = UITheme.mono_label("", UITheme.FS_XS, UITheme.SUCCESS)
	v.add_child(_status_lbl)
	v.add_child(UITheme.divider())

	var btn_resume := Button.new()
	btn_resume.text = "▶   Lanjutkan Shift"
	UITheme.button_variant(btn_resume, UITheme.ButtonVariant.PRIMARY)
	btn_resume.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("resumed")
	)
	v.add_child(btn_resume)

	var btn_settings := Button.new()
	btn_settings.text = "Pengaturan"
	UITheme.button_variant(btn_settings, UITheme.ButtonVariant.SECONDARY)
	btn_settings.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		emit_signal("settings_requested")
	)
	v.add_child(btn_settings)

	var btn_menu := Button.new()
	btn_menu.text = "Simpan & ke Menu Utama"
	UITheme.button_variant(btn_menu, UITheme.ButtonVariant.SECONDARY)
	btn_menu.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		emit_signal("exit_to_menu_requested")
	)
	v.add_child(btn_menu)

	var btn_quit := Button.new()
	btn_quit.text = "Simpan & Keluar Game"
	UITheme.button_variant(btn_quit, UITheme.ButtonVariant.DANGER)
	btn_quit.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		emit_signal("quit_game_requested")
	)
	v.add_child(btn_quit)

func open() -> void:
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	_chapter_lbl.text = "%s · %s" % [cfg.get("chapter", ""), cfg.get("title", "")]
	_status_lbl.text = "Progres Malam %d tersimpan otomatis." % GameState.current_night
	visible = true
	UITheme.pop_in(_panel, 0.22)
