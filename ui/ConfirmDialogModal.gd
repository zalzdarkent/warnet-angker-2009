class_name ConfirmDialogModal
extends Control

signal confirmed
signal cancelled

var _panel: PanelContainer
var _title_lbl: Label
var _msg_lbl: Label
var _confirm_btn: Button
var _cancel_btn: Button
var _bar: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.012, 0.84)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -270
	_panel.offset_top = -150
	_panel.offset_right = 270
	_panel.offset_bottom = 150
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, UITheme.BORDER, UITheme.R_LG, 26, 22))
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_bar = ColorRect.new()
	_bar.custom_minimum_size = Vector2(4, 18)
	_bar.color = UITheme.AMBER
	head.add_child(_bar)
	_title_lbl = Label.new()
	UITheme.label_style(_title_lbl, UITheme.FS_LG, UITheme.TEXT, true)
	head.add_child(_title_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_msg_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.label_style(_msg_lbl, UITheme.FS_MD, UITheme.TEXT_MUTED)
	v.add_child(_msg_lbl)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	v.add_child(btns)

	_cancel_btn = Button.new()
	_cancel_btn.text = "Batal"
	_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.button_variant(_cancel_btn, UITheme.ButtonVariant.SECONDARY)
	_cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("cancelled")
	)
	btns.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.text = "Ya, Lanjutkan"
	_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.button_variant(_confirm_btn, UITheme.ButtonVariant.DANGER)
	_confirm_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("confirmed")
	)
	btns.add_child(_confirm_btn)

func ask(title: String, message: String, confirm_label: String = "Ya, Lanjutkan", danger: bool = true) -> void:
	_title_lbl.text = title
	_msg_lbl.text = message
	_confirm_btn.text = confirm_label
	_bar.color = UITheme.DANGER if danger else UITheme.ACCENT
	UITheme.button_variant(_confirm_btn, UITheme.ButtonVariant.DANGER if danger else UITheme.ButtonVariant.PRIMARY)
	visible = true
	UITheme.pop_in(_panel, 0.2)
