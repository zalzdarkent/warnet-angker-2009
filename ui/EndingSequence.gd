class_name EndingSequence
extends Control

signal return_to_menu

const TWIST_STEPS := [
	"[b][PC 13 MENYALA - MEMUTAR REC_2009_MELATI.avi][/b]\n\nLayar CRT berkedip keras. Tidak ada game Point Blank, tidak ada mIRC.\nYang muncul adalah rekaman dashcam mobil sedan hitam di tengah hujan deras, 14 Oktober 2009, pukul 23:45 WIB.",
	"[b][REKAMAN DASHCAM][/b]\n\nKamu melihat seorang anak kecil berlari mengejar bola ke tengah Jl. Melati.\nKamu membanting stir sekuat tenaga ke kanan untuk menghindarinya...\nMobilmu menabrak pembatas jalan. Suara benturan keras. Layar menjadi gelap.",
	"[color=#800000][b][SUARA MONITOR ICU - BEEP... BEEP...][/b][/color]\n\nSuara warnet perlahan menghilang, digantikan bunyi mesin detak jantung.\n\nTernyata, sejak awal warnet ini BUKAN tempat kerja yang berhantu.\nIni adalah ruang simulasi memori di bawah sadarmu untuk melarikan diri dari rasa bersalah.",
	"[color=#006000][b][KEBENARAN TERUNGKAP][/b][/color]\n\n- Rizky bukan anak bolos: dia saksi mata di trotoar malam itu.\n- Ibu Wati & Pak Hendra bukan pelanggan aneh: mereka keluarga korban yang sudah memaafkanmu dan rutin menjengukmu di Ruang ICU 304.\n- Aldi adalah temanmu yang menungguimu sadar selama bertahun-tahun.\n\nSemua gangguan 'hantu' selama 4 malam terakhir adalah panggilan mereka dari dunia nyata agar kamu mau bangun dari koma.",
]

var _story_lbl: RichTextLabel
var _next_btn: Button
var _choice_box: HBoxContainer
var _step: int = 0
var _status: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#004040")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 110)
	margin.add_theme_constant_override("margin_right", 110)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 54)
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("REC_2009_MELATI.avi - Windows Media Player")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(func() -> void:
		emit_signal("return_to_menu")
	)

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 6)
	menu_margin.add_theme_constant_override("margin_top", 4)
	menu_margin.add_theme_constant_override("margin_bottom", 2)
	root.add_child(menu_margin)
	menu_margin.add_child(UITheme.menubar())

	var body := MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("margin_left", 8)
	body.add_theme_constant_override("margin_right", 8)
	body.add_theme_constant_override("margin_bottom", 6)
	root.add_child(body)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	body.add_child(col)

	var screen := PanelContainer.new()
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_theme_stylebox_override("panel", UITheme.flat_box(Color("#000000"), 10, 8))
	col.add_child(screen)

	_story_lbl = RichTextLabel.new()
	_story_lbl.bbcode_enabled = true
	_story_lbl.add_theme_font_override("normal_font", UITheme.mono_font())
	_story_lbl.add_theme_font_size_override("normal_font_size", UITheme.FS_MD)
	_story_lbl.add_theme_color_override("default_color", Color("#D8D8D8"))
	screen.add_child(_story_lbl)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	col.add_child(foot)

	_next_btn = Button.new()
	_next_btn.text = "Lanjut >"
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.custom_minimum_size = Vector2(150, 28)
	UITheme.style_button(_next_btn, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.NAVY)
	_next_btn.pressed.connect(_on_next)
	foot.add_child(_next_btn)

	_choice_box = HBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 8)
	_choice_box.visible = false
	foot.add_child(_choice_box)

	var btn_wake := Button.new()
	btn_wake.text = "Cabut Steker & Bangun (True Ending)"
	btn_wake.focus_mode = Control.FOCUS_NONE
	btn_wake.custom_minimum_size = Vector2(250, 28)
	UITheme.style_button(btn_wake, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.SUCCESS)
	btn_wake.pressed.connect(func() -> void: _show_ending(true))
	_choice_box.add_child(btn_wake)

	var btn_stay := Button.new()
	btn_stay.text = "Tetap di 2009 (Bad Ending)"
	btn_stay.focus_mode = Control.FOCUS_NONE
	btn_stay.custom_minimum_size = Vector2(220, 28)
	UITheme.style_button(btn_stay, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.DANGER)
	btn_stay.pressed.connect(func() -> void: _show_ending(false))
	_choice_box.add_child(btn_stay)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 2)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 4)
	status_margin.add_theme_constant_override("margin_right", 4)
	status_margin.add_theme_constant_override("margin_bottom", 4)
	root.add_child(status_margin)
	status_margin.add_child(status)
	_status = UITheme.status_segment("Langkah 1 / 4", true)
	status.add_child(_status)
	status.add_child(UITheme.status_segment("00:00:00"))

func start() -> void:
	_step = 0
	_choice_box.visible = false
	_next_btn.visible = true
	_next_btn.text = "Lanjut >"
	_story_lbl.text = TWIST_STEPS[0]
	UITheme.set_status(_status, "Langkah 1 / %d" % TWIST_STEPS.size())
	visible = true
	AudioManager.play_sfx("horror")

func _on_next() -> void:
	AudioManager.play_sfx("heart_beep")
	_step += 1
	if _step < TWIST_STEPS.size():
		_story_lbl.text = TWIST_STEPS[_step]
		UITheme.set_status(_status, "Langkah %d / %d" % [_step + 1, TWIST_STEPS.size()])
		if _step == TWIST_STEPS.size() - 1:
			_next_btn.visible = false
			_choice_box.visible = true
	else:
		emit_signal("return_to_menu")

func _show_ending(wake_up: bool) -> void:
	AudioManager.play_sfx("heart_beep" if wake_up else "power_down")
	_choice_box.visible = false
	_next_btn.visible = true
	_next_btn.text = "Kembali ke Menu Utama"
	if wake_up:
		_story_lbl.text = "[color=#66FF99][b][TRUE ENDING: SELAMAT PAGI][/b][/color]\n\nKamu mencabut kabel power utama warnet.\nLayar-layar CRT padam satu per satu, digantikan cahaya putih matahari pagi yang masuk lewat jendela ruang perawatan.\n\nKamu membuka mata. Di samping tempat tidur, Ibu menggenggam tanganmu sambil menangis lega.\n\n\"Selamat datang kembali, Nak.\"\n\n[color=#808080][TAMAT - Terima kasih telah bermain Warnet Angker 2009: Shift Malam][/color]"
	else:
		_story_lbl.text = "[color=#FF6666][b][BAD ENDING: OPERATOR ABADI][/b][/color]\n\nKamu menutup file rekaman dan kembali menempelkan segel kuning di PC 13.\nLampu neon warnet menyala kembali. Jam di PC Operator berputar mundur ke tanggal 14 Oktober 2009.\n\nBel pintu berbunyi. Pelanggan baru masuk.\n\"Bang, paket malam 3 jam ya...\"\n\n[color=#808080][TAMAT - Kamu memilih tinggal di tahun 2009 selamanya][/color]"
	UITheme.set_status(_status, "Selesai")
