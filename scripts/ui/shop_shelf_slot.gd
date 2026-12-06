class_name ShopShelfSlot
extends Control

## Interactive shelf slot inside the Shop Cabinet for Gloves, Rings, and Upgrade Pills.

signal slot_clicked(shop_index: int)
signal slot_hover_changed(shop_index: int, hovered: bool)

const ShopTooltipUtil := preload("res://scripts/ui/shop_tooltip.gd")
const TEX_PRICE_TAG := preload("res://assets/shop/shop_price_tag.png")
const FONT_TITLE := preload("res://assets/fonts/DelaGothicOne-Regular.ttf")

var shop_index: int = -1
var offer: Dictionary = {}
var _slot_kind: String = ""
var _press_pos: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _can_interact: bool = false
var interaction_locked: bool = false

var _icon_root: Control
var _glove_left: TextureRect
var _glove_right: TextureRect
var _item_tex: TextureRect
var _tag_bg: TextureRect
var _tag_panel: PanelContainer
var _price_lbl: Label


func configure(p_index: int, p_kind: String, p_size: Vector2) -> void:
	shop_index = p_index
	_slot_kind = p_kind
	custom_minimum_size = p_size
	size = p_size
	pivot_offset = p_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_build_visuals()
	UiTheme.attach_focus_ring(self, 2.0, UiTheme.COL_GOLD, 2.5)
	_sync_focus_mode()


func _build_visuals() -> void:
	_icon_root = Control.new()
	_icon_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon_root)

	match _slot_kind:
		"glove":
			_icon_root.position = Vector2.ZERO
			_icon_root.size = Vector2(size.x, size.y - 30.0)
			_icon_root.pivot_offset = _icon_root.size * 0.5
			_glove_left = _make_tex_rect()
			_glove_left.position = Vector2(size.x * 0.10, 2.0)
			_glove_left.size = Vector2(size.x * 0.58, _icon_root.size.y - 4.0)
			_glove_left.pivot_offset = _glove_left.size * 0.5
			_glove_left.rotation = deg_to_rad(-11.0)
			_icon_root.add_child(_glove_left)

			_glove_right = _make_tex_rect()
			_glove_right.flip_h = true
			_glove_right.position = Vector2(size.x * 0.32, 2.0)
			_glove_right.size = Vector2(size.x * 0.58, _icon_root.size.y - 4.0)
			_glove_right.pivot_offset = _glove_right.size * 0.5
			_glove_right.rotation = deg_to_rad(11.0)
			_icon_root.add_child(_glove_right)

			_tag_panel = PanelContainer.new()
			_tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_tag_panel.position = Vector2((size.x - 86.0) * 0.5, size.y - 28.0)
			_tag_panel.size = Vector2(86.0, 24.0)
			add_child(_tag_panel)

			_price_lbl = _make_price_label(13)
			_tag_panel.add_child(_price_lbl)
		"ring", "pill":
			var icon_h := size.y - 26.0
			_icon_root.position = Vector2.ZERO
			_icon_root.size = Vector2(size.x, icon_h)
			_item_tex = _make_tex_rect()
			if _slot_kind == "ring":
				_item_tex.position = Vector2((size.x - 50.0) * 0.5, (icon_h - 50.0) * 0.5)
				_item_tex.size = Vector2(50.0, 50.0)
			else:
				_item_tex.position = Vector2((size.x - 32.0) * 0.5, (icon_h - 62.0) * 0.5)
				_item_tex.size = Vector2(32.0, 62.0)
			_icon_root.add_child(_item_tex)

			_tag_bg = _make_tex_rect()
			_tag_bg.texture = TEX_PRICE_TAG
			_tag_bg.stretch_mode = TextureRect.STRETCH_SCALE
			var tag_w := 56.0 if _slot_kind == "ring" else 54.0
			var tag_h := 22.0
			_tag_bg.position = Vector2((size.x - tag_w) * 0.5, size.y - tag_h)
			_tag_bg.size = Vector2(tag_w, tag_h)
			add_child(_tag_bg)

			_price_lbl = _make_price_label(11)
			_price_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			_tag_bg.add_child(_price_lbl)

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(func() -> void: slot_hover_changed.emit(shop_index, true))
	focus_exited.connect(func() -> void: slot_hover_changed.emit(shop_index, false))


func _make_tex_rect() -> TextureRect:
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr


func _make_price_label(font_size: int) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_TITLE)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	return lbl


