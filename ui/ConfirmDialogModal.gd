class_name ConfirmDialogModal
extends Control

signal confirmed
signal cancelled

var _title_lbl: Label
var _msg_lbl: Label
var _confirm_btn: Button
var _cancel_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.82)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_top = -135
	panel.offset_right = 250
	panel.offset_bottom = 135
	panel.add_theme_stylebox_override("panel", UITheme.make_panel(Color("#0D131D"), Color("#475569"), 10, 26, 22, 2))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color("#FBBF24"))
	vbox.add_child(_title_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_msg_lbl.add_theme_font_size_override("font_size", 15)
	_msg_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	_msg_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_msg_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_cancel_btn = Button.new()
	_cancel_btn.text = "Batal"
	_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_btn.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(_cancel_btn, Color("#1E293B"), Color("#334155"), Color("#0F172A"), Color("#E2E8F0"))
	_cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("cancelled")
	)
	btn_row.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.text = "Ya, Lanjutkan"
	_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_btn.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(_confirm_btn, Color("#DC2626"), Color("#EF4444"), Color("#B91C1C"), Color.WHITE)
	_confirm_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("confirmed")
	)
	btn_row.add_child(_confirm_btn)

func ask(title: String, message: String, confirm_label: String = "Ya, Lanjutkan", danger: bool = true) -> void:
	_title_lbl.text = title
	_msg_lbl.text = message
	_confirm_btn.text = confirm_label
	if danger:
		UITheme.style_button(_confirm_btn, Color("#DC2626"), Color("#EF4444"), Color("#B91C1C"), Color.WHITE)
	else:
		UITheme.style_button(_confirm_btn, Color("#1D4ED8"), Color("#2563EB"), Color("#1E40AF"), Color.WHITE)
	visible = true
