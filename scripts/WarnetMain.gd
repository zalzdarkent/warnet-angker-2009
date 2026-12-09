extends Node3D

@onready var warnet: WarnetBuilder = $WarnetBuilder
@onready var player: PlayerController = $Player
@onready var horror_filter: ColorRect = $PostProcessLayer/HorrorFilter
@onready var gameplay_hud: Control = $HUD/GameplayHUD
@onready var top_left_panel: PanelContainer = $HUD/GameplayHUD/TopLeftPanel
@onready var chapter_lbl: Label = $HUD/GameplayHUD/TopLeftPanel/VBox/HeaderRow/ChapterLabel
@onready var night_money_lbl: Label = $HUD/GameplayHUD/TopLeftPanel/VBox/HeaderRow/NightMoney
@onready var hud_info: Label = $HUD/GameplayHUD/TopLeftPanel/VBox/InfoLabel
@onready var money_bar: ProgressBar = $HUD/GameplayHUD/TopLeftPanel/VBox/MoneyBar
@onready var money_lbl: Label = $HUD/GameplayHUD/TopLeftPanel/VBox/MoneyLabel
@onready var crosshair: ColorRect = $HUD/GameplayHUD/Crosshair
@onready var prompt_panel: PanelContainer = $HUD/GameplayHUD/PromptPanel
@onready var prompt_lbl: Label = $HUD/GameplayHUD/PromptPanel/PromptLabel
@onready var notif_panel: PanelContainer = $HUD/GameplayHUD/NotifPanel
@onready var notif_lbl: Label = $HUD/GameplayHUD/NotifPanel/NotifRow/NotifLabel
@onready var controls_panel: PanelContainer = $HUD/GameplayHUD/ControlsPanel
@onready var controls_lbl: Label = $HUD/GameplayHUD/ControlsPanel/ControlsLabel

var operator_os: OperatorOS
var repair_ui: RepairMinigame
var dialogue_ui: DialogueBox
var ending_ui: EndingSequence
var pause_menu: PauseMenu
var settings_modal: SettingsModal
var confirm_modal: ConfirmDialogModal

var _pending_exit_action: String = ""
var _heartbeat_timer: float = 0.0
var _notif_timer: float = 0.0

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	_style_hud()

	warnet.object_interacted.connect(_on_object_interacted)
	player.target_changed.connect(_on_target_changed)
	player.flashlight_changed.connect(_on_flashlight_changed)

	operator_os = OperatorOS.new()
	$HUD.add_child(operator_os)
	operator_os.closed.connect(_resume_player)

	repair_ui = RepairMinigame.new()
	$HUD.add_child(repair_ui)
	repair_ui.finished.connect(_on_repair_finished)
	repair_ui.cancelled.connect(_resume_player)

	dialogue_ui = DialogueBox.new()
	$HUD.add_child(dialogue_ui)
	dialogue_ui.closed.connect(_resume_player)

	ending_ui = EndingSequence.new()
	$HUD.add_child(ending_ui)
	ending_ui.return_to_menu.connect(_on_return_to_menu)

	pause_menu = PauseMenu.new()
	$HUD.add_child(pause_menu)
	pause_menu.resumed.connect(_resume_player)
	pause_menu.settings_requested.connect(_on_pause_settings)
	pause_menu.exit_to_menu_requested.connect(func(): _ask_leave("menu"))
	pause_menu.quit_game_requested.connect(func(): _ask_leave("quit"))

	settings_modal = SettingsModal.new()
	$HUD.add_child(settings_modal)
	settings_modal.closed.connect(func():
		if pause_menu.visible:
			return
		_resume_player()
	)

	confirm_modal = ConfirmDialogModal.new()
	$HUD.add_child(confirm_modal)
	confirm_modal.confirmed.connect(_on_confirm_leave)

	GameState.state_changed.connect(_refresh_all)
	GameState.night_started.connect(_on_night_started)
	GameState.notification_pushed.connect(_show_notification)
	SettingsManager.settings_changed.connect(_apply_visual_settings)

	AudioManager.start_ambient()
	_apply_visual_settings()
	_on_flashlight_changed(player.flashlight_on)

	if GameState.has_saved_pose:
		player.global_position = GameState.saved_player_pos
		player.rotation.y = GameState.saved_player_rot_y
		_show_notification("Melanjutkan Malam %d..." % GameState.current_night)
	else:
		_on_night_started(GameState.current_night)

	_refresh_all()
	player.set_active(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_current_pose()
		_pause_player()
		pause_menu.open()
		_ask_leave("quit")

func _style_hud() -> void:
	top_left_panel.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color(UITheme.SURFACE, 0.88), UITheme.BORDER, UITheme.R_MD, 16, 10))
	prompt_panel.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color(UITheme.SURFACE, 0.94), Color(UITheme.ACCENT, 0.55), UITheme.R_MD, 18, 8))
	notif_panel.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color("#1A1305", 0.94), Color(UITheme.AMBER, 0.55), UITheme.R_MD, 18, 10))
	controls_panel.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color(UITheme.BG, 0.78), UITheme.BORDER_SOFT, UITheme.R_MD, 14, 8))

	money_bar.add_theme_stylebox_override("background", UITheme.panel_box(UITheme.SURFACE_3, UITheme.BORDER_SOFT, 3, 0, 3))
	money_bar.add_theme_stylebox_override("fill", UITheme.panel_box(UITheme.SUCCESS, UITheme.SUCCESS, 3, 0, 3))

	prompt_panel.visible = false
	prompt_panel.modulate.a = 1.0
	notif_panel.visible = false
	notif_panel.modulate.a = 1.0

