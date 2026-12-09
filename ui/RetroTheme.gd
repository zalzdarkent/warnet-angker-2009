class_name RetroTheme
extends RefCounted

# ---------------------------------------------------------------------------
# Classic desktop look (Win98/2000 era): teal desktop, grey beveled windows,
# navy title bars, sunken white fields, no gradients or glow.
# ---------------------------------------------------------------------------

const DESKTOP := Color("#008080")
const FACE := Color("#C0C0C0")
const FACE_HI := Color("#DEDEDE")
const FACE_LO := Color("#A8A8A8")
const WHITE := Color("#FFFFFF")
const BLACK := Color("#000000")
const NAVY := Color("#000080")
const NAVY_LIGHT := Color("#1084D0")
const FIELD := Color("#FFFFFF")
const DISABLED := Color("#808080")

# Backwards-compatible token names used across the UI scripts.
const BG := Color("#008080")
const BG_2 := Color("#C0C0C0")
const SURFACE := Color("#C0C0C0")
const SURFACE_2 := Color("#DEDEDE")
const SURFACE_3 := Color("#E8E8E8")
const BORDER := Color("#808080")
const BORDER_SOFT := Color("#A0A0A0")

const TEXT := Color("#000000")
const TEXT_MUTED := Color("#404040")
const TEXT_DIM := Color("#606060")

const ACCENT := Color("#000080")
const ACCENT_DEEP := Color("#000080")
const AMBER := Color("#808000")
const DANGER := Color("#800000")
const SUCCESS := Color("#006000")
const VIOLET := Color("#800080")

const FS_XS := 10
const FS_SM := 11
const FS_MD := 12
const FS_LG := 14
const FS_XL := 18
const FS_XXL := 24
const FS_HERO := 32

const R_SM := 0
const R_MD := 0
const R_LG := 0
const R_XL := 0
const SP_1 := 4
const SP_2 := 8
const SP_3 := 12
const SP_4 := 16
const SP_5 := 24
const SP_6 := 32

enum ButtonVariant { PRIMARY, SECONDARY, GHOST, DANGER, SUCCESS, WARNING }

static var _ui_font: SystemFont
static var _mono_font: SystemFont

# ---------------------------------------------------------------------------
# Bevelled style box: the heart of the classic look
# ---------------------------------------------------------------------------

class BevelBox extends StyleBox:
	var bg: Color = Color("#C0C0C0")
	var light: Color = Color("#FFFFFF")
	var mid: Color = Color("#DEDEDE")
	var shadow: Color = Color("#808080")
	var dark: Color = Color("#000000")
	var raised: bool = true
	var thickness: int = 2

	func _draw(ci: RID, rect: Rect2) -> void:
		if rect.size.x <= 1.0 or rect.size.y <= 1.0:
			return
		RenderingServer.canvas_item_add_rect(ci, rect, bg)
		var t := float(thickness)
		if rect.size.x < t * 2.0 or rect.size.y < t * 2.0:
			return
		var outer_a := light if raised else shadow
		var outer_b := dark if raised else light
		var inner_a := mid if raised else dark
		var inner_b := shadow if raised else mid
		# outer 2px
		RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position, Vector2(rect.size.x, t)), outer_a)
		RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position, Vector2(t, rect.size.y)), outer_a)
		RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position + Vector2(0, rect.size.y - t), Vector2(rect.size.x, t)), outer_b)
		RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position + Vector2(rect.size.x - t, 0), Vector2(t, rect.size.y)), outer_b)
		# inner 1px for depth
		var i := rect.grow(-t)
		if i.size.x > 2.0 and i.size.y > 2.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(i.position, Vector2(i.size.x, 1)), inner_a)
			RenderingServer.canvas_item_add_rect(ci, Rect2(i.position, Vector2(1, i.size.y)), inner_a)
			RenderingServer.canvas_item_add_rect(ci, Rect2(i.position + Vector2(0, i.size.y - 1), Vector2(i.size.x, 1)), inner_b)
			RenderingServer.canvas_item_add_rect(ci, Rect2(i.position + Vector2(i.size.x - 1, 0), Vector2(1, i.size.y)), inner_b)


