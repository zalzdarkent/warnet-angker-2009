extends Control

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.stop_ambient()
	$MenuCard.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0A0F17", 0.94), Color("#1E3A5F"), 12, 36, 30, 2))
	UITheme.style_button($MenuCard/CenterBox/BtnStart, Color("#0EA5E9"), Color("#38BDF8"), Color("#0284C7"), Color("#04121C"), 8, 20, 12)
	UITheme.style_button($MenuCard/CenterBox/BtnQuit, Color("#1E293B"), Color("#334155"), Color("#0F172A"), Color("#CBD5E1"), 8, 20, 10)

func _on_start_pressed() -> void:
	AudioManager.play_sfx("door_bell")
	GameState.start_new_game()
	get_tree().change_scene_to_file("res://scenes/WarnetMain.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
