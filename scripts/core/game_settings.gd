extends Node

## Centralized audio & display settings manager persisted via ConfigFile in user://.

const DEFAULT_SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SECTION_DISPLAY := "display"

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"

const KEY_MASTER := "master_volume"
const KEY_MUSIC := "music_volume"
const KEY_SFX := "sfx_volume"
const KEY_FULLSCREEN := "fullscreen_mode"

const AUDIO_BUS_KEYS := {
	KEY_MASTER: BUS_MASTER,
	KEY_MUSIC: BUS_MUSIC,
	KEY_SFX: BUS_SFX,
}

const CURSOR_SIZE_PX := 48
const HOTSPOT_POINT := Vector2(3, 3)
const HOTSPOT_PINCH := Vector2(4, 16)
const HOTSPOT_GRAB := Vector2(20, 22)

const PATH_CURSOR_POINT := "res://assets/ui/cursors/cursor_point.png"
const PATH_CURSOR_PINCH := "res://assets/ui/cursors/cursor_pinch.png"
const PATH_CURSOR_GRAB := "res://assets/ui/cursors/cursor_grab.png"
const SHADER_CHECKER_TRANSITION := preload("res://shaders/checker_transition.gdshader")

var config_path: String = DEFAULT_SETTINGS_PATH
var volumes: Dictionary = {
	KEY_MASTER: 100.0,
	KEY_MUSIC: 100.0,
	KEY_SFX: 100.0,
}
var fullscreen_mode: bool = false

var _cursor_point: ImageTexture = null
var _cursor_pinch: ImageTexture = null
var _cursor_grab: ImageTexture = null
var _cursor_grabbing: bool = false

var _transition_layer: CanvasLayer = null
var _transition_rect: ColorRect = null
var _transition_mat: ShaderMaterial = null
var _transitioning: bool = false
var keyboard_focus_visible: bool = true

signal input_modality_changed(keyboard_active: bool)


func _ready() -> void:
	load_and_apply()
	_init_cursors()
	_init_transition()


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		for shape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_DRAG, Input.CURSOR_CAN_DROP]:
			Input.set_custom_mouse_cursor(null, shape)
	_cursor_point = null
	_cursor_pinch = null
	_cursor_grab = null
	_transition_mat = null


func _input(event: InputEvent) -> void:
	if _transitioning:
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventAction:
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		set_keyboard_focus_visible(false)
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventAction and event.pressed):
		set_keyboard_focus_visible(true)
	if DisplayServer.get_name() == "headless":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_set_cursor_grabbing(event.pressed)
	elif event is InputEventMouseMotion and _cursor_grabbing and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_cursor_grabbing(false)


func set_keyboard_focus_visible(active: bool) -> void:
	if keyboard_focus_visible == active:
		return
	keyboard_focus_visible = active
	input_modality_changed.emit(active)


func _init_cursors() -> void:
	if Engine.is_editor_hint():
		return
	_cursor_point = _make_cursor_texture(load(PATH_CURSOR_POINT) as Texture2D)
	_cursor_pinch = _make_cursor_texture(load(PATH_CURSOR_PINCH) as Texture2D)
	_cursor_grab = _make_cursor_texture(load(PATH_CURSOR_GRAB) as Texture2D)
	if DisplayServer.get_name() != "headless":
		_set_cursor_grabbing(false)


