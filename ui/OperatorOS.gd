class_name OperatorOS
extends Control

signal closed

const PAGES := [
	{"key": "billing", "num": "01", "title": "Billing Pelanggan", "subtitle": "Proses tagihan dan pantau target kas malam ini."},
	{"key": "mirc", "num": "02", "title": "mIRC Chat", "subtitle": "Saluran lokal #warnet-jaya · ada yang menyahut dengan nama aneh."},
	{"key": "history", "num": "03", "title": "History Browser", "subtitle": "Log situs yang dibuka tiap PC malam ini."},
	{"key": "cctv", "num": "04", "title": "CCTV Warnet", "subtitle": "Tiga kamera, satu sudut yang tidak pernah mau fokus."},
	{"key": "clues", "num": "05", "title": "Bukti / Memori", "subtitle": "Fragmen yang tidak seharusnya kamu ingat."},
	{"key": "case", "num": "06", "title": "Papan Kasus", "subtitle": "Susun fakta. Perhatikan teori yang terus berubah."},
]

var _window: PanelContainer
var _nav_buttons: Dictionary = {}
var _pages: Dictionary = {}
var _active_page: String = "billing"
var _page_title: Label
var _page_subtitle: Label

var _billing_list: VBoxContainer
var _billing_alerts: VBoxContainer
var _mirc_log: RichTextLabel
var _mirc_replies_box: VBoxContainer
var _history_log: RichTextLabel
var _cctv_cam_title: Label
var _cctv_label: Label
var _cctv_cam_idx: int = 2
var _cctv_buttons: Array[Button] = []
var _clue_list: VBoxContainer
var _case_board: VBoxContainer

var _status_label: Label
var _status_dot: PanelContainer
var _clock_label: Label
var _end_shift_btn: Button
var _shift_hint: Label
var _money_label: Label
var _target_label: Label
var _kpi_money: PanelContainer
var _kpi_target: PanelContainer
var _kpi_customers: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.state_changed.connect(refresh)

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	add_child(UITheme.grid_rect(Color(UITheme.BORDER, 0.22), 44))

	var glow := TextureRect.new()
	glow.texture = UITheme.glow_texture(UITheme.ACCENT, 512)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	glow.offset_left = -520
	glow.offset_top = -260
	glow.offset_right = 240
	glow.offset_bottom = 500
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(glow)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	_window = PanelContainer.new()
	_window.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_XL, 0, 0, 1, true))
	margin.add_child(_window)

	var win_v := VBoxContainer.new()
	win_v.add_theme_constant_override("separation", 0)
	_window.add_child(win_v)

	_build_title_bar(win_v)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win_v.add_child(body)

	_build_sidebar(body)
	_build_content(body)
	_build_status_bar(win_v)

	_show_page("billing", false)

