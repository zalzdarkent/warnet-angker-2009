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
	bg.color = Color(0, 0, 0, 0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_CENTER)
	margin.offset_left = -240
	margin.offset_top = -120
	margin.offset_right = 240
	margin.offset_bottom = 120
	add_child(margin)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.bevel(UITheme.FACE, true, 2, 2))
	margin.add_child(window)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	window.add_child(root)

	var bar := UITheme.titlebar("Konfirmasi")
	root.add_child(bar)
	(bar.get_node("Row/WinClose") as Button).pressed.connect(_cancel)

	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 14)
	body.add_theme_constant_override("margin_top", 12)
	body.add_theme_constant_override("margin_bottom", 12)
	root.add_child(body)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	body.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)

	var icon := Label.new()
	icon.text = "!"
	UITheme.label_style(icon, UITheme.FS_XXL, UITheme.AMBER, true)
	head.add_child(icon)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.label_style(_title_lbl, UITheme.FS_MD, UITheme.BLACK, true)
	head.add_child(_title_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_msg_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.label_style(_msg_lbl, UITheme.FS_MD, UITheme.TEXT_MUTED)
	col.add_child(_msg_lbl)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	actions.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(actions)

	_cancel_btn = Button.new()
	_cancel_btn.text = "Batal"
	_cancel_btn.focus_mode = Control.FOCUS_NONE
	_cancel_btn.custom_minimum_size = Vector2(96, 28)
	UITheme.style_button(_cancel_btn)
	_cancel_btn.pressed.connect(_cancel)
	actions.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.text = "Ya"
	_confirm_btn.focus_mode = Control.FOCUS_NONE
	_confirm_btn.custom_minimum_size = Vector2(130, 28)
	UITheme.style_button(_confirm_btn, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.DANGER)
	_confirm_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		visible = false
		emit_signal("confirmed")
	)
	actions.add_child(_confirm_btn)

func ask(title: String, message: String, confirm_label: String = "Ya", danger: bool = true) -> void:
	_title_lbl.text = title
	_msg_lbl.text = message
	_confirm_btn.text = confirm_label
	UITheme.style_button(_confirm_btn, UITheme.FACE, UITheme.FACE_HI, UITheme.FACE_LO, UITheme.DANGER if danger else UITheme.NAVY)
	visible = true

func _cancel() -> void:
	AudioManager.play_sfx("click")
	visible = false
	emit_signal("cancelled")
