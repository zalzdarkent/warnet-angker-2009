class_name OperatorOS
extends Control

signal closed
signal scare_requested(kind: String)

const PAGES := [
	{"key": "billing", "label": "Billing"},
	{"key": "mirc", "label": "mIRC"},
	{"key": "history", "label": "History"},
	{"key": "cctv", "label": "CCTV"},
	{"key": "clues", "label": "Bukti"},
	{"key": "case", "label": "Papan Kasus"},
]

var _window: PanelContainer
var _tabs: Dictionary = {}
var _pages: Dictionary = {}
var _active: String = "billing"
var _content_stack: Control

var _billing_list: VBoxContainer
var _mirc_log: RichTextLabel
var _mirc_replies: VBoxContainer
var _history_log: RichTextLabel
var _cctv_label: Label
var _cctv_title: Label
var _cctv_idx: int = 2
var _cctv_buttons: Array[Button] = []
var _cctv_tex: TextureRect
var _cctv_view: SubViewport
var _cctv_cam: Camera3D
var _clues_log: RichTextLabel
var _case_log: RichTextLabel

var _status_night: PanelContainer
var _status_money: PanelContainer
var _status_clock: PanelContainer
var _status_session: PanelContainer
var _end_shift_btn: Button
var _connection: Label
var _billing_total: Label
var _clock_base: int = 23 * 60 + 10
var _clock_elapsed: float = 0.0
var _clock_shown: int = -1

const CCTV_CAMS := [
	{"pos": Vector3(-4.65, 2.85, 6.85), "look": Vector3(1.8, 0.9, 4.1)},
	{"pos": Vector3(4.65, 2.85, -6.85), "look": Vector3(-0.5, 1.0, 1.5)},
	{"pos": Vector3(1.0, 3.16, -4.85), "look": Vector3(3.6, 0.95, -5.7)},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.state_changed.connect(refresh)

func _build_ui() -> void:
	var desktop := ColorRect.new()
	desktop.color = RetroTheme.DESKTOP
	desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desktop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	_window = PanelContainer.new()
	_window.add_theme_stylebox_override("panel", RetroTheme.bevel(RetroTheme.FACE, true, 2, 2))
	margin.add_child(_window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	_window.add_child(root)

	var bar := RetroTheme.titlebar("JAYA-BILLING 2009  -  Operator Terminal")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_on_close)

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 6)
	menu_margin.add_theme_constant_override("margin_top", 4)
	menu_margin.add_theme_constant_override("margin_bottom", 2)
	root.add_child(menu_margin)
	menu_margin.add_child(RetroTheme.menubar())

	# Tab strip + shift action
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 2)
	var tab_margin := MarginContainer.new()
	tab_margin.add_theme_constant_override("margin_left", 6)
	tab_margin.add_theme_constant_override("margin_right", 6)
	root.add_child(tab_margin)
	tab_margin.add_child(tab_row)

	for p in PAGES:
		var btn := Button.new()
		btn.text = p["label"]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size.y = 24
		var key: String = p["key"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			_show_page(key)
		)
		tab_row.add_child(btn)
		_tabs[key] = btn

	tab_row.add_child(RetroTheme.spacer(true))

	_end_shift_btn = Button.new()
	_end_shift_btn.text = "TUTUP SHIFT >>"
	_end_shift_btn.focus_mode = Control.FOCUS_NONE
	_end_shift_btn.custom_minimum_size.y = 24
	RetroTheme.style_button(_end_shift_btn, RetroTheme.FACE, RetroTheme.FACE_HI, RetroTheme.FACE_LO, RetroTheme.SUCCESS)
	_end_shift_btn.pressed.connect(_on_end_shift)
	tab_row.add_child(_end_shift_btn)

	_content_stack = Control.new()
	_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content_margin := MarginContainer.new()
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 6)
	content_margin.add_theme_constant_override("margin_right", 6)
	content_margin.add_theme_constant_override("margin_bottom", 4)
	root.add_child(content_margin)
	content_margin.add_child(_content_stack)

	_pages["billing"] = _build_billing()
	_pages["mirc"] = _build_mirc()
	_pages["history"] = _build_history()
	_pages["cctv"] = _build_cctv()
	_pages["clues"] = _build_clues()
	_pages["case"] = _build_case()
	for key in _pages.keys():
		var page: Control = _pages[key]
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		_content_stack.add_child(page)

	# Status bar
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 2)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 4)
	status_margin.add_theme_constant_override("margin_right", 4)
	status_margin.add_theme_constant_override("margin_bottom", 4)
	root.add_child(status_margin)
	status_margin.add_child(status)

	_status_night = RetroTheme.status_segment("", true)
	status.add_child(_status_night)
	_connection = _status_night.get_child(0) as Label
	RetroTheme.label_style(_connection, RetroTheme.FS_SM, RetroTheme.BLACK)

	_status_money = RetroTheme.status_segment("KAS Rp 0 / Rp 0", true)
	status.add_child(_status_money)
	_status_clock = RetroTheme.status_segment("23:10", false)
	status.add_child(_status_clock)
	_status_session = RetroTheme.status_segment("SESI #13", false)
	status.add_child(_status_session)

	_show_page("billing")

