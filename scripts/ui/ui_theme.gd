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

const TEX_COIN_BOX_NORMAL := preload("res://assets/ui/cards/card_coin_box.png")
const TEX_COIN_BOX_PURPLE := preload("res://assets/ui/cards/card_coin_box_purple.png")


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


static func is_keyboard_focus_visible(node: Node) -> bool:
	if node == null or not node.is_inside_tree():
		return true
	var gs := node.get_node_or_null("/root/GameSettings")
	if gs != null and "keyboard_focus_visible" in gs:
		return bool(gs.keyboard_focus_visible)
	return true


static func is_focus_visual_active(target: Control) -> bool:
	return (
		target != null
		and is_instance_valid(target)
		and target.is_visible_in_tree()
		and not (target is BaseButton and target.disabled)
		and target.has_focus()
		and is_keyboard_focus_visible(target)
	)


class FocusOverlay extends Control:
	var _target: Control
	var _pad: float
	var _col: Color
	var _width: float
	var _rect_override: Rect2

	func _init(p_target: Control, p_pad: float, p_col: Color, p_width: float, p_rect: Rect2) -> void:
		name = "FocusOverlay"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		z_index = 10
		_target = p_target
		_pad = p_pad
		_col = p_col
		_width = p_width
		_rect_override = p_rect
		visible = false

	func _enter_tree() -> void:
		var gs := get_node_or_null("/root/GameSettings")
		if gs != null and gs.has_signal("input_modality_changed"):
			if not gs.input_modality_changed.is_connected(_on_input_modality_changed):
				gs.input_modality_changed.connect(_on_input_modality_changed)
		sync()

	func _exit_tree() -> void:
		var gs := get_node_or_null("/root/GameSettings")
		if gs != null and gs.has_signal("input_modality_changed"):
			if gs.input_modality_changed.is_connected(_on_input_modality_changed):
				gs.input_modality_changed.disconnect(_on_input_modality_changed)

	func _on_input_modality_changed(_keyboard_active: bool) -> void:
		sync()

	func sync() -> void:
		var should_show := UiTheme.is_focus_visual_active(_target)
		visible = should_show
		if should_show:
			queue_redraw()

	func _draw() -> void:
		if not visible:
			return
		var base_rect := _rect_override if _rect_override.size != Vector2.ZERO else Rect2(Vector2.ZERO, size)
		var r := base_rect.grow(_pad)
		draw_rect(r.grow(1.5), Color(0.0, 0.0, 0.0, 0.92), false, _width + 2.0)
		draw_rect(r, _col, false, _width)
		var d := maxf(4.0, _width + 2.0)
		var c := r.position + Vector2(d * 0.6, d * 0.6)
		var diamond := PackedVector2Array([
			c + Vector2(0.0, -d),
			c + Vector2(d, 0.0),
			c + Vector2(0.0, d),
			c + Vector2(-d, 0.0),
		])
		draw_colored_polygon(diamond, _col)
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color.BLACK, 1.5)


static func attach_focus_ring(
	target: Control,
	pad: float = 2.0,
	col: Color = COL_GOLD,
	width: float = 2.5,
	rect_override: Rect2 = Rect2()
) -> Control:
	if target == null:
		return null
	var existing := target.get_node_or_null("FocusOverlay") as FocusOverlay
	if existing != null:
		existing.sync()
		return existing
	var overlay := FocusOverlay.new(target, pad, col, width, rect_override)
	target.add_child(overlay)
	target.focus_entered.connect(overlay.sync)
	target.focus_exited.connect(overlay.sync)
	target.visibility_changed.connect(overlay.sync)
	target.resized.connect(overlay.queue_redraw)
	overlay.sync()
	return overlay


static func apply_check_button_focus(btn: CheckButton, col: Color = COL_GOLD) -> void:
	if btn == null:
		return
	var focus_sb := make_card(Color(col.r, col.g, col.b, 0.22), col, 2, 2, 4)
	focus_sb.content_margin_left = 8
	focus_sb.content_margin_right = 8
	focus_sb.content_margin_top = 4
	focus_sb.content_margin_bottom = 4
	var empty_sb := StyleBoxEmpty.new()
	var sync_cb := func(keyboard_active: bool) -> void:
		if not is_instance_valid(btn):
			return
		btn.add_theme_stylebox_override("focus", focus_sb if keyboard_active else empty_sb)
	var gs := btn.get_node_or_null("/root/GameSettings") if btn.is_inside_tree() else null
	var kb_now := true if gs == null or not ("keyboard_focus_visible" in gs) else bool(gs.keyboard_focus_visible)
	sync_cb.call(kb_now)
	btn.add_theme_color_override("font_focus_color", Color.BLACK)
	if gs != null and gs.has_signal("input_modality_changed"):
		if not gs.input_modality_changed.is_connected(sync_cb):
			gs.input_modality_changed.connect(sync_cb)
		btn.tree_exiting.connect(func() -> void:
			if is_instance_valid(gs) and gs.input_modality_changed.is_connected(sync_cb):
				gs.input_modality_changed.disconnect(sync_cb)
		, CONNECT_ONE_SHOT)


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


static func update_coin_display(coins_lbl: Label, new_coins: int, prev_coins: int) -> int:
	if coins_lbl == null:
		return new_coins
	coins_lbl.text = "$ %d" % new_coins
	var card := coins_lbl.get_parent() as TextureRect
	if card == null:
		return new_coins
	if prev_coins < 0:
		_kill_coin_tween(card)
		card.texture = TEX_COIN_BOX_NORMAL
		card.scale = Vector2.ONE
		card.rotation = 0.0
		coins_lbl.add_theme_color_override("font_color", Color.BLACK)
		return new_coins
	if new_coins > prev_coins:
		_kill_coin_tween(card)
		card.texture = TEX_COIN_BOX_PURPLE
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(1.16, 1.16)
		card.rotation = deg_to_rad(-3.5)
		coins_lbl.add_theme_color_override("font_color", Color.WHITE)
		if card.is_inside_tree():
			var tw := card.create_tween()
			card.set_meta(&"_coin_tw", tw)
			tw.set_parallel(true)
			tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "rotation", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.set_parallel(false)
			tw.tween_interval(0.24)
			tw.tween_callback(func() -> void:
				if is_instance_valid(card):
					card.texture = TEX_COIN_BOX_NORMAL
					card.scale = Vector2.ONE
					card.rotation = 0.0
				if is_instance_valid(coins_lbl):
					coins_lbl.add_theme_color_override("font_color", Color.BLACK)
			)
	return new_coins


static func _kill_coin_tween(card: Control) -> void:
	if card == null or not card.has_meta(&"_coin_tw"):
		return
	var tw = card.get_meta(&"_coin_tw")
	if tw is Tween and tw.is_valid():
		tw.kill()
	card.remove_meta(&"_coin_tw")
