extends Node

signal state_changed
signal notification_pushed(text: String)
signal night_started(night: int)
signal open_os_requested
signal open_repair_requested(target_id: String, title: String)
signal open_dialogue_requested(speaker: String, lines: Array)
signal open_ending_sequence_requested

const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 1

var current_night: int = 1
var money: int = 0
var night_money: int = 0
var target_money: int = 15000

var customers: Array = []
# customer_id -> { "talked": bool, "repaired": bool, "billed": bool }
var customer_progress: Dictionary = {}

var router_broken: bool = false
var power_out: bool = false
var collected_clues: Array[String] = []
# Optional exploration clues: [{id, title, text, night}]
var memory_fragments: Array = []
var mirc_messages: Array = []
var cctv_note: String = ""
var shift_ready_to_end: bool = false

var has_saved_pose: bool = false
var saved_player_pos: Vector3 = Vector3(1.85, 0.05, 5.45)
var saved_player_rot_y: float = 0.0

func start_new_game() -> void:
	current_night = 1
	money = 0
	collected_clues.clear()
	memory_fragments.clear()
	has_saved_pose = false
	load_night(1)

func load_night(night: int) -> void:
	current_night = night
	night_money = 0
	customer_progress.clear()
	shift_ready_to_end = false
	has_saved_pose = false

	var cfg: Dictionary = NightData.get_night_config(night)
	target_money = cfg.get("target_money", 0)
	customers = cfg.get("customers", []).duplicate(true)
	mirc_messages = cfg.get("mirc_messages", []).duplicate(true)
	cctv_note = cfg.get("cctv_note", "")

	var ev: String = cfg.get("event", "none")
	router_broken = (ev == "router_down")
	power_out = (ev == "power_out")

	for c in customers:
		customer_progress[c["id"]] = {
			"talked": false,
			"repaired": not c.get("needs_repair", false),
			"billed": false
		}

	save_game()
	emit_signal("night_started", night)
	emit_signal("state_changed")

func get_customer_by_pc(pc_num: int) -> Dictionary:
	for c in customers:
		if int(c.get("pc", -1)) == pc_num:
			return c
	return {}

func mark_talked(customer_id: String) -> void:
	if customer_progress.has(customer_id):
		customer_progress[customer_id]["talked"] = true
		save_game()
		emit_signal("state_changed")

func has_fragment(frag_id: String) -> bool:
	for f in memory_fragments:
		if str(f.get("id", "")) == frag_id:
			return true
	return false

func add_memory_fragment(frag: Dictionary) -> void:
	if has_fragment(str(frag.get("id", ""))):
		return
	memory_fragments.append(frag.duplicate(true))
	emit_signal("notification_pushed", "Fragmen memori tersimpan: " + str(frag.get("title", "")))
	save_game()
	emit_signal("state_changed")

func mark_repaired(target_id: String) -> void:
	if target_id == "router":
		router_broken = false
		emit_signal("notification_pushed", "Router berhasil di-restart! Koneksi normal.")
	elif target_id == "breaker":
		power_out = false
		emit_signal("notification_pushed", "Listrik warnet menyala kembali!")
	elif customer_progress.has(target_id):
		customer_progress[target_id]["repaired"] = true
		emit_signal("notification_pushed", "Perbaikan selesai! Pelanggan bisa lanjut.")
	save_game()
	emit_signal("state_changed")

func bill_customer(customer_id: String) -> bool:
	if not customer_progress.has(customer_id):
		return false
	var prog: Dictionary = customer_progress[customer_id]
	if prog["billed"]:
		return false
	if router_broken or power_out:
		emit_signal("notification_pushed", "Tidak bisa proses billing! Perbaiki dulu router/listrik.")
		return false
	if not prog["repaired"]:
		emit_signal("notification_pushed", "PC pelanggan masih bermasalah! Perbaiki dulu PC-nya.")
		return false

	var c_data := {}
	for c in customers:
		if c["id"] == customer_id:
			c_data = c
			break

	var fee: int = int(c_data.get("fee", 0))
	money += fee
	night_money += fee
	prog["billed"] = true

	var clue: String = c_data.get("clue_id", "")
	if clue != "" and not collected_clues.has(clue):
		collected_clues.append(clue)
		emit_signal("notification_pushed", "Fragmen Ingatan ditemukan! Cek tab Bukti/Memori.")

	_check_shift_completion()
	save_game()
	emit_signal("state_changed")
	return true