func _process(delta: float) -> void:
	if not visible:
		return
	_clock_elapsed += delta
	if GameState.current_night == 4:
		return
	var total := _clock_base + int(_clock_elapsed / 6.0)
	if total != _clock_shown:
		_clock_shown = total
		_set_segment(_status_clock, "%02d:%02d" % [(total / 60) % 24, total % 60])

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode
		if code >= KEY_1 and code <= KEY_6:
			var idx := code - KEY_1
			if idx < PAGES.size():
				AudioManager.play_sfx("click")
				_show_page(PAGES[idx]["key"])
				get_viewport().set_input_as_handled()

func setup_cctv(world: World3D) -> void:
	if world == null:
		return
	_cctv_view = SubViewport.new()
	_cctv_view.size = Vector2i(512, 320)
	_cctv_view.world_3d = world
	_cctv_view.transparent_bg = false
	_cctv_view.msaa_3d = Viewport.MSAA_DISABLED
	_cctv_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_cctv_view)

	_cctv_cam = Camera3D.new()
	_cctv_cam.fov = 74.0
	_cctv_cam.cull_mask = 3
	_cctv_view.add_child(_cctv_cam)
	_cctv_cam.current = true

	if _cctv_tex:
		_cctv_tex.texture = _cctv_view.get_texture()
	_apply_cctv_camera(_cctv_idx)

func _apply_cctv_camera(idx: int) -> void:
	if _cctv_cam == null:
		return
	var cam: Dictionary = CCTV_CAMS[clampi(idx, 0, CCTV_CAMS.size() - 1)]
	var pos: Vector3 = cam["pos"]
	var look: Vector3 = cam["look"]
	var dir: Vector3 = (look - pos).normalized()
	_cctv_cam.global_position = pos + dir * 0.28
	_cctv_cam.look_at(look, Vector3.UP)

func _set_feed_active(on: bool) -> void:
	if _cctv_view == null:
		return
	_cctv_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func _set_segment(seg: PanelContainer, text: String) -> void:
	var l := seg.get_child(0) as Label
	if l:
		l.text = text

# ---------------------------------------------------------------------------
# Pages
# ---------------------------------------------------------------------------

