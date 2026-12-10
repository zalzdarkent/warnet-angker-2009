class_name EndingSequence
extends Control

signal return_to_menu

const TWIST_STEPS := [
	"[color=#22D3EE][b][PC 13 MENYALA - MEMUTAR REC_2009_MELATI.avi][/b][/color]\n\nLayar CRT berkedip keras. Tidak ada game Point Blank, tidak ada mIRC.\nYang muncul adalah rekaman dashcam mobil sedan hitam di tengah hujan deras, 14 Oktober 2009, pukul 23:45 WIB.",
	"[color=#F5B547][b][REKAMAN DASHCAM][/b][/color]\n\nKamu melihat seorang anak kecil berlari mengejar bola ke tengah Jl. Melati.\nKamu membanting stir sekuat tenaga ke kanan untuk menghindarinya...\nMobilmu menabrak pembatas jalan. Suara benturan keras. Layar menjadi gelap.",
	"[color=#F45B69][b][SUARA MONITOR ICU - BEEP... BEEP...][/b][/color]\n\nSuara warnet perlahan menghilang, digantikan bunyi mesin detak jantung.\n\nTernyata, sejak awal warnet ini BUKAN tempat kerja yang berhantu.\nIni adalah ruang simulasi memori di bawah sadarmu untuk melarikan diri dari rasa bersalah.",
	"[color=#3DDC97][b][KEBENARAN TERUNGKAP][/b][/color]\n\n• Rizky bukan anak bolos - dia saksi mata di trotoar malam itu.\n• Ibu Wati & Pak Hendra bukan pelanggan aneh - mereka keluarga korban yang sudah memaafkanmu dan rutin menjengukmu di Ruang ICU 304.\n• Aldi adalah temanmu yang menungguimu sadar selama bertahun-tahun.\n\nSemua gangguan 'hantu' selama 4 malam terakhir adalah panggilan mereka dari dunia nyata agar kamu mau bangun dari koma.",
]

var _story_lbl: RichTextLabel
var _next_btn: Button
var _choice_box: HBoxContainer
var _step: int = 0
var _dots: HBoxContainer
var _rec_dot: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.012, 0.985)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var soot := TextureRect.new()
	soot.texture = UITheme.soot_texture()
	soot.stretch_mode = TextureRect.STRETCH_TILE
	soot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	soot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(soot)
	var vig := TextureRect.new()
	vig.texture = UITheme.vignette_texture()
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vig)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 130)
	margin.add_theme_constant_override("margin_right", 130)
	margin.add_theme_constant_override("margin_top", 64)
	margin.add_theme_constant_override("margin_bottom", 56)
	add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_XL, 34, 28))
	margin.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_rec_dot = PanelContainer.new()
	var rsb := UITheme.panel_box(UITheme.DANGER, UITheme.DANGER, 5, 0, 0)
	rsb.content_margin_left = 0
	rsb.content_margin_right = 0
	rsb.content_margin_top = 0
	rsb.content_margin_bottom = 0
	_rec_dot.add_theme_stylebox_override("panel", rsb)
	_rec_dot.custom_minimum_size = Vector2(10, 10)
	head.add_child(_rec_dot)
	head.add_child(UITheme.tag("REC  ·  ARSIP MEMORI 2009", UITheme.DANGER))
	head.add_child(UITheme.spacer(true))
	head.add_child(UITheme.mono_label("RUANG ICU 304", UITheme.FS_XS, UITheme.TEXT_DIM))

	_story_lbl = RichTextLabel.new()
	_story_lbl.bbcode_enabled = true
	_story_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_lbl.add_theme_font_size_override("normal_font_size", UITheme.FS_LG)
	_story_lbl.add_theme_color_override("default_color", Color("#D9D0BC"))
	v.add_child(_story_lbl)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	_dots = HBoxContainer.new()
	_dots.add_theme_constant_override("separation", 5)
	foot.add_child(_dots)
	foot.add_child(UITheme.spacer(true))

	_next_btn = Button.new()
	_next_btn.text = "Lanjutkan Rekaman  →"
	UITheme.button_variant(_next_btn, UITheme.ButtonVariant.PRIMARY)
	_next_btn.pressed.connect(_on_next)
	foot.add_child(_next_btn)

	_choice_box = HBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 14)
	_choice_box.visible = false
	v.add_child(_choice_box)

	var btn_wake := Button.new()
	btn_wake.text = "Cabut Steker Warnet & Bangun dari Koma\n(True Ending)"
	btn_wake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_wake.custom_minimum_size.y = 64
	UITheme.button_variant(btn_wake, UITheme.ButtonVariant.SUCCESS)
	btn_wake.pressed.connect(func() -> void: _show_ending(true))
	_choice_box.add_child(btn_wake)

	var btn_stay := Button.new()
	btn_stay.text = "Matikan PC 13 & Tetap di Tahun 2009\n(Bad Ending)"
	btn_stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_stay.custom_minimum_size.y = 64
	UITheme.button_variant(btn_stay, UITheme.ButtonVariant.DANGER)
	btn_stay.pressed.connect(func() -> void: _show_ending(false))
	_choice_box.add_child(btn_stay)

