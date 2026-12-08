extends Node

signal state_changed
signal notification_pushed(text: String)
signal night_started(night: int)
signal open_os_requested
signal open_repair_requested(target_id: String, title: String)
signal open_dialogue_requested(speaker: String, lines: Array)
signal open_ending_sequence_requested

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
var mirc_messages: Array = []
var cctv_note: String = ""
var shift_ready_to_end: bool = false

func start_new_game() -> void:
	current_night = 1
	money = 0
	collected_clues.clear()
	load_night(1)

func load_night(night: int) -> void:
	current_night = night
	night_money = 0
	customer_progress.clear()
	shift_ready_to_end = false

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
