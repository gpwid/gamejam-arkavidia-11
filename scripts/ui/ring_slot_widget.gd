class_name RingSlotWidget
extends PanelContainer

## Interactive finger slot displaying an equipped ring, glow preview, lock state, and intuitive drag-and-drop.

const ShopTooltipUtil := preload("res://scripts/ui/shop_tooltip.gd")

signal ring_moved(from_idx: int, to_idx: int)
signal shop_ring_dropped_on_slot(shop_index: int, target_slot: int)
signal slot_activated(slot_idx: int)
signal slot_hover_changed(slot_idx: int, hovered: bool)

@export var slot_index: int = 0
var can_drag_rings: bool = false
var interaction_locked: bool = false
var kb_selected: bool = false
var _ring_data = null
var _locked: bool = false
var _highlighted: bool = false
var _drag_cue: String = "" # "", "install", "move", "swap"
var _drag_hovering: bool = false
var _ring_dot: TextureRect = null

@onready var _header_lbl: Label = %HeaderLabel
@onready var _title_lbl: Label = %TitleLabel
@onready var _sub_lbl: Label = %SubLabel


func _ready() -> void:
	UiTheme.attach_focus_ring(self, 2.0, UiTheme.COL_GOLD, 2.5)
	_init_ring_dot()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(func() -> void: slot_hover_changed.emit(slot_index, true))
	focus_exited.connect(func() -> void: slot_hover_changed.emit(slot_index, false))
	_sync_focus_mode()


func _init_ring_dot() -> void:
	if _header_lbl == null:
		return
	var vbox := _header_lbl.get_parent()
	if vbox == null:
		return
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	vbox.remove_child(_header_lbl)
	vbox.add_child(row)
	vbox.move_child(row, 0)

	_ring_dot = TextureRect.new()
	_ring_dot.custom_minimum_size = Vector2(12.0, 12.0)
	_ring_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring_dot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ring_dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring_dot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ring_dot.texture = ShopTooltipUtil.TEX_SHOP_RING
	_ring_dot.visible = false
	row.add_child(_ring_dot)
	row.add_child(_header_lbl)


func refresh(slot_data, locked: bool, highlighted: bool, p_can_drag: bool) -> void:
	_ring_data = slot_data
	_locked = locked
	_highlighted = highlighted
	can_drag_rings = p_can_drag
	if _ring_data == null or not can_drag_rings:
		kb_selected = false
	_apply_visual_state()
	_sync_focus_mode()


func set_kb_selected(selected: bool) -> void:
	kb_selected = selected and can_drag_rings and _ring_data != null
	_apply_visual_state()


static func _make_comic_slot(bg: Color, border: Color = Color.BLACK, border_w: int = 2, shadow_px: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(1)
	s.skew = Vector2(0.12, 0.0)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.94)
	s.shadow_size = 0
	s.shadow_offset = Vector2(shadow_px, shadow_px)
	s.content_margin_left = 5.0
	s.content_margin_right = 5.0
	s.content_margin_top = 3.0
	s.content_margin_bottom = 3.0
	return s


func _apply_visual_state() -> void:
	var finger_title := GameTypes.finger_name(slot_index).to_upper()
	_header_lbl.text = finger_title
	_header_lbl.modulate = Color.WHITE

	if _ring_data == null:
		if _ring_dot != null:
			_ring_dot.visible = false
		if _drag_cue == "install":
			_title_lbl.text = "+ PASANG"
			_sub_lbl.text = "Lepas!"
		elif _drag_cue == "move":
			_title_lbl.text = "-> PINDAH"
			_sub_lbl.text = "Lepas!"
		else:
			_title_lbl.text = "Kosong"
			_sub_lbl.text = "AKTIF" if _highlighted else ""
		tooltip_text = "" if can_drag_rings else "%s: Slot cincin kosong." % GameTypes.finger_name(slot_index)
	else:
		var def := GameCatalog.get_ring(_ring_data["id"])
		if _ring_dot != null:
			_ring_dot.visible = true
			_ring_dot.modulate = GameCatalog.RING_COLORS.get(def.id, UiTheme.COL_GOLD)
		var ember := int(_ring_data.get("ember_bonus", 0))
		var refine := clampi(int(_ring_data.get("refinement", 0)), 0, 5)
		var bonus_txt := " +%d" % ember if ember > 0 else ""
		var ref_txt := " Lv.%d" % refine if refine > 0 else ""
		_title_lbl.text = "%s%s%s" % [def.display_name.replace("Cincin ", ""), ref_txt, bonus_txt]
		if _drag_cue == "swap":
			_sub_lbl.text = "<-> TUKAR"
		elif kb_selected:
			_sub_lbl.text = "TERPILIH"
		elif can_drag_rings:
			_sub_lbl.text = "Jual $%d" % int(floor(float(def.shop_cost) * 0.5))
		else:
			_sub_lbl.text = "MENYALA" if _highlighted else "AKTIF"
		tooltip_text = "" if can_drag_rings else "%s (%s)\n%s" % [def.display_name, GameTypes.finger_name(slot_index), def.desc]

	var hdr_col := Color(0.08, 0.06, 0.10)
	var title_col := Color(0.05, 0.04, 0.08)
	var sub_col := Color(0.45, 0.04, 0.72)

	if _locked:
		_sub_lbl.text = "TERKUNCI"
		hdr_col = Color("ff8093")
		title_col = Color("d8ccd4")
		sub_col = Color("ff4764")
		add_theme_stylebox_override("panel", _make_comic_slot(Color("22141c"), UiTheme.COL_CRIMSON, 2, 3))
	elif _drag_hovering:
		sub_col = Color(0.06, 0.04, 0.08)
		add_theme_stylebox_override("panel", _make_comic_slot(UiTheme.COL_GOLD, Color.BLACK, 2, 5))
	elif _drag_cue == "install":
		sub_col = Color(0.06, 0.04, 0.08)
		add_theme_stylebox_override("panel", _make_comic_slot(Color("ffdf73"), Color.BLACK, 2, 4))
	elif _drag_cue == "move" or _drag_cue == "swap":
		hdr_col = Color(0.95, 0.90, 1.0)
		title_col = Color.WHITE
		sub_col = UiTheme.COL_GOLD
		add_theme_stylebox_override("panel", _make_comic_slot(Color("8c12e0"), Color.BLACK, 2, 4))
	elif kb_selected:
		hdr_col = UiTheme.COL_GOLD
		title_col = Color.WHITE
		sub_col = Color("ff9eb0")
		add_theme_stylebox_override("panel", _make_comic_slot(Color("3a0e2c"), UiTheme.COL_CRIMSON, 2, 5))
	elif _highlighted and _ring_data != null:
		add_theme_stylebox_override("panel", _make_comic_slot(Color("ffe27a"), Color.BLACK, 2, 5))
	elif _ring_data != null:
		hdr_col = Color("5e00a3")
		add_theme_stylebox_override("panel", _make_comic_slot(Color("f0edf5"), Color.BLACK, 2, 4))
	else:
		hdr_col = Color(0.18, 0.15, 0.24)
		title_col = Color(0.42, 0.39, 0.48)
		sub_col = Color(0.42, 0.39, 0.48)
		add_theme_stylebox_override("panel", _make_comic_slot(Color("d6d2de"), Color.BLACK, 2, 3))

	_header_lbl.add_theme_color_override("font_color", hdr_col)
	_title_lbl.add_theme_color_override("font_color", title_col)
	_sub_lbl.add_theme_color_override("font_color", sub_col)

	pivot_offset = size * 0.5
	scale = Vector2(1.05, 1.05) if _drag_hovering else Vector2.ONE


