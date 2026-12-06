@tool
class_name DialogButton
extends TextureButton

## Reusable slanted dialog button with alpha click mask and black/white hover/focus flip.

@export var label_text: String = "Button":
	set(value):
		label_text = value
		if is_node_ready() and _label != null:
			_label.text = label_text

@onready var _label: Label = %ButtonLabel
var _hovered: bool = false


func _ready() -> void:
	if _label != null:
		_label.text = label_text
	if Engine.is_editor_hint():
		return
	_setup_click_mask()
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_sync_visual_state)
	focus_exited.connect(_sync_visual_state)
	visibility_changed.connect(_on_visibility_changed)
	_sync_visual_state()


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_signal("input_modality_changed"):
		if not gs.input_modality_changed.is_connected(_on_input_modality_changed):
			gs.input_modality_changed.connect(_on_input_modality_changed)
	if is_node_ready():
		_sync_visual_state()


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_signal("input_modality_changed"):
		if gs.input_modality_changed.is_connected(_on_input_modality_changed):
			gs.input_modality_changed.disconnect(_on_input_modality_changed)


func _on_input_modality_changed(_keyboard_active: bool) -> void:
	_sync_visual_state()


func _setup_click_mask() -> void:
	if texture_normal == null:
		return
	var img: Image = texture_normal.get_image()
	if img == null or img.is_empty():
		return
	var mask := BitMap.new()
	mask.create_from_image_alpha(img, 0.25)
	texture_click_mask = mask


func _set_hovered(hovered: bool) -> void:
	_hovered = hovered and not disabled
	_sync_visual_state()


func _sync_visual_state() -> void:
	if disabled:
		_hovered = false
		texture_focused = null
		if _label != null:
			_label.add_theme_color_override("font_color", Color(0.32, 0.30, 0.36, 1.0))
		self_modulate = Color(0.68, 0.65, 0.74, 0.9)
		return
	var focus_visual := UiTheme.is_focus_visual_active(self)
	var lit := _hovered or focus_visual
	texture_focused = texture_hover if focus_visual else null
	if _label != null:
		_label.add_theme_color_override("font_color", Color.WHITE if lit else Color.BLACK)
	self_modulate = Color.WHITE


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_hovered = false
	_sync_visual_state()
