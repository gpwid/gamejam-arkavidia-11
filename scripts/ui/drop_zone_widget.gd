class_name DropZoneWidget
extends PanelContainer

## Generic drop target for Keranjang Belanja (buy) and Kotak Jual (sell).

signal payload_dropped(data: Dictionary)

@export var accepted_kind: String = ""
@export_multiline var zone_title: String = "ZONA DROP"

@onready var _label: Label = %ZoneLabel
var _idle_bg: Color = Color(0.08, 0.01, 0.05, 0.45)
var _idle_border: Color = Color(0.85, 0.45, 0.72, 0.65)
var _active_border: Color = Color("ffd24a")


func _ready() -> void:
	if _label != null and zone_title != "":
		_label.text = zone_title
	apply_colors(_idle_bg, _idle_border)


func apply_colors(p_bg: Color, p_border: Color) -> void:
	_idle_bg = p_bg
	_idle_border = p_border
	add_theme_stylebox_override("panel", UiTheme.make_card(p_bg, p_border, 2, 0, 6))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var data = get_viewport().gui_get_drag_data()
		if typeof(data) == TYPE_DICTIONARY and data.get("kind", "") == accepted_kind:
			add_theme_stylebox_override("panel", UiTheme.make_card(Color(0.32, 0.06, 0.16, 0.85), _active_border, 3, 0, 6))
	elif what == NOTIFICATION_DRAG_END:
		add_theme_stylebox_override("panel", UiTheme.make_card(_idle_bg, _idle_border, 2, 0, 6))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	return data.get("kind", "") == accepted_kind


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	payload_dropped.emit(data)