func _build_title_bar(parent: VBoxContainer) -> void:
	var bar := PanelContainer.new()
	var sb := UITheme.panel_box(Color(UITheme.BG_2, 0.72), UITheme.BORDER_SOFT, UITheme.R_XL, 18, 10)
	sb.border_width_top = 0
	sb.border_width_left = 0
	sb.border_width_right = 0
	bar.add_theme_stylebox_override("panel", sb)
	parent.add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)

	var dots := HBoxContainer.new()
	dots.add_theme_constant_override("separation", 6)
	row.add_child(dots)
	for c in [UITheme.DANGER, UITheme.AMBER, UITheme.SUCCESS]:
		var dot := PanelContainer.new()
		var dsb := UITheme.panel_box(Color(c, 0.85), Color(c, 0.9), 5, 0, 0)
		dsb.content_margin_left = 0
		dsb.content_margin_right = 0
		dsb.content_margin_top = 0
		dsb.content_margin_bottom = 0
		dot.add_theme_stylebox_override("panel", dsb)
		dot.custom_minimum_size = Vector2(10, 10)
		dots.add_child(dot)

	var title := UITheme.mono_label("JAYA-BILLING 2009", UITheme.FS_SM, UITheme.TEXT)
	row.add_child(title)
	row.add_child(UITheme.tag("OPERATOR TERMINAL", UITheme.TEXT_DIM))
	row.add_child(UITheme.spacer(true))

	_status_dot = PanelContainer.new()
	var ssb := UITheme.panel_box(UITheme.SUCCESS, UITheme.SUCCESS, 4, 0, 0)
	ssb.content_margin_left = 0
	ssb.content_margin_right = 0
	ssb.content_margin_top = 0
	ssb.content_margin_bottom = 0
	_status_dot.add_theme_stylebox_override("panel", ssb)
	_status_dot.custom_minimum_size = Vector2(8, 8)
	row.add_child(_status_dot)

	_status_label = UITheme.mono_label("KONEKSI STABIL", UITheme.FS_XS, UITheme.SUCCESS)
	row.add_child(_status_label)

	_clock_label = UITheme.mono_label("23:10 WIB · 14/10/2009", UITheme.FS_XS, UITheme.TEXT_DIM)
	row.add_child(_clock_label)

	var close_btn := Button.new()
	close_btn.text = "TUTUP  [ESC]"
	UITheme.button_variant(close_btn, UITheme.ButtonVariant.GHOST)
	close_btn.add_theme_font_size_override("font_size", UITheme.FS_XS)
	close_btn.pressed.connect(_on_close)
	row.add_child(close_btn)