func _check_shift_completion() -> void:
	if current_night >= 5:
		return
	for c in customers:
		var prog: Dictionary = customer_progress[c["id"]]
		if not prog["billed"]:
			return
	if not router_broken and not power_out:
		shift_ready_to_end = true
		emit_signal("notification_pushed", "Semua tugas malam ini selesai! Buka PC Operator untuk Tutup Shift.")

func advance_to_next_night() -> void:
	if current_night < 5:
		load_night(current_night + 1)

func save_player_pose(pos: Vector3, rot_y_rad: float) -> void:
	has_saved_pose = true
	saved_player_pos = pos
	saved_player_rot_y = rot_y_rad
	save_game()

func save_game() -> void:
	var payload := {
		"version": SAVE_VERSION,
		"current_night": current_night,
		"money": money,
		"night_money": night_money,
		"target_money": target_money,
		"customer_progress": customer_progress,
		"router_broken": router_broken,
		"power_out": power_out,
		"collected_clues": collected_clues,
		"memory_fragments": memory_fragments,
		"mirc_messages": mirc_messages,
		"shift_ready_to_end": shift_ready_to_end,
		"has_saved_pose": has_saved_pose,
		"player_pos": [saved_player_pos.x, saved_player_pos.y, saved_player_pos.z],
		"player_rot_y": saved_player_rot_y,
		"saved_at": Time.get_datetime_string_from_system(false, true),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func get_save_summary() -> Dictionary:
	if not has_save():
		return {}
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return {}
	return {
		"night": int(data.get("current_night", 1)),
		"money": int(data.get("money", 0)),
		"saved_at": str(data.get("saved_at", "")),
	}

func load_saved_game() -> bool:
	if not has_save():
		return false
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return false

	current_night = clampi(int(data.get("current_night", 1)), 1, 5)
	money = int(data.get("money", 0))
	night_money = int(data.get("night_money", 0))

	var cfg: Dictionary = NightData.get_night_config(current_night)
	target_money = int(data.get("target_money", cfg.get("target_money", 0)))
	customers = cfg.get("customers", []).duplicate(true)
	cctv_note = cfg.get("cctv_note", "")

	var saved_prog: Dictionary = data.get("customer_progress", {})
	customer_progress.clear()
	for c in customers:
		var cid: String = c["id"]
		if saved_prog.has(cid):
			customer_progress[cid] = saved_prog[cid]
		else:
			customer_progress[cid] = {
				"talked": false,
				"repaired": not c.get("needs_repair", false),
				"billed": false
			}

	router_broken = bool(data.get("router_broken", false))
	power_out = bool(data.get("power_out", false))

	collected_clues.clear()
	for cl in data.get("collected_clues", []):
		collected_clues.append(str(cl))

	memory_fragments.clear()
	for frag in data.get("memory_fragments", []):
		if typeof(frag) == TYPE_DICTIONARY:
			memory_fragments.append(frag)

	var saved_mirc: Variant = data.get("mirc_messages", [])
	if typeof(saved_mirc) == TYPE_ARRAY and not (saved_mirc as Array).is_empty():
		mirc_messages = (saved_mirc as Array).duplicate(true)
	else:
		mirc_messages = cfg.get("mirc_messages", []).duplicate(true)

	shift_ready_to_end = bool(data.get("shift_ready_to_end", false))
	has_saved_pose = bool(data.get("has_saved_pose", false))
	var pos_arr: Array = data.get("player_pos", [1.85, 0.05, 5.45])
	if pos_arr.size() == 3:
		saved_player_pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	saved_player_rot_y = float(data.get("player_rot_y", 0.0))

	emit_signal("state_changed")
	return true

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