func _build_billing() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	page.add_child(head)
	var title := Label.new()
	title.text = "Billing Pelanggan"
	RetroTheme.label_style(title, RetroTheme.FS_LG, RetroTheme.BLACK, true)
	head.add_child(title)
	head.add_child(RetroTheme.spacer(true))
	head.add_child(RetroTheme.chip("klik Proses Billing untuk menagih", RetroTheme.TEXT_MUTED))

	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", RetroTheme.field_box(0, 0))
	page.add_child(field)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	field.add_child(scroll)

	_billing_list = VBoxContainer.new()
	_billing_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_billing_list)

	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", RetroTheme.bevel(RetroTheme.FACE, true, 8, 4))
	page.add_child(foot)
	_billing_total = Label.new()
	RetroTheme.label_style(_billing_total, RetroTheme.FS_SM, RetroTheme.BLACK, true)
	foot.add_child(_billing_total)
	return page

func _build_mirc() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)

	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", RetroTheme.field_box(0, 0))
	page.add_child(field)

	_mirc_log = RichTextLabel.new()
	_mirc_log.bbcode_enabled = true
	_mirc_log.scroll_following = true
	_mirc_log.add_theme_font_override("normal_font", RetroTheme.mono_font())
	_mirc_log.add_theme_font_size_override("normal_font_size", RetroTheme.FS_MD)
	_mirc_log.add_theme_color_override("default_color", Color("#00FF66"))
	var term_bg := PanelContainer.new()
	term_bg.add_theme_stylebox_override("panel", RetroTheme.flat_box(Color("#000000"), 8, 6))
	field.add_child(term_bg)
	term_bg.add_child(_mirc_log)

	var replies_label := Label.new()
	replies_label.text = "Balas:"
	RetroTheme.label_style(replies_label, RetroTheme.FS_SM, RetroTheme.BLACK, true)
	page.add_child(replies_label)

	var rep_scroll := ScrollContainer.new()
	rep_scroll.custom_minimum_size.y = 74
	rep_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(rep_scroll)
	_mirc_replies = VBoxContainer.new()
	_mirc_replies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mirc_replies.add_theme_constant_override("separation", 2)
	rep_scroll.add_child(_mirc_replies)
	return page

func _build_history() -> Control:
	var page := VBoxContainer.new()
	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", RetroTheme.field_box(8, 6))
	page.add_child(field)
	_history_log = RichTextLabel.new()
	_history_log.bbcode_enabled = true
	_history_log.add_theme_font_override("normal_font", RetroTheme.mono_font())
	_history_log.add_theme_font_size_override("normal_font_size", RetroTheme.FS_MD)
	_history_log.add_theme_color_override("default_color", RetroTheme.BLACK)
	field.add_child(_history_log)
	return page

func _build_cctv() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	page.add_child(chips)
	var labels := ["CAM 01", "CAM 02", "CAM 03"]
	for i in range(3):
		var b := Button.new()
		b.text = labels[i]
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			_cctv_idx = idx
			_refresh_cctv()
			if idx == 2 and GameState.current_night >= 2:
				emit_signal("scare_requested", "cctv")
		)
		chips.add_child(b)
		_cctv_buttons.append(b)

	var screen := PanelContainer.new()
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_theme_stylebox_override("panel", RetroTheme.flat_box(Color("#000000"), 10, 8))
	page.add_child(screen)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	screen.add_child(v)
	_cctv_title = Label.new()
	RetroTheme.label_style(_cctv_title, RetroTheme.FS_SM, Color("#00FF66"), true)
	v.add_child(_cctv_title)
	var holder := Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(holder)

	_cctv_tex = TextureRect.new()
	_cctv_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cctv_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cctv_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cctv_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_cctv_tex)

	var tint := ColorRect.new()
	tint.color = Color(0.10, 0.45, 0.18, 0.10)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tint)
	holder.add_child(UITheme.scanlines(0.12))

	var note_bg := PanelContainer.new()
	note_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	note_bg.offset_left = 0
	note_bg.offset_top = -32
	note_bg.offset_right = 0
	note_bg.offset_bottom = 0
	note_bg.add_theme_stylebox_override("panel", RetroTheme.flat_box(Color(0, 0, 0, 0.55), 8, 4))
	holder.add_child(note_bg)

	_cctv_label = Label.new()
	_cctv_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_cctv_label.add_theme_font_override("font", RetroTheme.mono_font())
	RetroTheme.label_style(_cctv_label, RetroTheme.FS_SM, Color("#00FF66"))
	note_bg.add_child(_cctv_label)
	return page

