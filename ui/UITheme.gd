class_name UITheme
extends RefCounted

# ---------------------------------------------------------------------------
# Design tokens - "modern retro" warnet OS: deep blue-black, cyan signal,
# amber warnings, soft hairline borders and generous spacing.
# ---------------------------------------------------------------------------

const BG := Color("#060910")
const BG_2 := Color("#0A0F19")
const SURFACE := Color("#0E1522")
const SURFACE_2 := Color("#131C2C")
const SURFACE_3 := Color("#1A2537")
const BORDER := Color("#243349")
const BORDER_SOFT := Color("#182335")

const TEXT := Color("#EAF1FA")
const TEXT_MUTED := Color("#9AA9BF")
const TEXT_DIM := Color("#62718A")

const ACCENT := Color("#22D3EE")
const ACCENT_DEEP := Color("#0E7490")
const AMBER := Color("#F5B547")
const DANGER := Color("#F45B69")
const SUCCESS := Color("#3DDC97")
const VIOLET := Color("#A78BFA")

# Type scale
const FS_XS := 11
const FS_SM := 13
const FS_MD := 15
const FS_LG := 18
const FS_XL := 24
const FS_XXL := 32
const FS_HERO := 46

# Radius / spacing
const R_SM := 6
const R_MD := 10
const R_LG := 14
const R_XL := 20
const SP_1 := 4
const SP_2 := 8
const SP_3 := 12
const SP_4 := 16
const SP_5 := 24
const SP_6 := 32

enum ButtonVariant { PRIMARY, SECONDARY, GHOST, DANGER, SUCCESS, WARNING }

static var _mono_font: SystemFont

static func mono_font() -> SystemFont:
	if _mono_font == null:
		_mono_font = SystemFont.new()
		_mono_font.font_names = PackedStringArray([
			"JetBrains Mono", "Cascadia Mono", "Consolas", "DejaVu Sans Mono", "monospace"
		])
	return _mono_font

# ---------------------------------------------------------------------------
# Panels
# ---------------------------------------------------------------------------

static func panel_box(
	bg: Color = SURFACE,
	border: Color = BORDER,
	radius: int = R_LG,
	pad_h: int = 18,
	pad_v: int = 14,
	border_w: int = 1,
	shadow: bool = false
) -> StyleBoxFlat:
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
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 18
		sb.shadow_offset = Vector2(0, 8)
	return sb

static func make_panel(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 8, pad_h: int = 16, pad_v: int = 12, border_w: int = 1) -> StyleBoxFlat:
	return panel_box(bg, border, radius, pad_h, pad_v, border_w)

static func panel(bg: Color = SURFACE, border: Color = BORDER, radius: int = R_LG, pad_h: int = 18, pad_v: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_box(bg, border, radius, pad_h, pad_v, 1, true))
	return p

static func glass(radius: int = R_LG) -> StyleBoxFlat:
	return panel_box(Color(SURFACE, 0.86), Color(BORDER, 0.9), radius, 22, 18, 1, true)

# ---------------------------------------------------------------------------
# Typography
# ---------------------------------------------------------------------------

static func label_style(lbl: Label, size: int = FS_MD, color: Color = TEXT, bold: bool = false) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if bold:
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
		lbl.add_theme_constant_override("shadow_offset_y", 1)

