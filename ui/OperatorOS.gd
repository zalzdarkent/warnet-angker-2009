class_name OperatorOS
extends Control

signal closed

var _tabs: TabContainer
var _billing_list: VBoxContainer
var _mirc_log: RichTextLabel
var _history_log: RichTextLabel
var _cctv_cam_title: Label
var _cctv_label: Label
var _cctv_cam_idx: int = 2
var _clue_log: RichTextLabel
var _status_label: Label
var _clock_label: Label
var _end_shift_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.state_changed.connect(refresh)

func _build_ui() -> void:
	# Classic 2009 Windows XP Desktop Wallpaper (solid opaque)
	var desktop := ColorRect.new()
	desktop.color = Color("#124885")
	desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desktop)

	# Subtle dark vignette frame around monitor edges
	var bezel := PanelContainer.new()
	bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bezel.offset_left = 44
	bezel.offset_top = 28
	bezel.offset_right = -44
	bezel.offset_bottom = -64
	bezel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#ECE9D8"), Color("#08246B"), 6, 0, 0, 3))
	add_child(bezel)

	var win_vbox := VBoxContainer.new()
	win_vbox.add_theme_constant_override("separation", 0)
	bezel.add_child(win_vbox)

	# XP Royal Blue Title Bar
	var title_panel := PanelContainer.new()
	title_panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0A3B8E"), Color("#06265E"), 4, 14, 8, 0))
	win_vbox.add_child(title_panel)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	title_panel.add_child(top_bar)

	var title := Label.new()
	title.text = "JAYA-BILLING 2009 v1.4 — Operator Terminal"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color("#CFE8FF"))
	top_bar.add_child(_status_label)

	var close_btn := Button.new()
	close_btn.text = " X  Tutup PC "
	close_btn.add_theme_font_size_override("font_size", 14)
	UITheme.style_button(close_btn, Color("#C9342B"), Color("#E0453B"), Color("#9B221B"))
	close_btn.pressed.connect(_on_close)
	top_bar.add_child(close_btn)

	# Content padding wrapper
	var content_margin := MarginContainer.new()
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 14)
	content_margin.add_theme_constant_override("margin_right", 14)
	content_margin.add_theme_constant_override("margin_top", 12)
	content_margin.add_theme_constant_override("margin_bottom", 12)
	win_vbox.add_child(content_margin)

	var inner_vbox := VBoxContainer.new()
	inner_vbox.add_theme_constant_override("separation", 10)
	content_margin.add_child(inner_vbox)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#F6F5F0"), Color("#ACA899"), 4, 14, 14, 1))
	_tabs.add_theme_stylebox_override("tab_selected", UITheme.make_panel(Color("#F6F5F0"), Color("#0A3B8E"), 4, 14, 8, 2))
	_tabs.add_theme_stylebox_override("tab_unselected", UITheme.make_panel(Color("#DCD8C8"), Color("#ACA899"), 4, 14, 8, 1))
	_tabs.add_theme_stylebox_override("tab_hovered", UITheme.make_panel(Color("#E9E6DA"), Color("#3A6EA5"), 4, 14, 8, 1))
	_tabs.add_theme_color_override("font_selected_color", Color("#0A246A"))
	_tabs.add_theme_color_override("font_unselected_color", Color("#333333"))
	_tabs.add_theme_color_override("font_hovered_color", Color("#0A246A"))
	_tabs.add_theme_font_size_override("font_size", 15)
	inner_vbox.add_child(_tabs)

	# Tab 1: Billing
	var billing_scroll := ScrollContainer.new()
	billing_scroll.name = "Billing Pelanggan"
	_tabs.add_child(billing_scroll)
	_billing_list = VBoxContainer.new()
	_billing_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_billing_list.add_theme_constant_override("separation", 10)
	billing_scroll.add_child(_billing_list)

	# Tab 2: mIRC
	var mirc_box := VBoxContainer.new()
	mirc_box.name = "mIRC Chat"
	mirc_box.add_theme_constant_override("separation", 10)
	_tabs.add_child(mirc_box)

	var mirc_term := PanelContainer.new()
	mirc_term.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mirc_term.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#09110D"), Color("#1F3D2B"), 4, 14, 12, 1))
	mirc_box.add_child(mirc_term)

	_mirc_log = RichTextLabel.new()
	_mirc_log.bbcode_enabled = true
	_mirc_log.add_theme_font_size_override("normal_font_size", 16)
	_mirc_log.add_theme_color_override("default_color", Color("#D1FAE5"))
	mirc_term.add_child(_mirc_log)

	var reply_row := HBoxContainer.new()
	reply_row.add_theme_constant_override("separation", 10)
	mirc_box.add_child(reply_row)
	var btn_r1 := Button.new()
	btn_r1.text = "Balas: \"Siapa ini? Jangan bercanda.\""
	btn_r1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_r1, Color("#1E4E8C"), Color("#2963AD"), Color("#163A69"))
	btn_r1.pressed.connect(func(): _send_mirc_reply("Siapa ini? Jangan bercanda."))
	reply_row.add_child(btn_r1)
	var btn_r2 := Button.new()
	btn_r2.text = "Balas: \"Maksudnya apa soal tahun 2009?\""
	btn_r2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_r2, Color("#1E4E8C"), Color("#2963AD"), Color("#163A69"))
	btn_r2.pressed.connect(func(): _send_mirc_reply("Maksudnya apa soal tahun 2009?"))
	reply_row.add_child(btn_r2)

	# Tab 3: History
	var hist_panel := PanelContainer.new()
	hist_panel.name = "History Browser"
	hist_panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#FFFFFF"), Color("#C5C2B4"), 4, 14, 12, 1))
	_tabs.add_child(hist_panel)

	_history_log = RichTextLabel.new()
	_history_log.bbcode_enabled = true
	_history_log.add_theme_font_size_override("normal_font_size", 16)
	_history_log.add_theme_color_override("default_color", Color("#1F2937"))
	hist_panel.add_child(_history_log)

	# Tab 4: CCTV
	var cctv_box := VBoxContainer.new()
	cctv_box.name = "CCTV Warnet"
	cctv_box.add_theme_constant_override("separation", 10)
	_tabs.add_child(cctv_box)

	var cam_btns := HBoxContainer.new()
	cam_btns.add_theme_constant_override("separation", 8)
	cctv_box.add_child(cam_btns)
	for cam_i in range(3):
		var cbtn := Button.new()
		cbtn.text = ["CAM 01: Meja Operator", "CAM 02: Lorong Bilik", "CAM 03: Pojok PC 13"][cam_i]
		UITheme.style_button(cbtn, Color("#1F2937"), Color("#374151"), Color("#111827"))
		var idx := cam_i
		cbtn.pressed.connect(func():
			AudioManager.play_sfx("click")
			_cctv_cam_idx = idx
			_update_cctv_view()
		)
		cam_btns.add_child(cbtn)

	var cctv_screen := PanelContainer.new()
	cctv_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cctv_screen.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#050C07"), Color("#1B3B24"), 4, 18, 16, 2))
	cctv_box.add_child(cctv_screen)

	var cctv_inner := VBoxContainer.new()
	cctv_inner.add_theme_constant_override("separation", 12)
	cctv_screen.add_child(cctv_inner)

	_cctv_cam_title = Label.new()
	_cctv_cam_title.add_theme_font_size_override("font_size", 17)
	_cctv_cam_title.add_theme_color_override("font_color", Color("#4ADE80"))
	cctv_inner.add_child(_cctv_cam_title)

	_cctv_label = Label.new()
	_cctv_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_cctv_label.add_theme_font_size_override("font_size", 16)
	_cctv_label.add_theme_color_override("font_color", Color("#BBF7D0"))
	_cctv_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cctv_inner.add_child(_cctv_label)

	# Tab 5: Bukti / Memori
	var clue_panel := PanelContainer.new()
	clue_panel.name = "Bukti / Memori"
	clue_panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#111622"), Color("#334155"), 4, 14, 12, 1))
	_tabs.add_child(clue_panel)

	_clue_log = RichTextLabel.new()
	_clue_log.bbcode_enabled = true
	_clue_log.add_theme_font_size_override("normal_font_size", 16)
	_clue_log.add_theme_color_override("default_color", Color("#E2E8F0"))
	clue_panel.add_child(_clue_log)

	# Bottom Shift Action Bar inside window
	_end_shift_btn = Button.new()
	_end_shift_btn.text = "Tutup Shift & Lanjut ke Malam Berikutnya >>"
	_end_shift_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(_end_shift_btn, Color("#15803D"), Color("#16A34A"), Color("#166534"), Color.WHITE, 6, 16, 12)
	_end_shift_btn.pressed.connect(_on_end_shift)
	inner_vbox.add_child(_end_shift_btn)

	# Retro XP Taskbar at very bottom
	var taskbar := PanelContainer.new()
	taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	taskbar.offset_top = -42
	taskbar.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#1F57B8"), Color("#0E3278"), 0, 12, 6, 1))
	add_child(taskbar)

	var tb_row := HBoxContainer.new()
	tb_row.add_theme_constant_override("separation", 12)
	taskbar.add_child(tb_row)

	var start_badge := Label.new()
	start_badge.text = " [ start ] "
	start_badge.add_theme_font_size_override("font_size", 15)
	start_badge.add_theme_color_override("font_color", Color("#A7F3D0"))
	tb_row.add_child(start_badge)

	var win_tab := Label.new()
	win_tab.text = "JAYA-BILLING 2009 (Active)"
	win_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_tab.add_theme_font_size_override("font_size", 14)
	win_tab.add_theme_color_override("font_color", Color.WHITE)
	tb_row.add_child(win_tab)

	_clock_label = Label.new()
	_clock_label.text = "23:45 WIB | 14/10/2009"
	_clock_label.add_theme_font_size_override("font_size", 14)
	_clock_label.add_theme_color_override("font_color", Color("#E0F2FE"))
	tb_row.add_child(_clock_label)

