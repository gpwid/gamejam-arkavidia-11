class_name DropZoneWidget
extends PanelContainer

## Generic drop target for Keranjang Belanja (buy) and Kotak Jual (sell).

signal payload_dropped(data: Dictionary)
signal zone_activated()

@export var accepted_kind: String = ""
@export_multiline var zone_title: String = "ZONA DROP"

@onready var _label: Label = %ZoneLabel
var _idle_bg: Color = Color(0.08, 0.01, 0.05, 0.45)
var _idle_border: Color = Color(0.85, 0.45, 0.72, 0.65)
var _active_border: Color = Color("ffd24a")
var interaction_locked: bool = false
var _drag_highlighted: bool = false
var _kb_highlighted: bool = false


func _ready() -> void:
	if _label != null and zone_title != "":
		_label.text = zone_title
	UiTheme.attach_focus_ring(self, 2.0, UiTheme.COL_GOLD, 2.5)
	apply_colors(_idle_bg, _idle_border)
	_sync_focus_mode()


func apply_colors(p_bg: Color, p_border: Color) -> void:
	_idle_bg = p_bg
	_idle_border = p_border
	_apply_panel_style(_drag_highlighted or _kb_highlighted)


func set_keyboard_highlighted(highlighted: bool) -> void:
	_kb_highlighted = highlighted and not _is_interaction_blocked()
	_apply_panel_style(_drag_highlighted or _kb_highlighted)


func _apply_panel_style(active: bool) -> void:
	if active:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color(0.32, 0.06, 0.16, 0.85), _active_border, 3, 0, 6))
	else:
		add_theme_stylebox_override("panel", UiTheme.make_card(_idle_bg, _idle_border, 2, 0, 6))


func set_interaction_locked(locked: bool) -> void:
	interaction_locked = locked
	if locked:
		_drag_highlighted = false
		_kb_highlighted = false
		_apply_panel_style(false)
	_sync_focus_mode()


func _sync_focus_mode() -> void:
	focus_mode = Control.FOCUS_NONE if interaction_locked else Control.FOCUS_ALL


func _is_interaction_blocked() -> bool:
	if interaction_locked:
		return true
	var gs := get_node_or_null("/root/GameSettings")
	return gs != null and gs.is_transitioning()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		if _is_interaction_blocked():
			_drag_highlighted = false
			_apply_panel_style(false)
			return
		var data = get_viewport().gui_get_drag_data()
		if typeof(data) == TYPE_DICTIONARY and data.get("kind", "") == accepted_kind:
			_drag_highlighted = true
			_apply_panel_style(true)
	elif what == NOTIFICATION_DRAG_END:
		_drag_highlighted = false
		_apply_panel_style(_kb_highlighted)


func _gui_input(event: InputEvent) -> void:
	if _is_interaction_blocked():
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		if event is InputEventKey and (event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed):
			return
		zone_activated.emit()
		accept_event()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if _is_interaction_blocked() or typeof(data) != TYPE_DICTIONARY:
		return false
	return data.get("kind", "") == accepted_kind


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _is_interaction_blocked():
		add_theme_stylebox_override("panel", UiTheme.make_card(_idle_bg, _idle_border, 2, 0, 6))
		return
	payload_dropped.emit(data)
