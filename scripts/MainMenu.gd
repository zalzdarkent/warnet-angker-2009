extends Control

@onready var btn_continue: Button = $MenuCard/CenterBox/BtnContinue
@onready var btn_new_game: Button = $MenuCard/CenterBox/BtnNewGame
@onready var btn_settings: Button = $MenuCard/CenterBox/BtnSettings
@onready var btn_intro: Button = $MenuCard/CenterBox/BtnIntro
@onready var btn_quit: Button = $MenuCard/CenterBox/BtnQuit

var settings_modal: SettingsModal
var confirm_modal: ConfirmDialogModal
var _pending_action: String = ""

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.stop_ambient()

	$MenuCard.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0A0F17", 0.94), Color("#1E3A5F"), 12, 36, 28, 2))
	UITheme.style_button(btn_continue, Color("#10B981"), Color("#34D399"), Color("#059669"), Color("#041911"), 8, 20, 12)
	UITheme.style_button(btn_new_game, Color("#0EA5E9"), Color("#38BDF8"), Color("#0284C7"), Color("#04121C"), 8, 20, 12)
	UITheme.style_button(btn_settings, Color("#1E293B"), Color("#334155"), Color("#0F172A"), Color("#E2E8F0"), 8, 20, 10)
	UITheme.style_button(btn_intro, Color("#1E293B"), Color("#334155"), Color("#0F172A"), Color("#CBD5E1"), 8, 20, 10)
	UITheme.style_button(btn_quit, Color("#451A1E"), Color("#7F1D1D"), Color("#2E1013"), Color("#FCA5A5"), 8, 20, 10)

	settings_modal = SettingsModal.new()
	add_child(settings_modal)

	confirm_modal = ConfirmDialogModal.new()
	add_child(confirm_modal)
	confirm_modal.confirmed.connect(_on_confirm_accepted)

	_refresh_save_state()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_ask_quit()

func _refresh_save_state() -> void:
	var summary := GameState.get_save_summary()
	if summary.is_empty():
		btn_continue.visible = false
	else:
		btn_continue.visible = true
		btn_continue.text = "Lanjutkan Shift — Malam %d (Total Kas Rp %d)" % [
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
			"TIMPA PROGRES SEBELUMNYA?",
			"Terdapat progres tersimpan di Malam %d (Kas Rp %d).\nMemulai Shift Baru akan menghapus progres lama." % [
				int(summary["night"]), int(summary["money"])
			],
			"Ya, Mulai Shift Baru",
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
	confirm_modal.ask(
		"KELUAR DARI PERMAINAN",
		"Yakin ingin keluar dari Warnet Angker 2009?",
		"Ya, Keluar",
		true
	)

func _on_confirm_accepted() -> void:
	if _pending_action == "new_game":
		_start_fresh_game()
	elif _pending_action == "quit":
		get_tree().quit()