func _build_sidebar(parent: HBoxContainer) -> void:
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 236
	var sb := UITheme.panel_box(Color(UITheme.BG_2, 0.55), UITheme.BORDER_SOFT, 0, 16, 16)
	sb.border_width_top = 0
	sb.border_width_left = 0
	sb.border_width_bottom = 0
	side.add_theme_stylebox_override("panel", sb)
	parent.add_child(side)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	side.add_child(v)

	var brand := Label.new()
	brand.text = "JAYA NET"
	brand.add_theme_font_override("font", UITheme.mono_font())
	UITheme.label_style(brand, UITheme.FS_XL, UITheme.TEXT, true)
	v.add_child(brand)
	v.add_child(UITheme.tag("WARNET · EST. 2009", UITheme.ACCENT))
	v.add_child(UITheme.divider(UITheme.BORDER_SOFT, 10))

	for p in PAGES:
		var btn := Button.new()
		btn.text = "%s   %s" % [p["num"], p["title"]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_override("font", UITheme.mono_font())
		btn.add_theme_font_size_override("font_size", UITheme.FS_SM)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var key: String = p["key"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			_show_page(key)
		)
		v.add_child(btn)
		_nav_buttons[key] = btn

	v.add_child(UITheme.spacer(false, true))
	v.add_child(UITheme.divider(UITheme.BORDER_SOFT, 8))

	var kas_meta := UITheme.tag("KAS MALAM INI", UITheme.TEXT_DIM)
	v.add_child(kas_meta)
	_money_label = Label.new()
	UITheme.label_style(_money_label, UITheme.FS_XL, UITheme.SUCCESS, true)
	v.add_child(_money_label)
	_target_label = UITheme.mono_label("", UITheme.FS_XS, UITheme.TEXT_DIM)
	v.add_child(_target_label)

	_shift_hint = UITheme.mono_label("", UITheme.FS_XS, UITheme.AMBER)
	v.add_child(_shift_hint)

	_end_shift_btn = Button.new()
	_end_shift_btn.text = "Tutup Shift  →"
	UITheme.button_variant(_end_shift_btn, UITheme.ButtonVariant.SUCCESS)
	_end_shift_btn.pressed.connect(_on_end_shift)
	v.add_child(_end_shift_btn)

func _build_content(parent: HBoxContainer) -> void:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	parent.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margin.add_child(v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	v.add_child(header)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	header.add_child(hv)
	_page_title = UITheme.heading("", UITheme.FS_XL, UITheme.TEXT)
	hv.add_child(_page_title)
	_page_subtitle = UITheme.body("", UITheme.FS_SM, UITheme.TEXT_MUTED)
	hv.add_child(_page_subtitle)

	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(stack)

	_pages["billing"] = _build_billing_page()
	_pages["mirc"] = _build_mirc_page()
	_pages["history"] = _build_history_page()
	_pages["cctv"] = _build_cctv_page()
	_pages["clues"] = _build_clues_page()
	_pages["case"] = _build_case_page()
	for key in _pages.keys():
		var page: Control = _pages[key]
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		stack.add_child(page)

func _build_status_bar(parent: VBoxContainer) -> void:
	var bar := PanelContainer.new()
	var sb := UITheme.panel_box(Color(UITheme.BG_2, 0.7), UITheme.BORDER_SOFT, UITheme.R_XL, 18, 6)
	sb.border_width_bottom = 0
	sb.border_width_left = 0
	sb.border_width_right = 0
	bar.add_theme_stylebox_override("panel", sb)
	parent.add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	bar.add_child(row)
	row.add_child(UITheme.mono_label("SESI OPERATOR #13", UITheme.FS_XS, UITheme.TEXT_DIM))
	row.add_child(UITheme.mono_label("·", UITheme.FS_XS, UITheme.TEXT_DIM))
	row.add_child(UITheme.mono_label("MEMORI: 64 MB RAM", UITheme.FS_XS, UITheme.TEXT_DIM))
	row.add_child(UITheme.spacer(true))
	row.add_child(UITheme.mono_label("v1.4.2 · JAYA-BILLING", UITheme.FS_XS, UITheme.TEXT_DIM))

# ---------------------------------------------------------------------------
# Pages
# ---------------------------------------------------------------------------

func _build_billing_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)

	var kpi := HBoxContainer.new()
	kpi.add_theme_constant_override("separation", 10)
	page.add_child(kpi)
	_kpi_money = _stat_block("KAS MALAM", UITheme.SUCCESS)
	_kpi_target = _stat_block("TARGET", UITheme.AMBER)
	_kpi_customers = _stat_block("PELANGGAN", UITheme.ACCENT)
	kpi.add_child(_kpi_money)
	kpi.add_child(_kpi_target)
	kpi.add_child(_kpi_customers)

	_billing_alerts = VBoxContainer.new()
	_billing_alerts.add_theme_constant_override("separation", 8)
	page.add_child(_billing_alerts)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_billing_list = VBoxContainer.new()
	_billing_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_billing_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_billing_list)
	return page

func _build_mirc_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)

	var term := PanelContainer.new()
	term.size_flags_vertical = Control.SIZE_EXPAND_FILL
	term.add_theme_stylebox_override("panel", UITheme.panel_box(Color("#07110D"), Color(UITheme.SUCCESS, 0.25), UITheme.R_MD, 16, 14))
	page.add_child(term)

	var term_v := VBoxContainer.new()
	term.add_child(term_v)
	var term_head := HBoxContainer.new()
	term_v.add_child(term_head)
	term_head.add_child(UITheme.tag("#WARNET-JAYA", UITheme.SUCCESS))
	term_head.add_child(UITheme.spacer(true))
	term_head.add_child(UITheme.tag("IRC 2009 · 8 USER", UITheme.TEXT_DIM))

	_mirc_log = RichTextLabel.new()
	_mirc_log.bbcode_enabled = true
	_mirc_log.scroll_following = true
	_mirc_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mirc_log.add_theme_font_override("normal_font", UITheme.mono_font())
	_mirc_log.add_theme_font_size_override("normal_font_size", UITheme.FS_SM)
	_mirc_log.add_theme_color_override("default_color", Color("#CDEFD9"))
	term_v.add_child(_mirc_log)

	var reply_head := UITheme.tag("BALAS CEPAT", UITheme.TEXT_DIM)
	page.add_child(reply_head)
	var reply_scroll := ScrollContainer.new()
	reply_scroll.custom_minimum_size.y = 96
	reply_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(reply_scroll)
	_mirc_replies_box = VBoxContainer.new()
	_mirc_replies_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mirc_replies_box.add_theme_constant_override("separation", 6)
	reply_scroll.add_child(_mirc_replies_box)
	return page

