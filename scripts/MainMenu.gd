extends Control

@onready var menu_card: PanelContainer = $Margin/Row/MenuCard
@onready var btn_continue: Button = $Margin/Row/MenuCard/CenterBox/BtnContinue
@onready var btn_new_game: Button = $Margin/Row/MenuCard/CenterBox/BtnNewGame
@onready var btn_settings: Button = $Margin/Row/MenuCard/CenterBox/BtnSettings
@onready var btn_intro: Button = $Margin/Row/MenuCard/CenterBox/BtnIntro
@onready var btn_quit: Button = $Margin/Row/MenuCard/CenterBox/BtnQuit
@onready var hero: VBoxContainer = $Margin/Row/Hero

var settings_modal: SettingsModal
var confirm_modal: ConfirmDialogModal
var _pending_action: String = ""

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.stop_ambient()

	UITheme.horror_backdrop(self, $Grid, $Glow)
	for n in ["Title", "Title2", "Subtitle"]:
		($Margin/Row/Hero.get_node(n) as Label).add_theme_font_override("font", UITheme.display_font())
	($Margin/Row/MenuCard/CenterBox/MenuTitle as Label).add_theme_font_override("font", UITheme.display_font())

	menu_card.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color(UITheme.SURFACE, 0.92), UITheme.BORDER, UITheme.R_LG, 30, 26))
	UITheme.button_variant(btn_continue, UITheme.ButtonVariant.SUCCESS)
	UITheme.button_variant(btn_new_game, UITheme.ButtonVariant.PRIMARY)
	UITheme.button_variant(btn_settings, UITheme.ButtonVariant.SECONDARY)
	UITheme.button_variant(btn_intro, UITheme.ButtonVariant.GHOST)
	UITheme.button_variant(btn_quit, UITheme.ButtonVariant.GHOST)

	settings_modal = SettingsModal.new()
	add_child(settings_modal)

	confirm_modal = ConfirmDialogModal.new()
	add_child(confirm_modal)
	confirm_modal.confirmed.connect(_on_confirm_accepted)

	_refresh_save_state()
	_play_entrance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_ask_quit()

func _play_entrance() -> void:
	for i in range(hero.get_child_count()):
		var child := hero.get_child(i) as CanvasItem
		if child:
			UITheme.fade_in(child, 0.4, 0.05 * i)
	UITheme.pop_in(menu_card, 0.32)

func _refresh_save_state() -> void:
	var summary := GameState.get_save_summary()
	if summary.is_empty():
		btn_continue.visible = false
	else:
		btn_continue.visible = true
		btn_continue.text = "Lanjutkan Shift  ·  Malam %d\nKas total Rp %d" % [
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
			"Terdapat progres tersimpan di Malam %d (Kas Rp %d).\nMemulai shift baru akan menghapus progres lama." % [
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
