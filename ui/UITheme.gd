class_name UITheme
extends RefCounted

static func make_panel(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 8, pad_h: int = 16, pad_v: int = 12, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if border.a > 0.0 and border_w > 0:
		sb.border_color = border
		sb.border_width_left = border_w
		sb.border_width_right = border_w
		sb.border_width_top = border_w
		sb.border_width_bottom = border_w
	return sb

static func style_button(btn: Button, bg: Color, hover: Color, pressed: Color, text_col: Color = Color.WHITE, radius: int = 6, pad_h: int = 14, pad_v: int = 8) -> void:
	btn.add_theme_stylebox_override("normal", make_panel(bg, bg.lightened(0.18), radius, pad_h, pad_v, 1))
	btn.add_theme_stylebox_override("hover", make_panel(hover, hover.lightened(0.25), radius, pad_h, pad_v, 1))
	btn.add_theme_stylebox_override("pressed", make_panel(pressed, pressed.lightened(0.1), radius, pad_h, pad_v, 1))
	btn.add_theme_stylebox_override("disabled", make_panel(Color("#CBD5E1"), Color("#94A3B8"), radius, pad_h, pad_v, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#475569"))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