func _build_history_page() -> Control:
	var page := VBoxContainer.new()
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE_2, UITheme.BORDER, UITheme.R_MD, 18, 16))
	page.add_child(panel)
	_history_log = RichTextLabel.new()
	_history_log.bbcode_enabled = true
	_history_log.add_theme_font_override("normal_font", UITheme.mono_font())
	_history_log.add_theme_font_size_override("normal_font_size", UITheme.FS_SM)
	_history_log.add_theme_color_override("default_color", UITheme.TEXT)
	panel.add_child(_history_log)
	return page

func _build_cctv_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	page.add_child(chips)
	var labels := ["CAM 01 · MEJA OPERATOR", "CAM 02 · LORONG BILIK", "CAM 03 · POJOK PC 13"]
	for i in range(3):
		var b := Button.new()
		b.text = labels[i]
		b.add_theme_font_size_override("font_size", UITheme.FS_XS)
		UITheme.button_variant(b, UITheme.ButtonVariant.SECONDARY)
		var idx := i
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			_cctv_cam_idx = idx
			_update_cctv_view()
			_style_cctv_buttons()
		)
		chips.add_child(b)
		_cctv_buttons.append(b)

	var screen := PanelContainer.new()
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_theme_stylebox_override("panel", UITheme.panel_box(Color("#04120A"), Color(UITheme.SUCCESS, 0.28), UITheme.R_MD, 20, 18))
	page.add_child(screen)

	var screen_v := VBoxContainer.new()
	screen_v.add_theme_constant_override("separation", 10)
	screen.add_child(screen_v)

	_cctv_cam_title = Label.new()
	_cctv_cam_title.add_theme_font_override("font", UITheme.mono_font())
	UITheme.label_style(_cctv_cam_title, UITheme.FS_SM, UITheme.SUCCESS)
	screen_v.add_child(_cctv_cam_title)

	_cctv_label = Label.new()
	_cctv_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_cctv_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cctv_label.add_theme_font_override("font", UITheme.mono_font())
	UITheme.label_style(_cctv_label, UITheme.FS_MD, Color("#B7F7CE"))
	screen_v.add_child(_cctv_label)

	screen.add_child(UITheme.scanlines(0.10))
	return page

func _build_clues_page() -> Control:
	var page := VBoxContainer.new()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_clue_list = VBoxContainer.new()
	_clue_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clue_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_clue_list)
	return page

func _build_case_page() -> Control:
	var page := VBoxContainer.new()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_case_board = VBoxContainer.new()
	_case_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_case_board.add_theme_constant_override("separation", 12)
	scroll.add_child(_case_board)
	return page

func _stat_block(title: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE_2, UITheme.BORDER, UITheme.R_MD, 14, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	v.add_child(UITheme.tag(title, UITheme.TEXT_DIM))
	var val := Label.new()
	UITheme.label_style(val, UITheme.FS_LG, accent, true)
	v.add_child(val)
	p.set_meta("value", val)
	return p

# ---------------------------------------------------------------------------
# Navigation
# ---------------------------------------------------------------------------

func _show_page(key: String, animate: bool = true) -> void:
	_active_page = key
	for k in _pages.keys():
		var page: Control = _pages[k]
		page.visible = (k == key)
	for p in PAGES:
		if p["key"] == key:
			_page_title.text = p["title"]
			_page_subtitle.text = p["subtitle"]
			break
	for k in _nav_buttons.keys():
		_style_nav(_nav_buttons[k], k == key)
	if animate and _pages.has(key):
		UITheme.fade_in(_pages[key], 0.22)

func _style_nav(btn: Button, active: bool) -> void:
	var sb: StyleBoxFlat
	if active:
		sb = UITheme.panel_box(Color(UITheme.ACCENT, 0.10), Color(UITheme.ACCENT, 0.28), UITheme.R_MD, 12, 8)
		sb.border_width_left = 3
		sb.border_color = UITheme.ACCENT
	else:
		sb = UITheme.panel_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), UITheme.R_MD, 12, 8)
	btn.add_theme_stylebox_override("normal", sb)
	var hover := UITheme.panel_box(UITheme.SURFACE_2, UITheme.BORDER_SOFT, UITheme.R_MD, 12, 8)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", UITheme.ACCENT if active else UITheme.TEXT_MUTED)
	btn.add_theme_color_override("font_hover_color", UITheme.ACCENT if active else UITheme.TEXT)
	btn.add_theme_color_override("font_pressed_color", UITheme.ACCENT)

