class_name PauseMenu
extends Control

signal resumed
signal settings_requested
signal exit_to_menu_requested
signal quit_game_requested

var _chapter_lbl: Label
var _status_lbl: Label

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
	margin.offset_left = -190
	margin.offset_top = -160
	margin.offset_right = 190
	margin.offset_bottom = 160
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("Jeda Permainan")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_resume)

	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 14)
	body.add_theme_constant_override("margin_top", 10)
	body.add_theme_constant_override("margin_bottom", 12)
	root.add_child(body)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	body.add_child(col)

	_chapter_lbl = Label.new()
	_chapter_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(_chapter_lbl, UITheme.FS_MD, UITheme.BLACK, true)
	col.add_child(_chapter_lbl)

	var field := PanelContainer.new()
	field.add_theme_stylebox_override("panel", UITheme.field_box(8, 6))
	col.add_child(field)
	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(_status_lbl, UITheme.FS_SM, UITheme.TEXT_MUTED)
	field.add_child(_status_lbl)

	col.add_child(UITheme.divider(UITheme.BORDER, 4))

	var resume_btn := _button("Lanjutkan Shift", UITheme.SUCCESS)
	resume_btn.pressed.connect(_resume)
	col.add_child(resume_btn)

	var settings_btn := _button("Pengaturan", UITheme.BLACK)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		emit_signal("settings_requested")
	)
	col.add_child(settings_btn)

	var menu_btn := _button("Simpan & ke Menu Utama", UITheme.BLACK)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		emit_signal("exit_to_menu_requested")
	)
	col.add_child(menu_btn)

	var quit_btn := _button("Simpan & Keluar Game", UITheme.DANGER)
	quit_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		emit_signal("quit_game_requested")
	)
	col.add_child(quit_btn)

func _button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 30
	b.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(b, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, color)
	return b

func open() -> void:
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	_chapter_lbl.text = "%s - %s" % [str(cfg.get("chapter", "")), str(cfg.get("title", ""))]
	_status_lbl.text = "Progres Malam %d tersimpan otomatis." % GameState.current_night
	visible = true

func _resume() -> void:
	AudioManager.play_sfx("click")
	visible = false
	emit_signal("resumed")
