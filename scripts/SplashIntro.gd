extends Control

@onready var card: PanelContainer = $CenterCard
@onready var tag_lbl: Label = $CenterCard/VBox/TagLabel
@onready var title_lbl: Label = $CenterCard/VBox/TitleLabel
@onready var body_lbl: Label = $CenterCard/VBox/BodyLabel
@onready var hint_lbl: Label = $BottomHint
@onready var next_btn: Button = $CenterCard/VBox/ActionRow/NextButton
@onready var skip_btn: Button = $CenterCard/VBox/ActionRow/SkipButton

var _slide_idx: int = 0
var _transitioning: bool = false
var _auto_timer: float = 0.0

const SLIDES := [
	{
		"tag": "ARSIP 2009  •  STYLIZED 3D HORROR POV",
		"title": "WARNET ANGKER 2009: SHIFT MALAM",
		"body": "Sebuah kisah misteri psikologis interaktif.\nGunakan headphone untuk pengalaman audio terbaik.",
		"accent": Color("#38BDF8"),
		"duration": 4.0,
		"btn": "Lanjut >>",
	},
	{
		"tag": "PERINGATAN KONTEN & FOTOSENSITIVITAS",
		"title": "PERHATIAN SEBELUM BERMAIN",
		"body": "Game ini mengandung efek lampu neon berkedip (flicker), efek layar CRT retro,\nsuara kejut mendadak, serta tema kecelakaan lalu lintas dan trauma psikologis.\n\nProgres permainan Anda akan disimpan secara otomatis setiap malam.",
		"accent": Color("#FBBF24"),
		"duration": 7.0,
		"btn": "Saya Mengerti >>",
	},
	{
		"tag": "PROLOG  •  14 OKTOBER 2009, 23:00 WIB",
		"title": "MALAM YANG HILANG DI JL. MELATI",
		"body": "Hujan deras mengguyur jalanan sepi di luar jendela.\nKamu tersadar di balik meja kasir Warnet Jaya Net dengan kepala berdenyut,\ntanpa ingat jelas sejak kapan kamu mulai bekerja shift malam di sini.\n\nDi pojok ruangan, PC Nomor 13 disegel lakban kuning dengan pesan:\n\"RUSAK — JANGAN PERNAH DINYALAKAN.\"",
		"accent": Color("#F87171"),
		"duration": 9.0,
		"btn": "Masuk ke Menu Utama >>",
	},
]

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	card.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0A0F17", 0.94), Color("#233247"), 12, 36, 30, 2))
	UITheme.style_button(next_btn, Color("#1D4ED8"), Color("#2563EB"), Color("#1E40AF"), Color.WHITE, 8, 18, 10)
	UITheme.style_button(skip_btn, Color("#1E293B"), Color("#334155"), Color("#0F172A"), Color("#94A3B8"), 8, 14, 10)
	_show_slide(0)

func _process(delta: float) -> void:
	if _transitioning:
		return
	_auto_timer -= delta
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
	hint_lbl.text = "Halaman %d / %d  ·  Tekan [SPACE] / [ENTER] atau klik tombol untuk lanjut" % [idx + 1, SLIDES.size()]
	_auto_timer = float(s["duration"])

	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _advance_slide() -> void:
	if _transitioning:
		return
	AudioManager.play_sfx("click")
	if _slide_idx + 1 >= SLIDES.size():
		_go_to_menu()
		return

	_transitioning = true
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 0.0, 0.25)
	tw.finished.connect(func():
		_transitioning = false
		_show_slide(_slide_idx + 1)
	)

func _go_to_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.finished.connect(func():
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)

func _on_next_pressed() -> void:
	_advance_slide()

func _on_skip_pressed() -> void:
	AudioManager.play_sfx("click")
	_go_to_menu()