func start() -> void:
	_step = 0
	_choice_box.visible = false
	_next_btn.visible = true
	_next_btn.text = "Lanjutkan Rekaman  →"
	_rebuild_dots()
	_set_story(TWIST_STEPS[0])
	visible = true
	AudioManager.play_sfx("horror")
	UITheme.pulse_loop(_rec_dot, 0.35, 1.0, 0.7)

func _set_story(bbcode: String) -> void:
	_story_lbl.modulate.a = 0.0
	_story_lbl.text = bbcode
	var t := create_tween()
	t.tween_property(_story_lbl, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _rebuild_dots() -> void:
	for c in _dots.get_children():
		c.queue_free()
	for i in range(TWIST_STEPS.size()):
		var d := PanelContainer.new()
		var col := UITheme.ACCENT if i <= _step else UITheme.BORDER
		var sb := UITheme.panel_box(Color(col, 0.9), col, 3, 0, 0)
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		d.add_theme_stylebox_override("panel", sb)
		d.custom_minimum_size = Vector2(16 if i == _step else 6, 6)
		_dots.add_child(d)

func _on_next() -> void:
	AudioManager.play_sfx("heart_beep")
	_step += 1
	if _step < TWIST_STEPS.size():
		_rebuild_dots()
		_set_story(TWIST_STEPS[_step])
		if _step == TWIST_STEPS.size() - 1:
			_next_btn.visible = false
			_choice_box.visible = true
			UITheme.fade_in(_choice_box, 0.35, 0.2)
	else:
		emit_signal("return_to_menu")

func _show_ending(wake_up: bool) -> void:
	AudioManager.play_sfx("heart_beep" if wake_up else "power_down")
	_choice_box.visible = false
	_next_btn.visible = true
	_next_btn.text = "Kembali ke Menu Utama"
	_rebuild_dots()
	if wake_up:
		_set_story("[color=#3DDC97][b][TRUE ENDING: SELAMAT PAGI][/b][/color]\n\nKamu mencabut kabel power utama warnet.\nLayar-layar CRT padam satu per satu, digantikan cahaya putih matahari pagi yang masuk lewat jendela ruang perawatan.\n\nKamu membuka mata. Di samping tempat tidur, Ibu menggenggam tanganmu sambil menangis lega.\n\n\"Selamat datang kembali, Nak.\"\n\n[color=#6B7A90][TAMAT - Terima kasih telah bermain Warnet Angker 2009: Shift Malam][/color]")
	else:
		_set_story("[color=#F45B69][b][BAD ENDING: OPERATOR ABADI][/b][/color]\n\nKamu menutup file rekaman dan kembali menempelkan segel kuning di PC 13.\nLampu neon warnet menyala kembali. Jam di PC Operator berputar mundur ke tanggal 14 Oktober 2009.\n\nBel pintu berbunyi. Pelanggan baru masuk.\n\"Bang, paket malam 3 jam ya...\"\n\n[color=#6B7A90][TAMAT - Kamu memilih tinggal di tahun 2009 selamanya][/color]")
