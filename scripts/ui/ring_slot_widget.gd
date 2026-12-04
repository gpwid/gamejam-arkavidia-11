class_name RingSlotWidget
extends PanelContainer

## Interactive finger slot displaying an equipped ring, glow preview, lock state, and drag-and-drop.

signal ring_moved(from_idx: int, to_idx: int)
signal shop_ring_dropped_on_slot(shop_index: int, target_slot: int)

@export var slot_index: int = 0
var can_drag_rings: bool = false
var _ring_data = null

@onready var _header_lbl: Label = %HeaderLabel
@onready var _title_lbl: Label = %TitleLabel
@onready var _sub_lbl: Label = %SubLabel


func refresh(slot_data, locked: bool, highlighted: bool, p_can_drag: bool) -> void:
	_ring_data = slot_data
	can_drag_rings = p_can_drag

	var finger_title := "%d. %s" % [slot_index + 1, GameTypes.finger_name(slot_index).to_upper()]
	_header_lbl.text = finger_title
	_header_lbl.modulate = UiTheme.COL_GOLD if highlighted else UiTheme.COL_TEXT_MUTED

	if _ring_data == null:
		_title_lbl.text = "— Kosong —"
		_title_lbl.modulate = Color(0.55, 0.53, 0.60)
		_sub_lbl.text = "AKTIF" if highlighted else ""
		_sub_lbl.modulate = UiTheme.COL_GOLD
		tooltip_text = "%s: Slot cincin kosong." % GameTypes.finger_name(slot_index)
	else:
		var def := GameCatalog.get_ring(_ring_data["id"])
		var ember := int(_ring_data.get("ember_bonus", 0))
		var bonus_txt := " (+%d)" % ember if ember > 0 else ""
		_title_lbl.text = "%s%s" % [def.display_name.replace("Cincin ", ""), bonus_txt]
		_title_lbl.modulate = Color.WHITE
		if can_drag_rings:
			_sub_lbl.text = "Jual $%d" % int(floor(float(def.shop_cost) * 0.5))
			_sub_lbl.modulate = UiTheme.COL_GOLD
		else:
			_sub_lbl.text = "MENYALA" if highlighted else "TERPASANG"
			_sub_lbl.modulate = UiTheme.COL_GOLD if highlighted else Color(0.65, 0.78, 0.92)
		tooltip_text = "%s (%s)\n%s" % [def.display_name, GameTypes.finger_name(slot_index), def.desc]

	if locked:
		_sub_lbl.text = "TERKUNCI"
		_sub_lbl.modulate = UiTheme.COL_CRIMSON
		add_theme_stylebox_override("panel", UiTheme.make_card(Color("18161c"), Color("5a2430"), 2, 2))
	elif highlighted and _ring_data != null:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color("3b2c14"), UiTheme.COL_GOLD, 2, 5))
	elif highlighted:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color("242018"), Color("8f7329"), 2, 4))
	elif _ring_data != null:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color("1c2432"), Color("4a6b94"), 2, 4))
	else:
		add_theme_stylebox_override("panel", UiTheme.make_card(UiTheme.COL_SURFACE, Color("322d3d"), 2, 3))


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not can_drag_rings or _ring_data == null:
		return null
	var def := GameCatalog.get_ring(_ring_data["id"])
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UiTheme.make_card(Color("240b24"), UiTheme.COL_GOLD, 2, 3, 4))
	var lbl := Label.new()
	lbl.text = def.display_name
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	badge.add_child(lbl)
	set_drag_preview(badge)
	return {"kind": "equipped_ring", "slot_index": slot_index}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not can_drag_rings or typeof(data) != TYPE_DICTIONARY:
		return false
	if data.get("kind", "") == "equipped_ring":
		return int(data.get("slot_index", -1)) != slot_index
	if data.get("kind", "") == "shop_item" and data.get("item_type", "") == "ring":
		return _ring_data == null
	return false


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if data.get("kind", "") == "equipped_ring":
		ring_moved.emit(int(data["slot_index"]), slot_index)
	elif data.get("kind", "") == "shop_item":
		shop_ring_dropped_on_slot.emit(int(data["shop_index"]), slot_index)
