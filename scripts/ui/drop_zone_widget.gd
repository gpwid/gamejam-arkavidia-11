class_name DropZoneWidget
extends PanelContainer

## Generic drop target for Keranjang Belanja (buy) and Kotak Jual (sell).

signal payload_dropped(data: Dictionary)

@export var accepted_kind: String = ""
@export_multiline var zone_title: String = "ZONA DROP"

@onready var _label: Label = %ZoneLabel


func _ready() -> void:
	if _label != null and zone_title != "":
		_label.text = zone_title


func apply_colors(p_bg: Color, p_border: Color) -> void:
	add_theme_stylebox_override("panel", UiTheme.make_card(p_bg, p_border, 2, 4))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	return data.get("kind", "") == accepted_kind


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	payload_dropped.emit(data)