static func heading(text: String, size: int = FS_XL, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	label_style(l, size, color, true)
	return l

static func body(text: String, size: int = FS_MD, color: Color = TEXT_MUTED) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	label_style(l, size, color)
	return l

static func mono_label(text: String, size: int = FS_SM, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", mono_font())
	label_style(l, size, color)
	return l

static func tag(text: String, color: Color = ACCENT) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", mono_font())
	label_style(l, FS_XS, color, true)
	l.add_theme_constant_override("outline_size", 0)
	return l

# ---------------------------------------------------------------------------
# Components
# ---------------------------------------------------------------------------

static func style_button(btn: Button, bg: Color, hover: Color, pressed: Color, text_col: Color = Color.WHITE, radius: int = R_MD, pad_h: int = 16, pad_v: int = 9) -> void:
	btn.add_theme_stylebox_override("normal", panel_box(bg, bg.lightened(0.16), radius, pad_h, pad_v, 1))
	btn.add_theme_stylebox_override("hover", panel_box(hover, hover.lightened(0.22), radius, pad_h, pad_v, 1))
	btn.add_theme_stylebox_override("pressed", panel_box(pressed, pressed.lightened(0.08), radius, pad_h, pad_v, 1))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("disabled", panel_box(Color("#151C28"), Color("#1E2938"), radius, pad_h, pad_v, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#4A566B"))
	btn.add_theme_font_size_override("font_size", FS_MD)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	attach_hover(btn)

static func button_variant(btn: Button, variant: int = ButtonVariant.SECONDARY) -> void:
	match variant:
		ButtonVariant.PRIMARY:
			style_button(btn, ACCENT_DEEP, Color("#0891B2"), Color("#155E75"), Color("#ECFEFF"))
		ButtonVariant.SECONDARY:
			style_button(btn, SURFACE_2, SURFACE_3, Color("#0B1220"), TEXT)
		ButtonVariant.GHOST:
			style_button(btn, Color(SURFACE_2, 0.35), Color(SURFACE_3, 0.8), Color(0, 0, 0, 0.2), TEXT_MUTED)
		ButtonVariant.DANGER:
			style_button(btn, Color("#3A1218"), Color("#5A1A24"), Color("#250A0E"), Color("#FFD7DC"))
		ButtonVariant.SUCCESS:
			style_button(btn, Color("#0F3A2A"), Color("#14523A"), Color("#09251A"), Color("#D9FFEF"))
		ButtonVariant.WARNING:
			style_button(btn, Color("#3A2A0E"), Color("#553D12"), Color("#241A06"), Color("#FFE9B8"))

static func chip(text: String, accent: Color = ACCENT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_box(Color(accent, 0.12), Color(accent, 0.38), R_SM, 10, 3, 1))
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", mono_font())
	label_style(l, FS_XS, accent, true)
	p.add_child(l)
	return p

static func keycap(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_box(SURFACE_3, BORDER, R_SM, 9, 2, 1))
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", mono_font())
	label_style(l, FS_XS, TEXT, true)
	p.add_child(l)
	return p

static func divider(color: Color = BORDER_SOFT, margin_v: int = 6) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", margin_v)
	m.add_theme_constant_override("margin_bottom", margin_v)
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	m.add_child(line)
	return m

static func spacer(expand_h: bool = false, expand_v: bool = false) -> Control:
	var c := Control.new()
	if expand_h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

# ---------------------------------------------------------------------------
# Backdrops
# ---------------------------------------------------------------------------

static func grid_texture(line_color: Color = Color(BORDER, 0.55), cell: int = 48) -> ImageTexture:
	var img := Image.create(cell, cell, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in range(cell):
		img.set_pixel(0, i, line_color)
		img.set_pixel(i, 0, line_color)
	return ImageTexture.create_from_image(img)

static func grid_rect(line_color: Color = Color(BORDER, 0.35), cell: int = 48) -> TextureRect:
	var t := TextureRect.new()
	t.texture = grid_texture(line_color, cell)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t

static func glow_texture(color: Color = ACCENT, size: int = 256) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.35))
	g.set_color(1, Color(color, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = size
	gt.height = size
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 1.0)
	return gt

static func scanlines(alpha: float = 0.05) -> TextureRect:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	for y in range(4):
		var c := Color(0, 0, 0, alpha if y % 2 == 0 else 0.0)
		for x in range(4):
			img.set_pixel(x, y, c)
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(img)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t

# ---------------------------------------------------------------------------
# Motion (motion-design: short, eased, interruptible; entrance > exit)
# ---------------------------------------------------------------------------

static func attach_hover(btn: Control) -> void:
	if btn.has_meta("ui_hover"):
		return
	btn.set_meta("ui_hover", true)
	btn.mouse_entered.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var t := btn.create_tween().set_parallel(true)
		t.tween_property(btn, "scale", Vector2(1.015, 1.015), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(btn, "modulate", Color(1.08, 1.08, 1.08, 1.0), 0.12)
	)
	btn.mouse_exited.connect(func() -> void:
		var t := btn.create_tween().set_parallel(true)
		t.tween_property(btn, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(btn, "modulate", Color.WHITE, 0.16)
	)

static func pop_in(c: Control, dur: float = 0.22) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.97, 0.97)
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel(true)
	t.tween_property(c, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, dur * 0.7).set_trans(Tween.TRANS_QUAD)

static func fade_in(c: CanvasItem, dur: float = 0.25, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	var t := c.create_tween()
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_property(c, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func slide_in(c: Control, from_offset: Vector2 = Vector2(24, 0), dur: float = 0.28) -> void:
	var target := c.position
	c.position = target + from_offset
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel(true)
	t.tween_property(c, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, dur * 0.8)

static func pulse_loop(c: CanvasItem, min_a: float = 0.45, max_a: float = 1.0, dur: float = 1.2) -> Tween:
	c.modulate.a = max_a
	var t := c.create_tween().set_loops()
	t.tween_property(c, "modulate:a", min_a, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(c, "modulate:a", max_a, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return t