func refresh(p_offer: Dictionary, coins: int, equipped_glove_id: String, icon_tex: Texture2D, tint: Color, tip: String) -> void:
	offer = p_offer
	if offer.is_empty():
		visible = false
		_sync_focus_mode()
		return

	var is_sold: bool = bool(offer.get("sold", false))
	var is_equipped_glove: bool = (_slot_kind == "glove" and str(offer.get("id", "")) == equipped_glove_id)
	if is_sold and _slot_kind != "glove":
		visible = false
		_sync_focus_mode()
		return

	visible = true
	_sync_focus_mode()
	tooltip_text = ""
	var cost: int = int(offer.get("cost", 0))
	var can_buy: bool = bool(offer.get("can_buy", true))
	var affordable: bool = (coins >= cost) and can_buy and not is_equipped_glove
	_can_interact = can_buy and not is_equipped_glove
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can_interact else Control.CURSOR_ARROW

	if _slot_kind == "glove":
		_icon_root.scale = Vector2(1.42, 1.42) if str(offer.get("id", "")) == "boxing" else Vector2.ONE
		_glove_left.texture = icon_tex
		_glove_right.texture = icon_tex
		var col := Color.WHITE if affordable or is_equipped_glove else Color(0.68, 0.65, 0.72, 0.92)
		_glove_left.modulate = col
		_glove_right.modulate = col
		if is_equipped_glove:
			_apply_glove_tag_style(Color("1c6e3c"), Color("ffd24a"))
			_price_lbl.text = "DIPAKAI"
			_price_lbl.add_theme_color_override("font_color", Color("ffd24a"))
		else:
			_apply_glove_tag_style(Color(0.06, 0.05, 0.08, 1.0), Color.WHITE)
			_price_lbl.text = "$ %d" % cost
			_price_lbl.add_theme_color_override("font_color", Color.WHITE if coins >= cost else Color("ff6b7a"))
	else:
		_item_tex.texture = icon_tex
		_item_tex.modulate = tint if affordable else tint.darkened(0.35)
		if not can_buy and offer.get("type", "") == "bandage":
			_price_lbl.add_theme_font_size_override("font_size", 9)
			_price_lbl.text = "PENUH"
			_price_lbl.add_theme_color_override("font_color", Color("d8d4e2"))
			_tag_bg.modulate = Color(0.45, 0.45, 0.5)
		else:
			_price_lbl.add_theme_font_size_override("font_size", 11)
			_price_lbl.text = "$ %d" % cost
			_price_lbl.add_theme_color_override("font_color", Color.WHITE if coins >= cost else Color("ff6b7a"))
			_tag_bg.modulate = Color.WHITE if coins >= cost else Color(0.75, 0.65, 0.75)


func _apply_glove_tag_style(bg: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.skew = Vector2(0.18, 0.0)
	sb.shadow_color = Color(0, 0, 0, 0.9)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(2, 2)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	_tag_panel.add_theme_stylebox_override("panel", sb)


func set_interaction_locked(locked: bool) -> void:
	interaction_locked = locked
	if locked:
		_pressing = false
		scale = Vector2.ONE
	_sync_focus_mode()


func _sync_focus_mode() -> void:
	var is_sold_non_glove := (not offer.is_empty()) and bool(offer.get("sold", false)) and _slot_kind != "glove"
	var can_focus := visible and not offer.is_empty() and not is_sold_non_glove and not interaction_locked
	focus_mode = Control.FOCUS_ALL if can_focus else Control.FOCUS_NONE


func _is_interaction_blocked() -> bool:
	if interaction_locked:
		return true
	var gs := get_node_or_null("/root/GameSettings")
	return gs != null and gs.is_transitioning()


func _on_mouse_entered() -> void:
	if _is_interaction_blocked():
		return
	slot_hover_changed.emit(shop_index, true)
	if DisplayServer.get_name() == "headless":
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.07, 1.07), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_mouse_exited() -> void:
	slot_hover_changed.emit(shop_index, false)
	scale = Vector2.ONE


func _gui_input(event: InputEvent) -> void:
	if _is_interaction_blocked():
		_pressing = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_press_pos = event.position
		elif _pressing:
			_pressing = false
			if event.position.distance_to(_press_pos) < 8.0 and _can_interact:
				slot_clicked.emit(shop_index)
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		if event is InputEventKey and (event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed):
			return
		slot_clicked.emit(shop_index)
		accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _is_interaction_blocked() or offer.is_empty() or offer.get("sold", false) or _slot_kind != "ring":
		_pressing = false
		return null
	_pressing = false
	slot_hover_changed.emit(shop_index, false)
	var ring_id := str(offer.get("id", ""))
	set_drag_preview(ShopTooltipUtil.make_ring_drag_preview(ring_id, "$%d" % int(offer.get("cost", 0))))
	return {
		"kind": "shop_item",
		"shop_index": shop_index,
		"item_type": offer["type"],
		"ring_id": ring_id,
	}
