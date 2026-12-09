extends Control

var _title_lbl: Label
var _tag_lbl: Label
var _body_lbl: RichTextLabel
var _next_btn: Button
var _skip_btn: Button
var _status: PanelContainer
var _slide_idx: int = 0
var _transitioning: bool = false

const SLIDES := [
	{
		"tag": "ARSIP 2009  ·  STYLIZED 3D HORROR POV",
		"title": "WARNET ANGKER 2009: SHIFT MALAM",
		"body": "Sebuah kisah misteri psikologis interaktif.\n\nGunakan headphone untuk pengalaman audio terbaik.",
		"btn": "Lanjut >",
	},
	{
		"tag": "PERINGATAN KONTEN & FOTOSENSITIVITAS",
		"title": "PERHATIAN SEBELUM BERMAIN",
		"body": "Game ini mengandung efek lampu neon berkedip, efek layar CRT retro, suara kejut mendadak, serta tema kecelakaan lalu lintas dan trauma psikologis.\n\nProgres permainan disimpan otomatis setiap malam.",
		"btn": "Saya Mengerti >",
	},
	{
		"tag": "PROLOG  ·  14 OKTOBER 2009, 23:00 WIB",
		"title": "MALAM YANG HILANG DI JL. MELATI",
		"body": "Hujan deras mengguyur jalanan sepi di luar jendela.\n\nKamu tersadar di balik meja kasir Warnet Jaya Net dengan kepala berdenyut, tanpa ingat jelas sejak kapan kamu mulai bekerja shift malam di sini.\n\nDi pojok ruangan, PC Nomor 13 disegel lakban kuning dengan pesan:\n\"RUSAK - JANGAN PERNAH DINYALAKAN.\"",
		"btn": "Masuk ke Menu Utama >",
	},
]

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build_ui()
	_show_slide(0)

func _build_ui() -> void:
	var desktop := ColorRect.new()
	desktop.color = UITheme.DESKTOP
	desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desktop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 150)
	margin.add_theme_constant_override("margin_right", 150)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 56)
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("README.TXT - Notepad")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_go_to_menu)

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 6)
	menu_margin.add_theme_constant_override("margin_top", 4)
	menu_margin.add_theme_constant_override("margin_bottom", 2)
	root.add_child(menu_margin)
	menu_margin.add_child(UITheme.menubar())

	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 6)
	body_margin.add_theme_constant_override("margin_right", 6)
	body_margin.add_theme_constant_override("margin_top", 2)
	body_margin.add_theme_constant_override("margin_bottom", 6)
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body_margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)
	body_margin.add_child(page)

	_tag_lbl = Label.new()
	UITheme.label_style(_tag_lbl, UITheme.FS_XS, UITheme.TEXT_DIM, true)
	page.add_child(_tag_lbl)

	_title_lbl = Label.new()
	UITheme.label_style(_title_lbl, UITheme.FS_XL, UITheme.BLACK, true)
	page.add_child(_title_lbl)

	var field := PanelContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", UITheme.field_box(10, 8))
	page.add_child(field)

	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = false
	_body_lbl.add_theme_font_override("normal_font", UITheme.mono_font())
	_body_lbl.add_theme_font_size_override("normal_font_size", UITheme.FS_MD)
	_body_lbl.add_theme_color_override("default_color", UITheme.BLACK)
	_body_lbl.scroll_following = false
	field.add_child(_body_lbl)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	actions.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(actions)

	_skip_btn = Button.new()
	_skip_btn.text = "Lewati"
	_skip_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(_skip_btn)
	_skip_btn.pressed.connect(_on_skip_pressed)
	actions.add_child(_skip_btn)

	_next_btn = Button.new()
	_next_btn.text = "Lanjut >"
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.custom_minimum_size.x = 150
	UITheme.style_button(_next_btn, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.NAVY)
	_next_btn.pressed.connect(_on_next_pressed)
	actions.add_child(_next_btn)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 2)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 4)
	status_margin.add_theme_constant_override("margin_right", 4)
	status_margin.add_theme_constant_override("margin_bottom", 4)
	root.add_child(status_margin)
	status_margin.add_child(status)
	_status = UITheme.status_segment("Halaman 1 / 3", true)
	status.add_child(_status)
	status.add_child(UITheme.status_segment("[SPACE] lanjut"))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_advance()

func _show_slide(idx: int) -> void:
	_slide_idx = idx
	var s: Dictionary = SLIDES[idx]
	_tag_lbl.text = s["tag"]
	_title_lbl.text = s["title"]
	_body_lbl.text = s["body"]
	_next_btn.text = s["btn"]
	UITheme.set_status(_status, "Halaman %d / %d" % [idx + 1, SLIDES.size()])

func _advance() -> void:
	if _transitioning:
		return
	AudioManager.play_sfx("click")
	if _slide_idx + 1 >= SLIDES.size():
		_go_to_menu()
	else:
		_show_slide(_slide_idx + 1)

func _go_to_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_next_pressed() -> void:
	_advance()

func _on_skip_pressed() -> void:
	AudioManager.play_sfx("click")
	_go_to_menu()