func _build_clues() -> Control:
	var page := VBoxContainer.new()
	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", RetroTheme.field_box(10, 8))
	page.add_child(field)
	_clues_log = RichTextLabel.new()
	_clues_log.bbcode_enabled = true
	_clues_log.add_theme_font_override("normal_font", RetroTheme.ui_font())
	_clues_log.add_theme_font_size_override("normal_font_size", RetroTheme.FS_MD)
	_clues_log.add_theme_color_override("default_color", RetroTheme.BLACK)
	field.add_child(_clues_log)
	return page

func _build_case() -> Control:
	var page := VBoxContainer.new()
	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", RetroTheme.field_box(10, 8))
	page.add_child(field)
	_case_log = RichTextLabel.new()
	_case_log.bbcode_enabled = true
	_case_log.add_theme_font_override("normal_font", RetroTheme.ui_font())
	_case_log.add_theme_font_size_override("normal_font_size", RetroTheme.FS_MD)
	_case_log.add_theme_color_override("default_color", RetroTheme.BLACK)
	field.add_child(_case_log)
	return page

# ---------------------------------------------------------------------------
# Navigation
# ---------------------------------------------------------------------------

func _show_page(key: String) -> void:
	_active = key
	for k in _pages.keys():
		(_pages[k] as Control).visible = (k == key)
	for k in _tabs.keys():
		_style_tab(_tabs[k] as Button, k == key)
	_set_feed_active(key == "cctv")

func _style_tab(btn: Button, active: bool) -> void:
	var pad_h := 12
	var pad_v := 5
	if active:
		var normal := RetroTheme.bevel(RetroTheme.FACE_HI, true, pad_h, pad_v)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", normal)
		btn.add_theme_stylebox_override("pressed", normal)
		btn.add_theme_stylebox_override("focus", normal)
		btn.add_theme_color_override("font_color", RetroTheme.BLACK)
		btn.add_theme_color_override("font_hover_color", RetroTheme.BLACK)
		btn.add_theme_color_override("font_pressed_color", RetroTheme.BLACK)
	else:
		RetroTheme.style_button(btn, RetroTheme.FACE, RetroTheme.FACE_HI, RetroTheme.FACE_LO, RetroTheme.BLACK, 0, pad_h, pad_v)
	btn.add_theme_font_override("font", RetroTheme.ui_font())
	btn.add_theme_font_size_override("font_size", RetroTheme.FS_MD)

# ---------------------------------------------------------------------------
# Refresh
# ---------------------------------------------------------------------------

func refresh() -> void:
	if _billing_list == null:
		return
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	var clocks := ["23:10", "01:15", "02:40", "??:??", "23:45"]
	var state := "KONEKSI: OK"
	var state_col := RetroTheme.BLACK
	if GameState.power_out:
		state = "LISTRIK PADAM"
		state_col = RetroTheme.DANGER
	elif GameState.router_broken:
		state = "KONEKSI PUTUS"
		state_col = RetroTheme.DANGER
	_connection.text = "%s  |  %s WIB  |  %s" % [
		str(cfg.get("chapter", "")), clocks[clampi(GameState.current_night - 1, 0, 4)], state
	]
	_connection.add_theme_color_override("font_color", state_col)
	_set_segment(_status_money, "KAS  %s / %s" % [_rupiah(GameState.night_money), _rupiah(GameState.target_money)])
	_set_segment(_status_session, "SESI #13")

	var bases := [23 * 60 + 10, 1 * 60 + 15, 2 * 60 + 40, -1, 23 * 60 + 45]
	_clock_base = int(bases[clampi(GameState.current_night - 1, 0, 4)])
	_clock_shown = -1
	if _clock_base < 0:
		_set_segment(_status_clock, "??:??")

	var clues_count := GameState.collected_clues.size() + GameState.memory_fragments.size()
	(_tabs["clues"] as Button).text = "Bukti (%d)" % clues_count

	_end_shift_btn.visible = GameState.shift_ready_to_end and GameState.current_night < 5

	_refresh_billing()
	_refresh_mirc()
	_refresh_history()
	_refresh_cctv()
	_refresh_clues(cfg)
	_refresh_case(cfg)

