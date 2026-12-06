class_name DropZoneWidget
extends PanelContainer

## Generic drop target for Keranjang Belanja (buy) and diegetic cabinet Kotak Jual (sell).

const ShopTooltipUtil := preload("res://scripts/ui/shop_tooltip.gd")

signal payload_dropped(data: Dictionary)
signal zone_activated()

@export var accepted_kind: String = ""
@export_multiline var zone_title: String = "ZONA DROP"
@export var diegetic_sell_style: bool = false

@onready var _label: Label = %ZoneLabel
var _idle_bg: Color = Color(0.08, 0.01, 0.05, 0.45)
var _idle_border: Color = Color(0.85, 0.45, 0.72, 0.65)
var _active_border: Color = Color("ffd24a")
var interaction_locked: bool = false
var _drag_highlighted: bool = false
var _drag_hovering: bool = false
var _kb_highlighted: bool = false
var _drag_refund: int = 0
var _coin_icon: TextureRect = null


func _ready() -> void:
	if diegetic_sell_style:
		_setup_diegetic_sell_layout()
	elif _label != null and zone_title != "":
		_label.text = zone_title
	UiTheme.attach_focus_ring(self, 2.0, UiTheme.COL_GOLD, 2.5)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_apply_panel_style(false)
	_sync_focus_mode()


func _setup_diegetic_sell_layout() -> void:
	if _label == null:
		return
	var parent := _label.get_parent()
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	parent.remove_child(_label)
	parent.add_child(vbox)

	_coin_icon = TextureRect.new()
	_coin_icon.custom_minimum_size = Vector2(28.0, 28.0)
	_coin_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_coin_icon.texture = ShopTooltipUtil.stat_icon("coin")
	vbox.add_child(_coin_icon)

	_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_label)
	_idle_bg = Color(0.06, 0.01, 0.04, 0.16)
	_idle_border = Color(0.86, 0.48, 0.74, 0.25)
	pivot_offset = size * 0.5


func apply_colors(p_bg: Color, p_border: Color) -> void:
	_idle_bg = p_bg
	_idle_border = p_border
	_apply_panel_style(_drag_highlighted or _kb_highlighted)


func set_keyboard_highlighted(highlighted: bool) -> void:
	_kb_highlighted = highlighted and not _is_interaction_blocked()
	_apply_panel_style(_drag_highlighted or _kb_highlighted)


func _apply_panel_style(active: bool) -> void:
	if diegetic_sell_style:
		var is_lit := active or _drag_hovering
		if _label != null:
			if _drag_highlighted:
				_label.text = "LEPAS UNTUK JUAL\n+ $%d" % _drag_refund if _drag_refund > 0 else "LEPAS UNTUK JUAL"
				_label.add_theme_color_override("font_color", UiTheme.COL_GOLD if _drag_hovering else Color.WHITE)
			elif _kb_highlighted:
				_label.text = "TEKAN ENTER\nUNTUK JUAL"
				_label.add_theme_color_override("font_color", UiTheme.COL_GOLD)
			else:
				_label.text = "Jual (+50% Koin)"
				_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.90, 0.72))
		if _coin_icon != null:
			_coin_icon.modulate = UiTheme.COL_GOLD if is_lit else Color(0.92, 0.72, 0.85, 0.62)
		if is_lit:
			var border_c := UiTheme.COL_GOLD if (_drag_hovering or _kb_highlighted) else UiTheme.COL_GREEN
			var fill_c := Color(0.14, 0.28, 0.18, 0.88) if not _drag_hovering else Color(0.24, 0.20, 0.06, 0.92)
			add_theme_stylebox_override("panel", UiTheme.make_card(fill_c, border_c, 3, 4, 8))
			scale = Vector2(1.05, 1.05) if _drag_hovering else Vector2(1.02, 1.02)
		else:
			add_theme_stylebox_override("panel", UiTheme.make_card(_idle_bg, _idle_border, 1, 0, 8))
			scale = Vector2.ONE
		return

	if active:
		add_theme_stylebox_override("panel", UiTheme.make_card(Color(0.32, 0.06, 0.16, 0.85), _active_border, 3, 0, 6))
	else:
		add_theme_stylebox_override("panel", UiTheme.make_card(_idle_bg, _idle_border, 2, 0, 6))


func set_interaction_locked(locked: bool) -> void:
	interaction_locked = locked
	if locked:
		_drag_highlighted = false
		_drag_hovering = false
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


func _on_mouse_entered() -> void:
	if _drag_highlighted:
		_drag_hovering = true
		_apply_panel_style(true)


func _on_mouse_exited() -> void:
	if _drag_hovering:
		_drag_hovering = false
		_apply_panel_style(_drag_highlighted or _kb_highlighted)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		if _is_interaction_blocked():
			_drag_highlighted = false
			_drag_hovering = false
			_apply_panel_style(false)
			return
		var data = get_viewport().gui_get_drag_data()
		if typeof(data) == TYPE_DICTIONARY and data.get("kind", "") == accepted_kind:
			_drag_highlighted = true
			_drag_refund = int(data.get("refund", 0))
			_apply_panel_style(true)
	elif what == NOTIFICATION_DRAG_END:
		_drag_highlighted = false
		_drag_hovering = false
		_drag_refund = 0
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
	_drag_highlighted = false
	_drag_hovering = false
	if _is_interaction_blocked():
		_apply_panel_style(false)
		return
	_apply_panel_style(false)
	payload_dropped.emit(data)