func open() -> void:
	refresh()
	visible = true
	AudioManager.play_sfx("click")

func _on_close() -> void:
	AudioManager.play_sfx("click")
	visible = false
	emit_signal("closed")

func _on_end_shift() -> void:
	AudioManager.play_sfx("door_bell")
	visible = false
	emit_signal("closed")
	GameState.advance_to_next_night()

func _send_mirc_reply(msg: String) -> void:
	AudioManager.play_sfx("mirc")
	GameState.mirc_messages.append({"sender": "Operator_Kamu", "text": msg})
	if GameState.current_night <= 2:
		GameState.mirc_messages.append({"sender": "anon_2009", "text": "Jangan percaya ingatannya. Cek history PC pelangganmu."})
	else:
		GameState.mirc_messages.append({"sender": "anon_2009", "text": "Waktu hampir habis. PC 13 menunggu."})
	refresh()

func _update_cctv_view() -> void:
	var titles := [
		"● REC [CAM 01 - MEJA OPERATOR] — 14/10/2009",
		"● REC [CAM 02 - LORONG BILIK PC 01-07] — 14/10/2009",
		"● REC [CAM 03 - POJOK BELAKANG / PC 13] — 14/10/2009",
	]
	_cctv_cam_title.text = titles[_cctv_cam_idx]
	if _cctv_cam_idx == 2:
		_cctv_label.text = GameState.cctv_note
	elif _cctv_cam_idx == 0:
		_cctv_label.text = "Kamera mengarah ke kursi operator. Kadang terlihat bayangan berdiri tepat di belakang kursimu saat lampu berkedip."
	else:
		_cctv_label.text = "Lorong bilik warnet tampak remang. Terlihat %d pelanggan aktif sedang menghadap layar CRT." % GameState.customers.size()

