class_name UiTheme
extends RefCounted

## Shared sharp-edged UI style builders for the 720p greybox (Crimson vs Electric Blue).

const COL_CRIMSON := Color("e6324b")
const COL_BLUE := Color("2b8cff")
const COL_GOLD := Color("ffd24a")
const COL_GREEN := Color("38c976")
const COL_PURPLE := Color("9c5ce6")
const COL_BG_DARK := Color("121016")
const COL_SURFACE := Color("1c1922")
const COL_SURFACE_ALT := Color("25212d")
const COL_TEXT_MUTED := Color("9e98ab")


static func accent(inverted: bool) -> Color:
	return COL_BLUE if inverted else COL_CRIMSON


static func make_card(
	bg: Color,
	border: Color = Color("3a3447"),
	border_w: int = 2,
	shadow_px: int = 4,
	radius: int = 3
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	if shadow_px > 0:
		s.shadow_color = Color(0.03, 0.02, 0.05, 0.9)
		s.shadow_size = 0
		s.shadow_offset = Vector2(shadow_px, shadow_px)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func apply_button_style(btn: Button, base: Color, border: Color, hover_mul: float = 1.18) -> void:
	var normal := make_card(base, border, 2, 4, 3)
	var hover := make_card(base.lightened(0.12) * Color(hover_mul, hover_mul, hover_mul, 1.0), border.lightened(0.2), 2, 5, 3)
	var pressed := make_card(base.darkened(0.2), COL_GOLD, 2, 1, 3)
	var disabled := make_card(Color("19171e"), Color("2b2833"), 1, 0, 3)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)


static func apply_bar_style(bar: ProgressBar, fill_col: Color, border_col: Color = Color("3a3447")) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("121016")
	bg.border_color = border_col
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func apply_alpha_click_mask(btn: TextureButton) -> void:
	if btn == null or btn.texture_normal == null:
		return
	var img: Image = btn.texture_normal.get_image()
	if img != null and not img.is_empty():
		var mask := BitMap.new()
		mask.create_from_image_alpha(img, 0.25)
		btn.texture_click_mask = mask


static func wrap_tooltip(raw: String, max_cols: int = 38) -> String:
	var out_lines: Array[String] = []
	for line in raw.split("\n"):
		if line.length() <= max_cols:
			out_lines.append(line)
			continue
		var cur := ""
		for word in line.split(" "):
			if cur == "":
				cur = word
			elif cur.length() + 1 + word.length() <= max_cols:
				cur += " " + word
			else:
				out_lines.append(cur)
				cur = word
		if cur != "":
			out_lines.append(cur)
	return "\n".join(out_lines)
