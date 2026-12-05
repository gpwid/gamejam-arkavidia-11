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
var _hovered: bool = false
var _focus_overlay: Control = null


func _ready() -> void:
	if _label != null:
		_label.text = label_text
	if Engine.is_editor_hint():
		return
	_setup_click_mask()
	_focus_overlay = UiTheme.attach_focus_ring(self, 2.0, UiTheme.COL_GOLD, 2.5)
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_sync_visual_state)
	focus_exited.connect(_sync_visual_state)
	visibility_changed.connect(_on_visibility_changed)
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
	_hovered = hovered
	_sync_visual_state()


func _sync_visual_state() -> void:
	var focused := is_inside_tree() and has_focus()
	if _label != null:
		_label.add_theme_color_override("font_color", Color.WHITE if _hovered else Color.BLACK)
	self_modulate = Color(1.0, 0.96, 0.78, 1.0) if (focused and not _hovered) else Color.WHITE
	if _focus_overlay != null and _focus_overlay.has_method("sync"):
		_focus_overlay.sync()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_hovered = false
	_sync_visual_state()
