class_name UITheme
extends RefCounted
## Crafted dark-fantasy typography & panel helpers using bundled OFL Cinzel & Inter fonts.

const HEADING_FONT_PATH: String = "res://assets/fonts/Cinzel.ttf"
const BODY_FONT_PATH: String = "res://assets/fonts/Inter.ttf"

static var _heading_cache: Font = null
static var _body_cache: Font = null
static var _loaded: bool = false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if ResourceLoader.exists(HEADING_FONT_PATH):
		var hf: Resource = load(HEADING_FONT_PATH)
		if hf is Font:
			_heading_cache = hf as Font
	if ResourceLoader.exists(BODY_FONT_PATH):
		var bf: Resource = load(BODY_FONT_PATH)
		if bf is Font:
			_body_cache = bf as Font


static func heading_font() -> Font:
	_ensure_loaded()
	return _heading_cache if _heading_cache != null else ThemeDB.fallback_font


static func body_font() -> Font:
	_ensure_loaded()
	return _body_cache if _body_cache != null else ThemeDB.fallback_font


static func apply_heading(label: Label, font_size: int, color: Color, outline: int = 4) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", heading_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.92))
		label.add_theme_constant_override("outline_size", outline)


static func apply_body(label: Label, font_size: int, color: Color, outline: int = 3) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", body_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.9))
		label.add_theme_constant_override("outline_size", outline)


static func make_panel_style(border_color: Color = Color(0.84, 0.68, 0.34, 0.88), bg_alpha: float = 0.93) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.1, bg_alpha)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = border_color
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	return style
