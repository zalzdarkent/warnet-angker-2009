class_name EndingSequence
extends Control

signal return_to_menu

var _story_lbl: RichTextLabel
var _next_btn: Button
var _choice_box: HBoxContainer
var _step: int = 0

const TWIST_STEPS := [
	"[color=#38BDF8][b][PC 13 MENYALA — MEMUTAR REC_2009_MELATI.avi][/b][/color]\n\nLayar CRT berkedip keras. Tidak ada game Point Blank, tidak ada mIRC.\nYang muncul adalah rekaman dashcam mobil sedan hitam di tengah hujan deras, 14 Oktober 2009, pukul 23:45 WIB.",
	"[color=#FBBF24][b][REKAMAN DASHCAM][/b][/color]\n\nKamu melihat seorang anak kecil berlari mengejar bola ke tengah Jl. Melati.\nKamu membanting stir sekuat tenaga ke kanan untuk menghindarinya...\nMobilmu menabrak pembatas jalan. Suara benturan keras. Layar menjadi gelap.",
	"[color=#F87171][b][SUARA MONITOR ICU — BEEP... BEEP...][/b][/color]\n\nSuara warnet perlahan menghilang, digantikan bunyi mesin detak jantung.\n\nTernyata, sejak awal warnet ini BUKAN tempat kerja yang berhantu.\nIni adalah ruang simulasi memori di bawah sadarmu untuk melarikan diri dari rasa bersalah.",
	"[color=#A7F3D0][b][KEBENARAN TERUNGKAP][/b][/color]\n\n• Rizky bukan anak bolos — dia saksi mata di trotoar malam itu.\n• Ibu Wati & Pak Hendra bukan pelanggan aneh — mereka keluarga korban yang sudah memaafkanmu dan rutin menjengukmu di Ruang ICU 304.\n• Aldi adalah temanmu yang menungguimu sadar selama bertahun-tahun.\n\nSemua gangguan 'hantu' selama 4 malam terakhir adalah panggilan mereka dari dunia nyata agar kamu mau bangun dari koma."
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 120
	panel.offset_top = 72
	panel.offset_right = -120
	panel.offset_bottom = -72
	panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0B0F17"), Color("#334155"), 12, 28, 24, 2))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	_story_lbl = RichTextLabel.new()
	_story_lbl.bbcode_enabled = true
	_story_lbl.add_theme_font_size_override("normal_font_size", 19)
	_story_lbl.add_theme_color_override("default_color", Color("#E2E8F0"))
	_story_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_story_lbl)

	_next_btn = Button.new()
	_next_btn.text = "Lanjutkan Rekaman >>"
	_next_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(_next_btn, Color("#1D4ED8"), Color("#2563EB"), Color("#1E40AF"), Color.WHITE, 8, 18, 12)
	_next_btn.pressed.connect(_on_next)
	vbox.add_child(_next_btn)

	_choice_box = HBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 16)
	_choice_box.visible = false
	vbox.add_child(_choice_box)

	var btn_wake := Button.new()
	btn_wake.text = "Cabut Steker Warnet & Bangun dari Koma\n(True Ending)"
	btn_wake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_wake.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(btn_wake, Color("#15803D"), Color("#16A34A"), Color("#166534"), Color.WHITE, 8, 16, 14)
	btn_wake.pressed.connect(func(): _show_ending(true))
	_choice_box.add_child(btn_wake)

	var btn_stay := Button.new()
	btn_stay.text = "Matikan PC 13 & Tetap di Tahun 2009\n(Bad Ending)"
	btn_stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_stay.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(btn_stay, Color("#991B1B"), Color("#DC2626"), Color("#7F1D1D"), Color.WHITE, 8, 16, 14)
	btn_stay.pressed.connect(func(): _show_ending(false))
	_choice_box.add_child(btn_stay)

func start() -> void:
	_step = 0
	_choice_box.visible = false
	_next_btn.visible = true
	_next_btn.text = "Lanjutkan Rekaman >>"
	_story_lbl.text = TWIST_STEPS[0]
	visible = true
	AudioManager.play_sfx("horror")

func _on_next() -> void:
	AudioManager.play_sfx("heart_beep")
	_step += 1
	if _step < TWIST_STEPS.size():
		_story_lbl.text = TWIST_STEPS[_step]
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
	_step = 99
	if wake_up:
		_story_lbl.text = "[color=#4ADE80][b][TRUE ENDING: SELAMAT PAGI][/b][/color]\n\nKamu mencabut kabel power utama warnet.\nLayar-layar CRT padam satu per satu, digantikan cahaya putih matahari pagi yang masuk lewat jendela ruang perawatan.\n\nKamu membuka mata. Di samping tempat tidur, Ibu menggenggam tanganmu sambil menangis lega.\n\n\"Selamat datang kembali, Nak.\"\n\n[color=#94A3B8][TAMAT — Terima kasih telah bermain Warnet Angker 2009: Shift Malam][/color]"
	else:
		_story_lbl.text = "[color=#F87171][b][BAD ENDING: OPERATOR ABADI][/b][/color]\n\nKamu menutup file rekaman dan kembali menempelkan segel kuning di PC 13.\nLampu neon warnet menyala kembali. Jam di PC Operator berputar mundur ke tanggal 14 Oktober 2009.\n\nBel pintu berbunyi. Pelanggan baru masuk.\n\"Bang, paket malam 3 jam ya...\"\n\n[color=#94A3B8][TAMAT — Kamu memilih tinggal di tahun 2009 selamanya][/color]"
