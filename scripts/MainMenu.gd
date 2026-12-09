extends Control

var settings_modal: SettingsModal
var confirm_modal: ConfirmDialogModal
var _pending_action: String = ""
var _btn_continue: Button
var _btn_new: Button
var _btn_settings: Button
var _btn_intro: Button
var _btn_quit: Button

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.stop_ambient()
	_build_ui()

	settings_modal = SettingsModal.new()
	add_child(settings_modal)
	confirm_modal = ConfirmDialogModal.new()
	add_child(confirm_modal)
	confirm_modal.confirmed.connect(_on_confirm_accepted)
	_refresh_save_state()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_ask_quit()

func _build_ui() -> void:
	var desktop := ColorRect.new()
	desktop.color = UITheme.DESKTOP
	desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desktop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 330)
	margin.add_theme_constant_override("margin_right", 330)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 70)
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("WARNET ANGKER 2009 - Shift Malam")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_ask_quit)

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 6)
	menu_margin.add_theme_constant_override("margin_top", 4)
	menu_margin.add_theme_constant_override("margin_bottom", 2)
	root.add_child(menu_margin)
	menu_margin.add_child(UITheme.menubar())

	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 18)
	body_margin.add_theme_constant_override("margin_right", 18)
	body_margin.add_theme_constant_override("margin_top", 6)
	body_margin.add_theme_constant_override("margin_bottom", 10)
	root.add_child(body_margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	body_margin.add_child(col)

	var title := Label.new()
	title.text = "WARNET ANGKER 2009"
	UITheme.label_style(title, UITheme.FS_HERO, UITheme.BLACK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "SHIFT MALAM  ·  14 OKTOBER 2009"
	UITheme.label_style(subtitle, UITheme.FS_SM, UITheme.TEXT_DIM, true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)

	var field := PanelContainer.new()
	field.add_theme_stylebox_override("panel", UITheme.field_box(10, 8))
	col.add_child(field)
	var blurb := Label.new()
	blurb.text = "Operator warnet shift malam di Jaya Net. Hujan tidak berhenti, pelanggan datang dengan cerita aneh, dan PC Nomor 13 tersegel lakban kuning.\n\n5 malam misteri · 2 ending · auto-save."
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(blurb, UITheme.FS_MD, UITheme.BLACK)
	field.add_child(blurb)

	col.add_child(UITheme.divider(UITheme.BORDER, 4))

	_btn_continue = _menu_button("Lanjutkan Shift", UITheme.SUCCESS)
	_btn_continue.pressed.connect(_on_continue_pressed)
	col.add_child(_btn_continue)

	_btn_new = _menu_button("Mulai Shift Baru", UITheme.NAVY)
	_btn_new.pressed.connect(_on_new_game_pressed)
	col.add_child(_btn_new)

	_btn_settings = _menu_button("Pengaturan", UITheme.BLACK)
	_btn_settings.pressed.connect(_on_settings_pressed)
	col.add_child(_btn_settings)

	_btn_intro = _menu_button("Putar Ulang Prolog", UITheme.BLACK)
	_btn_intro.pressed.connect(_on_intro_pressed)
	col.add_child(_btn_intro)

	_btn_quit = _menu_button("Keluar", UITheme.DANGER)
	_btn_quit.pressed.connect(_on_quit_pressed)
	col.add_child(_btn_quit)

	var controls := Label.new()
	controls.text = "[WASD] Jalan   [Mouse] Lihat   [F] Senter   [E] Interaksi   [ESC] Jeda"
	UITheme.label_style(controls, UITheme.FS_XS, UITheme.TEXT_DIM)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(controls)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 2)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 4)
	status_margin.add_theme_constant_override("margin_right", 4)
	status_margin.add_theme_constant_override("margin_bottom", 4)
	root.add_child(status_margin)
	status_margin.add_child(status)
	status.add_child(UITheme.status_segment("Auto-save aktif", true))
	status.add_child(UITheme.status_segment("v1.0"))

func _menu_button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 32
	b.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(b, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, color)
	return b

func _refresh_save_state() -> void:
	var summary := GameState.get_save_summary()
	if summary.is_empty():
		_btn_continue.visible = false
	else:
		_btn_continue.visible = true
		_btn_continue.text = "Lanjutkan: Malam %d  (Kas Rp %d)" % [
			int(summary["night"]), int(summary["money"])
		]

func _on_continue_pressed() -> void:
	AudioManager.play_sfx("door_bell")
	if GameState.load_saved_game():
		get_tree().change_scene_to_file("res://scenes/WarnetMain.tscn")
	else:
		_start_fresh_game()

func _on_new_game_pressed() -> void:
	AudioManager.play_sfx("click")
	var summary := GameState.get_save_summary()
	if not summary.is_empty():
		_pending_action = "new_game"
		confirm_modal.ask(
			"TIMPA PROGRES?",
			"Progres tersimpan di Malam %d akan dihapus.\nMulai shift baru sekarang?" % int(summary["night"]),
			"Ya, Mulai Baru",
			true
		)
	else:
		_start_fresh_game()

func _start_fresh_game() -> void:
	AudioManager.play_sfx("door_bell")
	GameState.start_new_game()
	get_tree().change_scene_to_file("res://scenes/WarnetMain.tscn")

func _on_settings_pressed() -> void:
	AudioManager.play_sfx("click")
	settings_modal.open()

func _on_intro_pressed() -> void:
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://scenes/SplashIntro.tscn")

func _on_quit_pressed() -> void:
	AudioManager.play_sfx("click")
	_ask_quit()

func _ask_quit() -> void:
	_pending_action = "quit"
	confirm_modal.ask("KELUAR", "Yakin ingin keluar dari Warnet Angker 2009?", "Ya, Keluar", true)

func _on_confirm_accepted() -> void:
	if _pending_action == "new_game":
		_start_fresh_game()
	elif _pending_action == "quit":
		get_tree().quit()