# ---------------------------------------------------------------------------
# Refresh
# ---------------------------------------------------------------------------

func refresh() -> void:
	if _billing_list == null:
		return
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	_status_label.text = "KONEKSI STABIL"
	_status_label.add_theme_color_override("font_color", UITheme.SUCCESS)
	var dot_sb := _status_dot.get_theme_stylebox("panel") as StyleBoxFlat
	if GameState.power_out:
		_status_label.text = "LISTRIK PADAM"
		_status_label.add_theme_color_override("font_color", UITheme.DANGER)
		dot_sb.bg_color = UITheme.DANGER
	elif GameState.router_broken:
		_status_label.text = "KONEKSI TERPUTUS"
		_status_label.add_theme_color_override("font_color", UITheme.DANGER)
		dot_sb.bg_color = UITheme.DANGER
	else:
		dot_sb.bg_color = UITheme.SUCCESS

	var clocks := ["23:10 WIB", "01:15 WIB", "02:40 WIB", "??:?? WIB", "23:45 WIB"]
	_clock_label.text = "%s · 14/10/2009" % clocks[clampi(GameState.current_night - 1, 0, 4)]

	_money_label.text = _rupiah(GameState.night_money)
	_target_label.text = "dari target %s" % _rupiah(GameState.target_money)
	(_kpi_money.get_meta("value") as Label).text = _rupiah(GameState.night_money)
	(_kpi_target.get_meta("value") as Label).text = _rupiah(GameState.target_money)
	(_kpi_customers.get_meta("value") as Label).text = "%d / %d" % [_billed_count(), GameState.customers.size()]

	var clues_count := GameState.collected_clues.size() + GameState.memory_fragments.size()
	for p in PAGES:
		if p["key"] == "clues":
			_nav_buttons["clues"].text = "%s   %s  (%d)" % [p["num"], p["title"], clues_count]

	_end_shift_btn.visible = GameState.shift_ready_to_end and GameState.current_night < 5
	_shift_hint.text = "Shift siap ditutup." if _end_shift_btn.visible else ""

	_refresh_billing()
	_refresh_mirc()
	_refresh_history()
	_refresh_clues()
	_refresh_case(cfg)
	_update_cctv_view()
	_style_cctv_buttons()

