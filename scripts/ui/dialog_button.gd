@tool
class_name DialogButton
extends TextureButton

## Reusable slanted dialog button with alpha click mask and black/white hover text flip.

@export var label_text: String = "Button":
	set(value):
		label_text = value
		if is_node_ready() and _label != null:
			_label.text = label_text

@onready var _label: Label = %ButtonLabel


func _ready() -> void:
	if _label != null:
		_label.text = label_text
	if Engine.is_editor_hint():
		return
	_setup_click_mask()
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	visibility_changed.connect(_on_visibility_changed)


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
	if _label != null:
		_label.add_theme_color_override("font_color", Color.WHITE if hovered else Color.BLACK)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_set_hovered(false)
