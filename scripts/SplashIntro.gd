extends Control

@onready var card: PanelContainer = $CenterCard
@onready var step_row: HBoxContainer = $CenterCard/VBox/StepRow
@onready var tag_lbl: Label = $CenterCard/VBox/TagLabel
@onready var title_lbl: Label = $CenterCard/VBox/TitleLabel
@onready var body_lbl: Label = $CenterCard/VBox/BodyLabel
@onready var auto_bar: ProgressBar = $CenterCard/VBox/AutoBar
@onready var hint_lbl: Label = $BottomHint
@onready var next_btn: Button = $CenterCard/VBox/ActionRow/NextButton
@onready var skip_btn: Button = $CenterCard/VBox/ActionRow/SkipButton

var _slide_idx: int = 0
var _transitioning: bool = false
var _auto_timer: float = 0.0
var _auto_total: float = 1.0

const SLIDES := [
	{
		"tag": "ARSIP 2009  •  STYLIZED 3D HORROR POV",
		"title": "WARNET ANGKER 2009: SHIFT MALAM",
		"body": "Sebuah kisah misteri psikologis interaktif.\nGunakan headphone untuk pengalaman audio terbaik.",
		"accent": Color("#B3322B"),
		"duration": 4.0,
		"btn": "Lanjut  →",
	},
	{
		"tag": "PERINGATAN KONTEN & FOTOSENSITIVITAS",
		"title": "PERHATIAN SEBELUM BERMAIN",
		"body": "Game ini mengandung efek lampu neon berkedip (flicker), efek layar CRT retro,\nsuara kejut mendadak, serta tema kecelakaan lalu lintas dan trauma psikologis.\n\nProgres permainan Anda akan disimpan secara otomatis setiap malam.",
		"accent": Color("#C9923A"),
		"duration": 7.0,
		"btn": "Saya Mengerti  →",
	},
	{
		"tag": "PROLOG  •  14 OKTOBER 2009, 23:00 WIB",
		"title": "MALAM YANG HILANG DI JL. MELATI",
		"body": "Hujan deras mengguyur jalanan sepi di luar jendela.\nKamu tersadar di balik meja kasir Warnet Jaya Net dengan kepala berdenyut,\ntanpa ingat jelas sejak kapan kamu mulai bekerja shift malam di sini.\n\nDi pojok ruangan, PC Nomor 13 disegel lakban kuning dengan pesan:\n\"RUSAK - JANGAN PERNAH DINYALAKAN.\"",
		"accent": Color("#C0392B"),
		"duration": 9.0,
		"btn": "Masuk ke Menu Utama  →",
	},
]

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	UITheme.horror_backdrop(self, $Grid, $Glow)
	title_lbl.add_theme_font_override("font", UITheme.display_font())
	body_lbl.add_theme_font_override("font", UITheme.display_font())

	card.add_theme_stylebox_override("panel", UITheme.panel_box(
		Color(UITheme.SURFACE, 0.94), UITheme.BORDER, UITheme.R_LG, 34, 28))
	UITheme.button_variant(next_btn, UITheme.ButtonVariant.PRIMARY)
	UITheme.button_variant(skip_btn, UITheme.ButtonVariant.GHOST)

	auto_bar.add_theme_stylebox_override("background", UITheme.panel_box(UITheme.SURFACE_3, UITheme.BORDER_SOFT, 2, 0, 2))
	auto_bar.add_theme_stylebox_override("fill", UITheme.panel_box(UITheme.ACCENT, UITheme.ACCENT, 2, 0, 2))

	_show_slide(0)

func _process(delta: float) -> void:
	if _transitioning:
		return
	_auto_timer -= delta
	auto_bar.value = clampf(_auto_timer / _auto_total * 100.0, 0.0, 100.0)
	if _auto_timer <= 0.0:
		_advance_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE):
		_advance_slide()

func _show_slide(idx: int) -> void:
	_slide_idx = idx
	var s: Dictionary = SLIDES[idx]
	tag_lbl.text = s["tag"]
	tag_lbl.add_theme_color_override("font_color", s["accent"])
	title_lbl.text = s["title"]
	body_lbl.text = s["body"]
	next_btn.text = s["btn"]
	hint_lbl.text = "Halaman %d / %d  ·  [SPACE]/[ENTER] atau klik tombol untuk lanjut" % [idx + 1, SLIDES.size()]
	_auto_timer = float(s["duration"])
	_auto_total = maxf(_auto_timer, 0.001)
	_rebuild_steps(s["accent"])

	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _rebuild_steps(accent: Color) -> void:
	for c in step_row.get_children():
		c.queue_free()
	for i in range(SLIDES.size()):
		var d := PanelContainer.new()
		var active := i == _slide_idx
		var col: Color = accent if active else UITheme.BORDER
		var sb := UITheme.panel_box(Color(col, 0.9), col, 3, 0, 0)
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		d.add_theme_stylebox_override("panel", sb)
		d.custom_minimum_size = Vector2(26 if active else 8, 6)
		step_row.add_child(d)

func _advance_slide() -> void:
	if _transitioning:
		return
	AudioManager.play_sfx("click")
	if _slide_idx + 1 >= SLIDES.size():
		_go_to_menu()
		return

	_transitioning = true
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 0.0, 0.22)
	tw.finished.connect(func() -> void:
		_transitioning = false
		_show_slide(_slide_idx + 1)
	)

func _go_to_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.finished.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)

func _on_next_pressed() -> void:
	_advance_slide()

func _on_skip_pressed() -> void:
	AudioManager.play_sfx("click")
	_go_to_menu()
