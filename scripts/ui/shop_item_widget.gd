class_name ShopItemWidget
extends PanelContainer

## Draggable shop offer card for rings, gloves, gesture upgrades, bandage, and spare life.

signal item_clicked(shop_index: int)

var shop_index: int = 0
var offer: Dictionary = {}

@onready var _title_lbl: Label = %TitleLabel
@onready var _cost_lbl: Label = %CostLabel
@onready var _desc_lbl: Label = %DescLabel


func refresh(p_offer: Dictionary, coins: int) -> void:
	offer = p_offer
	if offer.is_empty() or offer.get("sold", false):
		visible = false
		return
	visible = true
	var cost := int(offer["cost"])
	var affordable: bool = coins >= cost and bool(offer.get("can_buy", true))
	_title_lbl.text = offer["title"]
	_cost_lbl.text = "%dK" % cost
	_desc_lbl.text = offer["desc"]
	tooltip_text = "%s (%d Koin)\n%s" % [offer["title"], cost, offer["desc"]]

	if affordable:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color("1b2a22"), UiTheme.COL_GREEN, 2, 4))
	else:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color("22181d"), Color("5a2e38"), 2, 2))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		item_clicked.emit(shop_index)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if offer.is_empty() or offer.get("sold", false):
		return null
	var preview := Label.new()
	preview.text = offer["title"]
	set_drag_preview(preview)
	return {
		"kind": "shop_item",
		"shop_index": shop_index,
		"item_type": offer["type"],
	}