func _make_cursor_texture(src: Texture2D) -> ImageTexture:
	if src == null:
		return null
	var img := src.get_image()
	if img == null or img.is_empty():
		return null
	var copy := img.duplicate()
	copy.resize(CURSOR_SIZE_PX, CURSOR_SIZE_PX, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(copy)


func _set_cursor_grabbing(grabbing: bool) -> void:
	_cursor_grabbing = grabbing
	if _cursor_point == null or _cursor_pinch == null or _cursor_grab == null:
		return
	if grabbing:
		Input.set_custom_mouse_cursor(_cursor_grab, Input.CURSOR_ARROW, HOTSPOT_GRAB)
		Input.set_custom_mouse_cursor(_cursor_grab, Input.CURSOR_POINTING_HAND, HOTSPOT_GRAB)
		Input.set_custom_mouse_cursor(_cursor_grab, Input.CURSOR_DRAG, HOTSPOT_GRAB)
		Input.set_custom_mouse_cursor(_cursor_grab, Input.CURSOR_CAN_DROP, HOTSPOT_GRAB)
	else:
		Input.set_custom_mouse_cursor(_cursor_point, Input.CURSOR_ARROW, HOTSPOT_POINT)
		Input.set_custom_mouse_cursor(_cursor_pinch, Input.CURSOR_POINTING_HAND, HOTSPOT_PINCH)
		Input.set_custom_mouse_cursor(_cursor_grab, Input.CURSOR_DRAG, HOTSPOT_GRAB)
		Input.set_custom_mouse_cursor(_cursor_pinch, Input.CURSOR_CAN_DROP, HOTSPOT_PINCH)


func load_and_apply() -> void:
	volumes = {
		KEY_MASTER: 100.0,
		KEY_MUSIC: 100.0,
		KEY_SFX: 100.0,
	}
	fullscreen_mode = false

	var cfg := ConfigFile.new()
	if cfg.load(config_path) == OK:
		for key: String in AUDIO_BUS_KEYS.keys():
			volumes[key] = clampf(float(cfg.get_value(SECTION_AUDIO, key, 100.0)), 0.0, 100.0)
		fullscreen_mode = bool(cfg.get_value(SECTION_DISPLAY, KEY_FULLSCREEN, false))

	apply_all_audio()
	apply_fullscreen()


func save_settings() -> Error:
	var cfg := ConfigFile.new()
	for key: String in AUDIO_BUS_KEYS.keys():
		cfg.set_value(SECTION_AUDIO, key, get_bus_volume_percent(key))
	cfg.set_value(SECTION_DISPLAY, KEY_FULLSCREEN, fullscreen_mode)
	return cfg.save(config_path)


func get_bus_volume_percent(key: String) -> float:
	return clampf(float(volumes.get(key, 100.0)), 0.0, 100.0)


func set_bus_volume_percent(key: String, percent: float) -> void:
	if not AUDIO_BUS_KEYS.has(key):
		return
	var clamped := clampf(percent, 0.0, 100.0)
	volumes[key] = clamped
	_apply_bus_volume(AUDIO_BUS_KEYS[key], clamped)


func apply_all_audio() -> void:
	for key: String in AUDIO_BUS_KEYS.keys():
		_apply_bus_volume(AUDIO_BUS_KEYS[key], get_bus_volume_percent(key))


func set_fullscreen(enabled: bool) -> void:
	fullscreen_mode = enabled
	apply_fullscreen()


func apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_mode else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _apply_bus_volume(bus_name: StringName, percent: float) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	var linear := clampf(percent, 0.0, 100.0) / 100.0
	if linear <= 0.0001:
		AudioServer.set_bus_mute(bus_idx, true)
		AudioServer.set_bus_volume_db(bus_idx, -80.0)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(linear))


func _init_transition() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 128
	_transition_layer.visible = false
	add_child(_transition_layer)

	_transition_mat = ShaderMaterial.new()
	_transition_mat.shader = SHADER_CHECKER_TRANSITION
	_transition_mat.set_shader_parameter("progress", 0.0)
	_transition_mat.set_shader_parameter("reverse", false)

	_transition_rect = ColorRect.new()
	_transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_rect.color = Color.WHITE
	_transition_rect.material = _transition_mat
	_transition_layer.add_child(_transition_rect)


func is_transitioning() -> bool:
	return _transitioning


func transition_to_scene(scene_path: String, duration: float = 0.34) -> void:
	if _transitioning:
		return
	var tree := get_tree()
	if tree == null:
		return
	_transitioning = true
	if DisplayServer.get_name() == "headless" or _transition_mat == null:
		tree.change_scene_to_file(scene_path)
		_transitioning = false
		return

	var vp_size := get_viewport().get_visible_rect().size
	var cols := maxf(8.0, roundf(vp_size.x / 80.0))
	var rows := maxf(5.0, roundf(vp_size.y / 80.0))
	_transition_mat.set_shader_parameter("grid_size", Vector2(cols, rows))
	_transition_mat.set_shader_parameter("reverse", false)
	_transition_mat.set_shader_parameter("progress", 0.0)
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_layer.visible = true
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()

	var tw_in := create_tween()
	tw_in.tween_method(func(v: float) -> void:
		if _transition_mat != null:
			_transition_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_in.finished

	tree.change_scene_to_file(scene_path)
	await tree.process_frame
	await tree.process_frame
	vp = get_viewport()
	if vp != null:
		vp.gui_release_focus()

	if _transition_mat != null:
		_transition_mat.set_shader_parameter("reverse", true)
		_transition_mat.set_shader_parameter("progress", 0.0)
	var tw_out := create_tween()
	tw_out.tween_method(func(v: float) -> void:
		if _transition_mat != null:
			_transition_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_out.finished

	_transition_layer.visible = false
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false