static func bevel(bg: Color = FACE, raised: bool = true, pad_h: int = 10, pad_v: int = 6, thickness: int = 2) -> BevelBox:
	var sb := BevelBox.new()
	sb.bg = bg
	sb.raised = raised
	sb.thickness = thickness
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func field_box(pad_h: int = 8, pad_v: int = 6) -> BevelBox:
	return bevel(FIELD, false, pad_h, pad_v)

static func flat_box(color: Color, pad_h: int = 0, pad_v: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

# Legacy signature kept so old call sites still work.
static func panel_box(bg: Color = SURFACE, _border: Color = BORDER, _radius: int = 0, pad_h: int = 18, pad_v: int = 14, _border_w: int = 1, _shadow: bool = false) -> BevelBox:
	return bevel(bg, true, pad_h, pad_v)

static func make_panel(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 8, pad_h: int = 16, pad_v: int = 12, border_w: int = 1) -> BevelBox:
	return bevel(bg, true, pad_h, pad_v)

static func panel(bg: Color = SURFACE, _border: Color = BORDER, _radius: int = 0, pad_h: int = 10, pad_v: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", bevel(bg, true, pad_h, pad_v))
	return p

static func glass(_radius: int = 0) -> StyleBoxFlat:
	return flat_box(FACE, 8, 8)

# ---------------------------------------------------------------------------
# Fonts
# ---------------------------------------------------------------------------

static func ui_font() -> SystemFont:
	if _ui_font == null:
		_ui_font = SystemFont.new()
		_ui_font.font_names = PackedStringArray([
			"Tahoma", "Verdana", "DejaVu Sans", "Noto Sans", "sans-serif"
		])
	return _ui_font

static func mono_font() -> SystemFont:
	if _mono_font == null:
		_mono_font = SystemFont.new()
		_mono_font.font_names = PackedStringArray([
			"Tahoma", "DejaVu Sans Mono", "Consolas", "monospace"
		])
	return _mono_font

# ---------------------------------------------------------------------------
# Typography
# ---------------------------------------------------------------------------

static func label_style(lbl: Control, size: int = FS_MD, color: Color = TEXT, bold: bool = false) -> void:
	lbl.add_theme_font_override("font", ui_font())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if bold:
		lbl.add_theme_font_size_override("font_size", size + 1)

static func heading(text: String, size: int = FS_LG, color: Color = TEXT) -> Label:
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

static func mono_label(text: String, size: int = FS_MD, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", mono_font())
	label_style(l, size, color)
	return l

static func tag(text: String, color: Color = TEXT_DIM) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	label_style(l, FS_XS, color, true)
	return l

# ---------------------------------------------------------------------------
# Controls
# ---------------------------------------------------------------------------

static func style_button(btn: Button, bg: Color = FACE, hover: Color = FACE_HI, pressed: Color = FACE_LO, text_col: Color = BLACK, _radius: int = 0, pad_h: int = 12, pad_v: int = 6) -> void:
	btn.add_theme_stylebox_override("normal", bevel(bg, true, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", bevel(hover, true, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", bevel(pressed, false, pad_h + 1, pad_v + 1))
	btn.add_theme_stylebox_override("focus", bevel(FACE, true, pad_h, pad_v))
	btn.add_theme_stylebox_override("disabled", bevel(FACE, true, pad_h, pad_v))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", DISABLED)
	btn.add_theme_font_override("font", ui_font())
	btn.add_theme_font_size_override("font_size", FS_MD)
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
	attach_hover(btn)

static func button_variant(btn: Button, variant: int = ButtonVariant.SECONDARY) -> void:
	match variant:
		ButtonVariant.PRIMARY:
			style_button(btn, FACE, FACE_HI, FACE_LO, NAVY)
			btn.add_theme_color_override("font_color", NAVY)
		ButtonVariant.DANGER:
			style_button(btn, FACE, FACE_HI, FACE_LO, DANGER)
		ButtonVariant.SUCCESS:
			style_button(btn, FACE, FACE_HI, FACE_LO, SUCCESS)
		ButtonVariant.WARNING:
			style_button(btn, FACE, FACE_HI, FACE_LO, AMBER)
		_:
			style_button(btn)

static func chip(text: String, accent: Color = TEXT_MUTED) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	label_style(l, FS_XS, accent, true)
	return l

static func keycap(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", bevel(FACE, true, 5, 1))
	var l := Label.new()
	l.text = text
	label_style(l, FS_XS, BLACK, true)
	p.add_child(l)
	return p

static func divider(color: Color = BORDER, margin_v: int = 4) -> MarginContainer:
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
# Classic window furniture
# ---------------------------------------------------------------------------

static func titlebar(title: String, closable: bool = true) -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", flat_box(NAVY, 4, 3))
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)

	var lbl := Label.new()
	lbl.text = title
	label_style(lbl, FS_SM, WHITE, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)

	for sym in ["_", "□"]:
		var b := Button.new()
		b.text = sym
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(20, 18)
		style_button(b, FACE, FACE_HI, FACE_LO, BLACK, 0, 0, 0)
		b.add_theme_font_size_override("font_size", FS_SM)
		b.disabled = true
		row.add_child(b)

	var close := Button.new()
	close.name = "WinClose"
	close.text = "✕"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(22, 18)
	style_button(close, FACE, FACE_HI, FACE_LO, BLACK, 0, 0, 0)
	close.add_theme_font_size_override("font_size", FS_SM)
	close.visible = closable
	row.add_child(close)
	return bar

static func menubar() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_theme_constant_override("margin_top", 0)
	for item in ["File", "Edit", "View", "Help"]:
		var l := Label.new()
		l.text = item
		label_style(l, FS_SM, BLACK)
		row.add_child(l)
	return row

static func status_segment(text: String, expand: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", bevel(FACE, false, 8, 3))
	if expand:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	label_style(l, FS_SM, BLACK)
	p.add_child(l)
	return p

static func set_status(p: PanelContainer, text: String) -> void:
	var l := p.get_child(0) as Label
	if l:
		l.text = text

# ---------------------------------------------------------------------------
# Backdrops (kept for compatibility, now subtle)
# ---------------------------------------------------------------------------

static func grid_texture(line_color: Color = Color(0, 0, 0, 0.12), cell: int = 8) -> ImageTexture:
	var img := Image.create(cell, cell, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in range(cell):
		img.set_pixel(0, i, line_color)
		img.set_pixel(i, 0, line_color)
	return ImageTexture.create_from_image(img)

static func grid_rect(line_color: Color = Color(0, 0, 0, 0.12), cell: int = 8) -> TextureRect:
	var t := TextureRect.new()
	t.texture = grid_texture(line_color, cell)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t

static func glow_texture(color: Color = ACCENT, size: int = 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, color)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = size
	gt.height = size
	return gt

static func scanlines(_alpha: float = 0.05) -> Control:
	return spacer()

# ---------------------------------------------------------------------------
# Motion: classic UIs are still; keep helpers as cheap no-ops/minimal fades
# ---------------------------------------------------------------------------

static func attach_hover(_btn: Control) -> void:
	pass

static func pop_in(_c: Control, _dur: float = 0.0) -> void:
	pass

static func fade_in(c: CanvasItem, _dur: float = 0.0, _delay: float = 0.0) -> void:
	c.modulate.a = 1.0

static func slide_in(_c: Control, _from: Vector2 = Vector2.ZERO, _dur: float = 0.0) -> void:
	pass

static func pulse_loop(_c: CanvasItem, _min_a: float = 0.45, _max_a: float = 1.0, _dur: float = 1.0) -> void:
	pass