func _refresh_billing() -> void:
	for ch in _billing_list.get_children():
		ch.queue_free()

	if GameState.router_broken or GameState.power_out:
		var warn := Label.new()
		warn.text = "  ! Perbaiki router / listrik dulu sebelum memproses billing."
		RetroTheme.label_style(warn, RetroTheme.FS_MD, RetroTheme.DANGER, true)
		_billing_list.add_child(_row_wrap(warn))

	if _billing_total:
		var paid_total := 0
		var paid_count := 0
		for c in GameState.customers:
			if GameState.customer_progress.get(c["id"], {}).get("billed", false):
				paid_total += int(c.get("fee", 0))
				paid_count += 1
		_billing_total.text = "TOTAL DITAGIH: %s      LUNAS %d / %d" % [
			_rupiah(paid_total), paid_count, GameState.customers.size()
		]

	if GameState.customers.is_empty():
		var info := Label.new()
		info.text = "  Tidak ada pelanggan. Jalan ke PC 13 di pojok belakang dan tekan [E]."
		RetroTheme.label_style(info, RetroTheme.FS_MD, RetroTheme.BLACK)
		_billing_list.add_child(_row_wrap(info))
		return

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	for pair in [["PC", 52], ["NAMA PELANGGAN", 0], ["TAGIHAN", 100], ["STATUS", 120]]:
		var l := Label.new()
		l.text = pair[0]
		RetroTheme.label_style(l, RetroTheme.FS_XS, RetroTheme.TEXT_DIM, true)
		if pair[0] == "PC" or pair[0] == "TAGIHAN" or pair[0] == "STATUS":
			l.custom_minimum_size.x = pair[1]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if pair[0] != "PC" else HORIZONTAL_ALIGNMENT_LEFT
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(l)
	header.add_child(RetroTheme.spacer(false, false))
	var spacer_btn := Control.new()
	spacer_btn.custom_minimum_size.x = 118
	header.add_child(spacer_btn)
	_billing_list.add_child(header)
	_billing_list.add_child(_separator())

	for c in GameState.customers:
		var prog: Dictionary = GameState.customer_progress.get(c["id"], {})
		var is_billed: bool = prog.get("billed", false)
		var is_repaired: bool = prog.get("repaired", true)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var pc_lbl := Label.new()
		pc_lbl.text = "%02d" % int(c["pc"])
		pc_lbl.custom_minimum_size.x = 52
		RetroTheme.label_style(pc_lbl, RetroTheme.FS_MD, RetroTheme.BLACK)
		row.add_child(pc_lbl)

		var name_lbl := Label.new()
		name_lbl.text = str(c["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		RetroTheme.label_style(name_lbl, RetroTheme.FS_MD, RetroTheme.BLACK, true)
		row.add_child(name_lbl)

		var fee_lbl := Label.new()
		fee_lbl.text = _rupiah(int(c["fee"]))
		fee_lbl.custom_minimum_size.x = 100
		fee_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		RetroTheme.label_style(fee_lbl, RetroTheme.FS_MD, RetroTheme.BLACK)
		row.add_child(fee_lbl)

		var status := "LUNAS"
		var col := RetroTheme.SUCCESS
		if not is_billed and not is_repaired:
			status = "PC RUSAK"
			col = RetroTheme.AMBER
		elif not is_billed:
			status = "SIAP TAGIH"
			col = RetroTheme.NAVY
		var status_lbl := Label.new()
		status_lbl.text = status
		status_lbl.custom_minimum_size.x = 120
		RetroTheme.label_style(status_lbl, RetroTheme.FS_SM, col, true)
		row.add_child(status_lbl)

		var btn := Button.new()
		btn.text = "Lunas" if is_billed else "Proses Billing"
		btn.custom_minimum_size.x = 118
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = is_billed or not is_repaired or GameState.router_broken or GameState.power_out
		RetroTheme.style_button(btn)
		var cid: String = c["id"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			GameState.bill_customer(cid)
		)
		row.add_child(btn)

		if is_billed:
			row.modulate = Color(1, 1, 1, 0.55)
		_billing_list.add_child(_row_wrap(row))
		_billing_list.add_child(_separator())

func _row_wrap(row: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", RetroTheme.flat_box(RetroTheme.WHITE, 8, 5))
	p.add_child(row)
	return p

func _separator() -> ColorRect:
	var c := ColorRect.new()
	c.color = RetroTheme.FACE
	c.custom_minimum_size.y = 1
	return c

func _refresh_mirc() -> void:
	var txt := ""
	for m in GameState.mirc_messages:
		var sender := str(m["sender"])
		var col := "#00FF66"
		if sender == "Operator_Kamu":
			col = "#FFFF66"
		elif sender in ["Boss_Jaya", "SYSTEM"]:
			col = "#FF6666"
		elif sender == "PC_13":
			col = "#FF66FF"
		txt += "[color=%s]<%s>[/color] %s\n" % [col, sender, str(m["text"])]
	_mirc_log.text = txt

	for ch in _mirc_replies.get_children():
		ch.queue_free()
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	for r in cfg.get("mirc_replies", []):
		var btn := Button.new()
		btn.text = str(r.get("label", r.get("text", "Balas")))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		RetroTheme.style_button(btn, RetroTheme.FACE, RetroTheme.FACE_HI, RetroTheme.FACE_LO, RetroTheme.BLACK, 0, 8, 4)
		var msg := str(r.get("text", ""))
		var resp := str(r.get("response", ""))
		btn.pressed.connect(func() -> void: _send_mirc_reply(msg, resp))
		_mirc_replies.add_child(btn)

func _refresh_history() -> void:
	var txt := ""
	for c in GameState.customers:
		txt += "[b]PC %02d - %s[/b]\n" % [int(c["pc"]), str(c["name"])]
		for h in c.get("history", []):
			txt += "   %s\n" % str(h)
		txt += "\n"
	if txt == "":
		txt = "Tidak ada log browser malam ini.\nFile aktif di PC 13: REC_2009_MELATI.avi"
	_history_log.text = txt

func _refresh_cctv() -> void:
	if _cctv_title == null:
		return
	_cctv_title.text = ["● REC  CAM 01 - MEJA OPERATOR", "● REC  CAM 02 - LORONG BILIK", "● REC  CAM 03 - POJOK PC 13"][_cctv_idx]
	_apply_cctv_camera(_cctv_idx)
	if _cctv_idx == 2:
		_cctv_label.text = GameState.cctv_note
	elif _cctv_idx == 0:
		_cctv_label.text = "Kamera mengarah ke kursi operator.\nKadang ada bayangan berdiri di belakang kursi."
	else:
		_cctv_label.text = "Lorong bilik tampak remang.\n%d pelanggan aktif menghadap layar CRT." % GameState.customers.size()
	for i in range(_cctv_buttons.size()):
		var b := _cctv_buttons[i]
		if i == _cctv_idx:
			RetroTheme.style_button(b, RetroTheme.FACE_HI, RetroTheme.FACE_HI, RetroTheme.FACE_HI, RetroTheme.NAVY)
		else:
			RetroTheme.style_button(b)

func _refresh_clues(cfg: Dictionary) -> void:
	var txt := "[b]BUKTI & FRAGMEN MEMORI[/b]\n\n"
	if GameState.collected_clues.is_empty() and GameState.memory_fragments.is_empty():
		txt += "Belum ada bukti. Periksa History, mIRC, dan benda mencurigakan di warnet.\n"
	else:
		for cl in GameState.collected_clues:
			txt += "[color=#806000][b]BUKTI[/b][/color]  %s\n\n" % str(cl)
		for f in GameState.memory_fragments:
			txt += "[color=#000080][b]%s[/b][/color]  (Malam %d)\n%s\n\n" % [
				str(f.get("title", "")), int(f.get("night", 1)), str(f.get("text", ""))
			]
	txt += "\n[b]TEORI SAAT INI[/b]\n%s" % str(cfg.get("case_theory", "-"))
	_clues_log.text = txt

func _refresh_case(cfg: Dictionary) -> void:
	var txt := "[b]PAPAN KASUS - MALAM %d[/b]\n\n" % GameState.current_night
	txt += "[color=#806000][b]TEORI DI PAPAN[/b][/color]\n%s\n\n" % str(cfg.get("case_theory", "-"))
	txt += "[b]FAKTA TERKUMPUL[/b]  (%d bukti, %d fragmen)\n" % [
		GameState.collected_clues.size(), GameState.memory_fragments.size()
	]
	if GameState.collected_clues.is_empty() and GameState.memory_fragments.is_empty():
		txt += "  - belum ada\n"
	for cl in GameState.collected_clues:
		txt += "  - %s\n" % str(cl)
	for f in GameState.memory_fragments:
		txt += "  - %s: %s\n" % [str(f.get("title", "")), str(f.get("text", ""))]
	txt += "\n[b]BENANG MERAH[/b]\n"
	for line in _thread_lines():
		txt += "  - %s\n" % line
	_case_log.text = txt

func _thread_lines() -> Array[String]:
	var lines: Array[String] = []
	var n := GameState.current_night
	if n <= 2:
		lines.append("Semua gangguan mengarah ke PC 13 yang tersegel.")
		lines.append("Pelanggan aneh hanya datang saat hujan.")
	elif n == 3:
		lines.append("Listrik padam tepat saat PC 13 menyala sendiri.")
		lines.append("Chat 'dokter jaga' muncul di jaringan warnet tertutup.")
	elif n == 4:
		lines.append("Ruang ICU 304 muncul di tiga sumber berbeda.")
		lines.append("Gelang pasien berukuran pas di tanganmu.")
	else:
		lines.append("PC 13 menyimpan rekaman Jl. Melati 14/10/2009.")
		lines.append("Keluarga korban menunggu di dunia nyata.")
	return lines

# ---------------------------------------------------------------------------
# Helpers / actions
# ---------------------------------------------------------------------------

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

func open() -> void:
	refresh()
	visible = true
	_set_feed_active(_active == "cctv")
	AudioManager.play_sfx("click")

func _on_close() -> void:
	AudioManager.play_sfx("click")
	_set_feed_active(false)
	visible = false
	emit_signal("closed")

func _on_end_shift() -> void:
	AudioManager.play_sfx("door_bell")
	_set_feed_active(false)
	visible = false
	emit_signal("closed")
	GameState.advance_to_next_night()

func _send_mirc_reply(msg: String, response: String) -> void:
	AudioManager.play_sfx("mirc")
	GameState.mirc_messages.append({"sender": "Operator_Kamu", "text": msg})
	if response != "":
		GameState.mirc_messages.append({"sender": "anon_2009", "text": response})
	elif GameState.current_night <= 2:
		GameState.mirc_messages.append({"sender": "anon_2009", "text": "Jangan percaya ingatannya. Cek history PC pelangganmu."})
	else:
		GameState.mirc_messages.append({"sender": "anon_2009", "text": "Waktu hampir habis. PC 13 menunggu."})
	refresh()
