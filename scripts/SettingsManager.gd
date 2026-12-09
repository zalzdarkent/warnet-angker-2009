extends Node

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var master_volume: float = 0.85
var mouse_sensitivity: float = 0.0028
var retro_shader_enabled: bool = true
var fullscreen: bool = false
var jump_scares_enabled: bool = true

func _ready() -> void:
	load_settings()
	apply_settings()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", 0.0028))
	retro_shader_enabled = bool(cfg.get_value("graphics", "retro_shader_enabled", true))
	fullscreen = bool(cfg.get_value("graphics", "fullscreen", false))
	jump_scares_enabled = bool(cfg.get_value("accessibility", "jump_scares_enabled", true))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("graphics", "retro_shader_enabled", retro_shader_enabled)
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("accessibility", "jump_scares_enabled", jump_scares_enabled)
	cfg.save(SETTINGS_PATH)
	apply_settings()

func apply_settings() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if master_volume <= 0.01:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clampf(master_volume, 0.01, 1.0)))

	if DisplayServer.get_name() != "headless":
		var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)

	emit_signal("settings_changed")