func _refresh_billing() -> void:
	for ch in _billing_list.get_children():
		ch.queue_free()
	for ch in _billing_alerts.get_children():
		ch.queue_free()

	if GameState.router_broken:
		_billing_alerts.add_child(_alert("KONEKSI PUTUS", "Jalan ke Router Server di pojok kiri belakang, lalu tekan [E] untuk restart.", UITheme.DANGER))
	if GameState.power_out:
		_billing_alerts.add_child(_alert("LISTRIK PADAM", "Nyalakan Panel MCB di dinding belakang sebelum memproses billing.", UITheme.DANGER))

	if GameState.customers.is_empty():
		_billing_list.add_child(_alert("TIDAK ADA PELANGGAN", "Semua PC pelanggan mati. PC 13 di pojok kanan belakang sudah tidak tersegel. Jalan ke sana dan tekan [E].", UITheme.ACCENT))
		return

	for c in GameState.customers:
		var prog: Dictionary = GameState.customer_progress.get(c["id"], {})
		var is_billed: bool = prog.get("billed", false)
		var is_repaired: bool = prog.get("repaired", true)

		var card := PanelContainer.new()
		var card_border := UITheme.SUCCESS if is_billed else UITheme.BORDER
		card.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE_2, card_border, UITheme.R_MD, 14, 10))
		_billing_list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var avatar := PanelContainer.new()
		avatar.custom_minimum_size = Vector2(42, 42)
		avatar.add_theme_stylebox_override("panel", UITheme.panel_box(
			Color(UITheme.ACCENT, 0.12), Color(UITheme.ACCENT, 0.3), 21, 0, 0))
		var av_lbl := Label.new()
		av_lbl.text = str(c["name"]).substr(0, 1).to_upper()
		av_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		av_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UITheme.label_style(av_lbl, UITheme.FS_LG, UITheme.ACCENT, true)
		avatar.add_child(av_lbl)
		row.add_child(avatar)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		var name_lbl := Label.new()
		name_lbl.text = str(c["name"])
		UITheme.label_style(name_lbl, UITheme.FS_MD, UITheme.TEXT, true)
		info.add_child(name_lbl)
		var meta := UITheme.mono_label("PC %02d  ·  TAGIHAN %s" % [int(c["pc"]), _rupiah(int(c["fee"]))], UITheme.FS_XS, UITheme.TEXT_MUTED)
		info.add_child(meta)

		var status_text := "LUNAS"
		var status_color := UITheme.SUCCESS
		if not is_billed and not is_repaired:
			status_text = "PC BERMASALAH"
			status_color = UITheme.AMBER
		elif not is_billed:
			status_text = "SIAP DITAGIH"
			status_color = UITheme.ACCENT
		info.add_child(UITheme.chip(status_text, status_color))

		var btn := Button.new()
		btn.text = "Lunas" if is_billed else "Proses Billing"
		btn.disabled = is_billed or not is_repaired or GameState.router_broken or GameState.power_out
		UITheme.button_variant(btn, UITheme.ButtonVariant.SECONDARY if is_billed else UITheme.ButtonVariant.PRIMARY)
		var cid: String = c["id"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			GameState.bill_customer(cid)
		)
		row.add_child(btn)

func _refresh_mirc() -> void:
	var txt := ""
	for m in GameState.mirc_messages:
		var sender := str(m["sender"])
		var col := "#22D3EE"
		if sender == "Operator_Kamu":
			col = "#F5B547"
		elif sender in ["Boss_Jaya", "SYSTEM"]:
			col = "#F45B69"
		elif sender == "PC_13":
			col = "#A78BFA"
		else:
			col = "#3DDC97"
		txt += "[color=%s]<%s>[/color]  %s\n" % [col, sender, str(m["text"])]
	_mirc_log.text = txt

	for ch in _mirc_replies_box.get_children():
		ch.queue_free()
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	var replies: Array = cfg.get("mirc_replies", [])
	for r in replies:
		var btn := Button.new()
		btn.text = "↳  " + str(r.get("label", r.get("text", "Balas")))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UITheme.button_variant(btn, UITheme.ButtonVariant.SECONDARY)
		btn.add_theme_font_size_override("font_size", UITheme.FS_SM)
		var msg := str(r.get("text", ""))
		var resp := str(r.get("response", ""))
		btn.pressed.connect(func() -> void: _send_mirc_reply(msg, resp))
		_mirc_replies_box.add_child(btn)

func _refresh_history() -> void:
	var txt := ""
	for c in GameState.customers:
		txt += "[color=#22D3EE][b]PC %02d[/b][/color]  [color=#9AA9BF]%s[/color]\n" % [int(c["pc"]), str(c["name"])]
		for h in c.get("history", []):
			txt += "  [color=#62718A]›[/color]  %s\n" % str(h)
		txt += "\n"
	if txt == "":
		txt = "[color=#9AA9BF]Tidak ada log browser malam ini.\nHanya satu file aktif di PC 13:[/color] [color=#F45B69]REC_2009_MELATI.avi[/color]"
	_history_log.text = txt