func _apply_visual_settings() -> void:
	if not operator_os.visible and not ending_ui.visible:
		horror_filter.visible = SettingsManager.retro_shader_enabled

func _process(delta: float) -> void:
	if _notif_timer > 0.0:
		_notif_timer -= delta
		if _notif_timer <= 0.0:
			_notif_timer = -1.0
			var t := create_tween()
			t.tween_property(notif_panel, "modulate:a", 0.0, 0.18)
			t.tween_callback(func() -> void: notif_panel.visible = false)

	if GameState.current_night == 4 and not ending_ui.visible and not pause_menu.visible:
		_heartbeat_timer += delta
		if _heartbeat_timer >= 4.5:
			_heartbeat_timer = 0.0
			AudioManager.play_sfx("heart_beep", -10.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if confirm_modal.visible:
			return
		if settings_modal.visible:
			settings_modal.visible = false
			return
		if pause_menu.visible:
			pause_menu.visible = false
			_resume_player()
			return
		if operator_os.visible:
			operator_os.visible = false
			_resume_player()
			return
		if repair_ui.visible:
			repair_ui.visible = false
			_resume_player()
			return
		if dialogue_ui.visible or ending_ui.visible:
			return
		_save_current_pose()
		_pause_player()
		pause_menu.open()

func _save_current_pose() -> void:
	GameState.save_player_pose(player.global_position, player.rotation.y)

func _on_pause_settings() -> void:
	settings_modal.open()

func _ask_leave(action: String) -> void:
	_pending_exit_action = action
	_save_current_pose()
	if action == "menu":
		confirm_modal.ask(
			"KEMBALI KE MENU UTAMA",
			"Progres Malam %d sudah disimpan otomatis.\nAnda bisa melanjutkannya nanti lewat tombol Continue.\n\nYakin kembali ke Menu Utama?" % GameState.current_night,
			"Ya, Ke Menu Utama",
			false
		)
	else:
		confirm_modal.ask(
			"KELUAR DARI PERMAINAN",
			"Progres Malam %d sudah disimpan otomatis.\nAnda bisa melanjutkannya lagi nanti.\n\nYakin ingin keluar sekarang?" % GameState.current_night,
			"Ya, Keluar Game",
			true
		)

func _on_confirm_leave() -> void:
	_save_current_pose()
	if _pending_exit_action == "menu":
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	elif _pending_exit_action == "quit":
		get_tree().quit()

func _on_night_started(night: int) -> void:
	var cfg: Dictionary = NightData.get_night_config(night)
	_show_notification(cfg.get("title", "MALAM %d" % night))
	if night >= 2:
		AudioManager.play_sfx("mirc")
	if night == 3:
		AudioManager.play_sfx("power_down")
	elif night == 5:
		AudioManager.play_sfx("horror")
	player.global_position = Vector3(1.85, 0.05, 5.45)
	player.rotation_degrees.y = 0.0
	_refresh_all()

func _refresh_all() -> void:
	warnet.refresh_visuals()
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	var objective := ""
	if GameState.current_night == 5:
		objective = "Jalan ke PC 13 di pojok kanan belakang dan nyalakan!"
	elif GameState.power_out:
		objective = "Listrik padam! Nyalakan Panel MCB di dinding belakang."
	elif GameState.router_broken:
		objective = "Koneksi putus! Restart Router di pojok kiri belakang."
	elif GameState.shift_ready_to_end:
		objective = "Shift selesai! Buka PC Operator -> klik Tutup Shift."
	else:
		objective = "Layani pelanggan di bilik, cek History/mIRC, lalu Billing di PC Operator."

	chapter_lbl.text = str(cfg.get("chapter", "")).to_upper()
	night_money_lbl.text = _rupiah(GameState.night_money)
	hud_info.text = objective
	money_lbl.text = ("TARGET: %s" % _rupiah(GameState.target_money)) if GameState.target_money > 0 else "TANPA TARGET BILLING"
	var ratio := 1.0 if GameState.target_money <= 0 else clampf(float(GameState.night_money) / float(GameState.target_money), 0.0, 1.0)
	money_bar.value = ratio * 100.0

func _rupiah(amount: int) -> String:
	var s := str(amount)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return "Rp " + out

func _on_target_changed(prompt: String) -> void:
	if prompt == "":
		prompt_panel.visible = false
		crosshair.color = Color(1, 1, 1, 0.72)
		crosshair.scale = Vector2.ONE
	else:
		prompt_lbl.text = prompt
		crosshair.color = UITheme.ACCENT
		crosshair.scale = Vector2(1.5, 1.5)
		if not prompt_panel.visible:
			prompt_panel.visible = true
			prompt_panel.modulate.a = 0.0
			prompt_panel.pivot_offset = prompt_panel.size * 0.5
			prompt_panel.scale = Vector2(0.97, 0.97)
			var t := create_tween().set_parallel(true)
			t.tween_property(prompt_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(prompt_panel, "modulate:a", 1.0, 0.12)

func _on_flashlight_changed(is_on: bool) -> void:
	var state_txt := "NYALA" if is_on else "MATI"
	controls_lbl.text = "[WASD] Jalan  ·  [Mouse/Panah] Lihat  ·  [F] Senter: %s  ·  [E] Interaksi  ·  [ESC] Jeda" % state_txt

func _show_notification(text: String) -> void:
	notif_lbl.text = text
	_notif_timer = 5.0
	if not notif_panel.visible:
		notif_panel.visible = true
		notif_panel.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(notif_panel, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _pause_player(hide_post: bool = false) -> void:
	player.set_active(false)
	gameplay_hud.visible = false
	if hide_post:
		horror_filter.visible = false

func _resume_player() -> void:
	horror_filter.visible = SettingsManager.retro_shader_enabled
	gameplay_hud.visible = true
	player.set_active(true)

func _on_repair_finished(target_id: String) -> void:
	GameState.mark_repaired(target_id)
	_resume_player()

func _on_return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_object_interacted(interaction_id: String) -> void:
	if interaction_id == "operator_pc":
		_pause_player(true)
		operator_os.open()
	elif interaction_id == "router":
		if GameState.router_broken:
			_pause_player()
			repair_ui.open("router", "Router Server Warnet")
		else:
			_show_notification("Router warnet dalam kondisi normal.")
	elif interaction_id == "breaker":
		if GameState.power_out:
			_pause_player()
			repair_ui.open("breaker", "Panel MCB Listrik")
		else:
			_show_notification("Listrik warnet menyala normal.")
	elif interaction_id == "pc_13":
		_pause_player()
		if GameState.current_night < 5:
			AudioManager.play_sfx("horror", -8.0)
			dialogue_ui.open("PC 13 (TERSEGEL)", [
				"Lakban kuning bertuliskan: 'RUSAK - JANGAN PERNAH DINYALAKAN'.",
				"Aneh... kabel power-nya terasa hangat saat disentuh."
			])
		else:
			horror_filter.visible = false
			ending_ui.start()
	elif interaction_id.begins_with("mem_"):
		var fid := interaction_id.substr(4)
		var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
		var frag: Dictionary = cfg.get("memory_fragment", {})
		if frag.is_empty() or str(frag.get("id", "")) != fid:
			return
		_pause_player()
		GameState.add_memory_fragment({
			"id": fid,
			"title": frag.get("title", ""),
			"text": frag.get("text", ""),
			"night": GameState.current_night,
		})
		dialogue_ui.open(str(frag.get("title", "Fragmen Memori")), [
			str(frag.get("text", "")),
			"Fragmen memori tersimpan. Buka Papan Kasus di PC Operator untuk menyusunnya."
		])
	elif interaction_id.begins_with("pc_"):
		var pc_num := int(interaction_id.replace("pc_", ""))
		var c: Dictionary = GameState.get_customer_by_pc(pc_num)
		if c.is_empty():
			_show_notification("PC %02d kosong." % pc_num)
			return
		var cid: String = c["id"]
		var prog: Dictionary = GameState.customer_progress.get(cid, {})
		if prog.get("billed", false):
			_show_notification("Pelanggan di PC %02d sudah selesai dilayani." % pc_num)
			return
		_pause_player()
		if not prog.get("talked", false):
			GameState.mark_talked(cid)
			dialogue_ui.open(c["name"], c["dialogue"])
		elif not prog.get("repaired", true):
			repair_ui.open(cid, "PC %02d (%s)" % [pc_num, c["name"]])
		else:
			dialogue_ui.open(c["name"], [
				"Sudah beres, silakan proses billing saya di PC Operator."
			])