func set_interaction_locked(locked: bool) -> void:
	interaction_locked = locked
	if locked:
		_drag_cue = ""
		_drag_hovering = false
		scale = Vector2.ONE
	_sync_focus_mode()


func _sync_focus_mode() -> void:
	focus_mode = Control.FOCUS_ALL if (can_drag_rings and not interaction_locked) else Control.FOCUS_NONE


func _on_mouse_entered() -> void:
	slot_hover_changed.emit(slot_index, true)
	if not _drag_cue.is_empty():
		_drag_hovering = true
		_apply_visual_state()


func _on_mouse_exited() -> void:
	slot_hover_changed.emit(slot_index, false)
	if _drag_hovering:
		_drag_hovering = false
		_apply_visual_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_drag_hovering = false
		if _is_interaction_blocked() or not can_drag_rings:
			return
		var data = get_viewport().gui_get_drag_data()
		if typeof(data) != TYPE_DICTIONARY:
			return
		var kind := String(data.get("kind", ""))
		if kind == "shop_item" and String(data.get("item_type", "")) == "ring" and _ring_data == null:
			_drag_cue = "install"
			_apply_visual_state()
		elif kind == "equipped_ring" and int(data.get("slot_index", -1)) != slot_index:
			_drag_cue = "swap" if _ring_data != null else "move"
			_apply_visual_state()
	elif what == NOTIFICATION_DRAG_END:
		_drag_cue = ""
		_drag_hovering = false
		_apply_visual_state()


func _gui_input(event: InputEvent) -> void:
	if _is_interaction_blocked() or not can_drag_rings:
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		if event is InputEventKey and (event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed):
			return
		slot_activated.emit(slot_index)
		accept_event()


func _is_interaction_blocked() -> bool:
	if interaction_locked:
		return true
	var gs := get_node_or_null("/root/GameSettings")
	return gs != null and gs.is_transitioning()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _is_interaction_blocked() or not can_drag_rings or _ring_data == null:
		return null
	slot_hover_changed.emit(slot_index, false)
	var def := GameCatalog.get_ring(_ring_data["id"])
	var refund := int(floor(float(def.shop_cost) * 0.5))
	set_drag_preview(ShopTooltipUtil.make_ring_drag_preview(def.id, "+$%d" % refund))
	return {"kind": "equipped_ring", "slot_index": slot_index, "ring_id": def.id, "refund": refund}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if _is_interaction_blocked() or not can_drag_rings or typeof(data) != TYPE_DICTIONARY:
		return false
	if data.get("kind", "") == "equipped_ring":
		return int(data.get("slot_index", -1)) != slot_index
	if data.get("kind", "") == "shop_item" and data.get("item_type", "") == "ring":
		return _ring_data == null
	return false


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_drag_cue = ""
	_drag_hovering = false
	if _is_interaction_blocked():
		_apply_visual_state()
		return
	if data.get("kind", "") == "equipped_ring":
		ring_moved.emit(int(data["slot_index"]), slot_index)
	elif data.get("kind", "") == "shop_item":
		shop_ring_dropped_on_slot.emit(int(data["shop_index"]), slot_index)