func _refresh_clues() -> void:
	for ch in _clue_list.get_children():
		ch.queue_free()

	if GameState.collected_clues.is_empty() and GameState.memory_fragments.is_empty():
		_clue_list.add_child(_alert("BELUM ADA BUKTI", "Periksa History Browser, mIRC, dan benda-benda mencurigakan di warnet.", UITheme.TEXT_DIM))
		return

	for cl in GameState.collected_clues:
		_clue_list.add_child(_clue_card("BUKTI BILLING", str(cl), UITheme.AMBER))
	for f in GameState.memory_fragments:
		_clue_list.add_child(_clue_card(
			"FRAGMEN · MALAM %d" % int(f.get("night", 1)),
			"%s\n\n%s" % [str(f.get("title", "")), str(f.get("text", ""))],
			UITheme.ACCENT
		))

func _refresh_case(cfg: Dictionary) -> void:
	for ch in _case_board.get_children():
		ch.queue_free()

	var theory := PanelContainer.new()
	theory.add_theme_stylebox_override("panel", UITheme.panel_box(Color(UITheme.AMBER, 0.08), Color(UITheme.AMBER, 0.35), UITheme.R_MD, 16, 12))
	_case_board.add_child(theory)
	var tv := VBoxContainer.new()
	theory.add_child(tv)
	tv.add_child(UITheme.tag("TEORI DI PAPAN", UITheme.AMBER))
	var theory_lbl := Label.new()
	theory_lbl.text = str(cfg.get("case_theory", "Belum ada teori."))
	theory_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(theory_lbl, UITheme.FS_MD, UITheme.TEXT)
	tv.add_child(theory_lbl)

	var facts_head := HBoxContainer.new()
	_case_board.add_child(facts_head)
	facts_head.add_child(UITheme.tag("FAKTA TERKUMPUL", UITheme.TEXT_DIM))
	facts_head.add_child(UITheme.spacer(true))
	facts_head.add_child(UITheme.mono_label(
		"%d bukti · %d fragmen" % [GameState.collected_clues.size(), GameState.memory_fragments.size()],
		UITheme.FS_XS, UITheme.TEXT_DIM))

	if GameState.collected_clues.is_empty() and GameState.memory_fragments.is_empty():
		_case_board.add_child(_alert("PAPAN MASIH KOSONG", "Kumpulkan bukti dari billing dan fragmen memori di warnet.", UITheme.TEXT_DIM))
	else:
		for cl in GameState.collected_clues:
			_case_board.add_child(_clue_card("BUKTI", str(cl), UITheme.AMBER))
		for f in GameState.memory_fragments:
			_case_board.add_child(_clue_card(str(f.get("title", "")), str(f.get("text", "")), UITheme.ACCENT))

	var thread := PanelContainer.new()
	thread.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE_2, UITheme.BORDER, UITheme.R_MD, 16, 12))
	_case_board.add_child(thread)
	var thv := VBoxContainer.new()
	thv.add_theme_constant_override("separation", 6)
	thread.add_child(thv)
	thv.add_child(UITheme.tag("BENANG MERAH", UITheme.VIOLET))
	var lines := _thread_lines()
	for line in lines:
		var l := Label.new()
		l.text = "•  " + line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		UITheme.label_style(l, UITheme.FS_SM, UITheme.TEXT_MUTED)
		thv.add_child(l)