func refresh() -> void:
	if _billing_list == null:
		return

	_status_label.text = "Malam %d  |  Kas: Rp %d / Rp %d" % [
		GameState.current_night, GameState.night_money, GameState.target_money
	]
	_clock_label.text = ["23:10 WIB", "01:15 WIB", "02:40 WIB", "??:?? WIB", "23:45 WIB"][clamp(GameState.current_night - 1, 0, 4)] + " | 14/10/2009"

	for ch in _billing_list.get_children():
		ch.queue_free()

	if GameState.router_broken:
		var warn_p := PanelContainer.new()
		warn_p.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#FEE2E2"), Color("#DC2626"), 6, 12, 10, 1))
		var warn := Label.new()
		warn.text = "[!] KONEKSI PUTUS: Jalan ke Router Server di pojok kiri belakang lalu tekan [E] untuk restart!"
		warn.add_theme_color_override("font_color", Color("#991B1B"))
		warn.add_theme_font_size_override("font_size", 15)
		warn_p.add_child(warn)
		_billing_list.add_child(warn_p)

	if GameState.power_out:
		var warn_p2 := PanelContainer.new()
		warn_p2.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#FEE2E2"), Color("#DC2626"), 6, 12, 10, 1))
		var warn2 := Label.new()
		warn2.text = "[!] LISTRIK PADAM: Jalan ke Panel MCB Listrik di dinding belakang lalu tekan [E]!"
		warn2.add_theme_color_override("font_color", Color("#991B1B"))
		warn2.add_theme_font_size_override("font_size", 15)
		warn_p2.add_child(warn2)
		_billing_list.add_child(warn_p2)

	if GameState.customers.is_empty():
		var info_p := PanelContainer.new()
		info_p.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#E0F2FE"), Color("#0284C7"), 6, 14, 12, 1))
		var info := Label.new()
		info.text = "Semua PC pelanggan (1-12) mati.\nSegel PC 13 di pojok kanan belakang sudah terbuka. Jalan ke sana dan tekan [E]."
		info.add_theme_color_override("font_color", Color("#0C4A6E"))
		info.add_theme_font_size_override("font_size", 16)
		info_p.add_child(info)
		_billing_list.add_child(info_p)
	else:
		for c in GameState.customers:
			var prog: Dictionary = GameState.customer_progress.get(c["id"], {})
			var is_billed: bool = prog.get("billed", false)
			var is_repaired: bool = prog.get("repaired", true)

			var card := PanelContainer.new()
			var card_bg := Color("#ECFDF5") if is_billed else Color("#FFFFFF")
			var card_border := Color("#10B981") if is_billed else Color("#CBD5E1")
			card.add_theme_stylebox_override("panel", UITheme.make_panel(card_bg, card_border, 6, 14, 10, 1))
			_billing_list.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)

			var lbl := Label.new()
			var status_txt := "LUNAS" if is_billed else ("BUTUH PERBAIKAN PC (cek bilik)" if not is_repaired else "SIAP DITAGIH")
			lbl.text = "PC %02d  —  %s\nTagihan: Rp %d   |   Status: %s" % [int(c["pc"]), c["name"], int(c["fee"]), status_txt]
			lbl.add_theme_color_override("font_color", Color("#111827"))
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(lbl)

			var btn := Button.new()
			btn.text = "Sudah Lunas" if is_billed else "Proses Billing"
			btn.disabled = is_billed or not is_repaired or GameState.router_broken or GameState.power_out
			if is_billed:
				UITheme.style_button(btn, Color("#10B981"), Color("#10B981"), Color("#10B981"))
			else:
				UITheme.style_button(btn, Color("#2563EB"), Color("#3B82F6"), Color("#1D4ED8"))
			var cid: String = c["id"]
			btn.pressed.connect(func():
				AudioManager.play_sfx("click")
				GameState.bill_customer(cid)
			)
			row.add_child(btn)

	# mIRC
	var mirc_txt := ""
	for m in GameState.mirc_messages:
		var col := "#93C5FD" if m["sender"] == "Operator_Kamu" else "#4ADE80"
		mirc_txt += "[color=%s]<%s>[/color] %s\n\n" % [col, m["sender"], m["text"]]
	_mirc_log.text = mirc_txt

	# History
	var hist_txt := ""
	for c in GameState.customers:
		hist_txt += "[color=#0A3B8E][b]PC %02d — %s[/b][/color]\n" % [int(c["pc"]), c["name"]]
		for h in c.get("history", []):
			hist_txt += "   • %s\n" % h
		hist_txt += "\n"
	if hist_txt == "":
		hist_txt = "Tidak ada log browser malam ini. Hanya satu file aktif di PC 13: REC_2009_MELATI.avi"
	_history_log.text = hist_txt

	_update_cctv_view()

	# Clues
	if GameState.collected_clues.is_empty():
		_clue_log.text = "Belum ada fragmen ingatan yang terkumpul.\nPerhatikan kejanggalan di History Browser dan mIRC setiap malam."
	else:
		var ctxt := "[b]FRAGMEN INGATAN YANG DITEMUKAN:[/b]\n\n"
		for cl in GameState.collected_clues:
			ctxt += "• [color=#FDE047]%s[/color]\n\n" % cl
		_clue_log.text = ctxt

	_end_shift_btn.visible = GameState.shift_ready_to_end and GameState.current_night < 5