func _thread_lines() -> Array[String]:
	var lines: Array[String] = []
	var n := GameState.current_night
	if n <= 2:
		lines.append("Semua gangguan mengarah ke PC 13 yang tersegel.")
		lines.append("Pelanggan aneh datang hanya saat hujan.")
	elif n == 3:
		lines.append("Listrik padam tepat saat PC 13 mulai menyala sendiri.")
		lines.append("Chat 'dokter jaga' muncul di jaringan warnet yang tertutup.")
	elif n == 4:
		lines.append("Ruang ICU 304 muncul di tiga sumber berbeda.")
		lines.append("Gelang pasien berukuran pas di tanganmu.")
	else:
		lines.append("PC 13 menyimpan rekaman Jl. Melati 14/10/2009.")
		lines.append("Keluarga korban menunggu di dunia nyata.")
	return lines

# ---------------------------------------------------------------------------
# Helpers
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

func _billed_count() -> int:
	var n := 0
	for c in GameState.customers:
		if GameState.customer_progress.get(c["id"], {}).get("billed", false):
			n += 1
	return n

func _alert(title: String, text: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel_box(Color(accent, 0.08), Color(accent, 0.30), UITheme.R_MD, 14, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var mark := Label.new()
	mark.text = "!"
	UITheme.label_style(mark, UITheme.FS_LG, accent, true)
	h.add_child(mark)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var t := UITheme.mono_label(title, UITheme.FS_XS, accent)
	v.add_child(t)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(l, UITheme.FS_SM, UITheme.TEXT_MUTED)
	v.add_child(l)
	return p

func _clue_card(title: String, text: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UITheme.panel_box(UITheme.SURFACE_2, UITheme.BORDER, UITheme.R_MD, 16, 12)
	sb.border_width_left = 3
	sb.border_color = Color(accent, 0.7)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(UITheme.tag(title, accent))
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.label_style(l, UITheme.FS_SM, UITheme.TEXT)
	v.add_child(l)
	return p

func _style_cctv_buttons() -> void:
	for i in range(_cctv_buttons.size()):
		var b := _cctv_buttons[i]
		UITheme.button_variant(b, UITheme.ButtonVariant.PRIMARY if i == _cctv_cam_idx else UITheme.ButtonVariant.SECONDARY)

# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------

func open() -> void:
	refresh()
	visible = true
	AudioManager.play_sfx("click")
	_window.modulate.a = 0.0
	_window.scale = Vector2(0.988, 0.988)
	await get_tree().process_frame
	_window.pivot_offset = _window.size * 0.5
	var t := create_tween().set_parallel(true)
	t.tween_property(_window, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_window, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_close() -> void:
	AudioManager.play_sfx("click")
	var t := create_tween()
	t.tween_property(_window, "modulate:a", 0.0, 0.12)
	t.tween_callback(func() -> void:
		visible = false
		_window.modulate.a = 1.0
		emit_signal("closed")
	)

func _on_end_shift() -> void:
	AudioManager.play_sfx("door_bell")
	var t := create_tween()
	t.tween_property(_window, "modulate:a", 0.0, 0.14)
	t.tween_callback(func() -> void:
		visible = false
		_window.modulate.a = 1.0
		emit_signal("closed")
		GameState.advance_to_next_night()
	)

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

func _update_cctv_view() -> void:
	if _cctv_cam_title == null:
		return
	var titles := [
		"● REC [CAM 01 - MEJA OPERATOR] - 14/10/2009",
		"● REC [CAM 02 - LORONG BILIK PC 01-07] - 14/10/2009",
		"● REC [CAM 03 - POJOK BELAKANG / PC 13] - 14/10/2009",
	]
	_cctv_cam_title.text = titles[_cctv_cam_idx]
	if _cctv_cam_idx == 2:
		_cctv_label.text = GameState.cctv_note
	elif _cctv_cam_idx == 0:
		_cctv_label.text = "Kamera mengarah ke kursi operator.\nKadang terlihat bayangan berdiri tepat di belakang kursimu saat lampu berkedip."
	else:
		_cctv_label.text = "Lorong bilik warnet tampak remang.\nTerlihat %d pelanggan aktif sedang menghadap layar CRT." % GameState.customers.size()
