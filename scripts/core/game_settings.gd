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
var _debug_layer: CanvasLayer = null
var _debug_panel: PanelContainer = null
var _debug_skip_btn: Button = null
var _debug_shop_btn: Button = null
var _debug_victory_btn: Button = null
var _debug_gameover_btn: Button = null
var _debug_endless_btn: Button = null
var _last_transition_color: Color = Color.BLACK
var keyboard_focus_visible: bool = false

signal input_modality_changed(keyboard_active: bool)


func _ready() -> void:
	load_and_apply()
	_init_cursors()
	_init_transition()
	_init_debug_overlay()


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
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_QUOTELEFT or event.physical_keycode == KEY_QUOTELEFT:
			_toggle_debug_panel()
			var vp_dbg := get_viewport()
			if vp_dbg != null:
				vp_dbg.set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed:
		set_keyboard_focus_visible(false)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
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


func transition_to_scene(scene_path: String, duration: float = 0.34, fill_color: Color = Color.BLACK) -> void:
	if _transitioning:
		return
	var tree := get_tree()
	if tree == null:
		return
	_transitioning = true
	_last_transition_color = fill_color
	if _transition_mat != null:
		_transition_mat.set_shader_parameter("fill_color", fill_color)
	_hide_debug_panel()
	if DisplayServer.get_name() == "headless" or _transition_mat == null:
		tree.change_scene_to_file(scene_path)
		_transitioning = false
		call_deferred("_sync_debug_buttons")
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
	_sync_debug_buttons()


func _init_debug_overlay() -> void:
	if not OS.is_debug_build() or Engine.is_editor_hint():
		return
	_debug_layer = CanvasLayer.new()
	_debug_layer.layer = 120
	_debug_layer.visible = false
	add_child(_debug_layer)

	_debug_panel = PanelContainer.new()
	_debug_panel.position = Vector2(12.0, 12.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.04, 0.1, 0.94)
	sb.border_color = Color("ffd24a")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	_debug_panel.add_theme_stylebox_override("panel", sb)
	_debug_layer.add_child(_debug_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_debug_panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "DEBUG"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", Color("ffd24a"))
	vbox.add_child(hdr)

	_debug_skip_btn = Button.new()
	_debug_skip_btn.text = "Skip Battle"
	_debug_skip_btn.focus_mode = Control.FOCUS_NONE
	_debug_skip_btn.add_theme_font_size_override("font_size", 12)
	_debug_skip_btn.pressed.connect(debug_skip_battle)
	vbox.add_child(_debug_skip_btn)

	_debug_shop_btn = Button.new()
	_debug_shop_btn.text = "Langsung ke Shop"
	_debug_shop_btn.focus_mode = Control.FOCUS_NONE
	_debug_shop_btn.add_theme_font_size_override("font_size", 12)
	_debug_shop_btn.pressed.connect(debug_go_to_shop)
	vbox.add_child(_debug_shop_btn)

	_debug_victory_btn = Button.new()
	_debug_victory_btn.text = "Preview Victory"
	_debug_victory_btn.focus_mode = Control.FOCUS_NONE
	_debug_victory_btn.add_theme_font_size_override("font_size", 12)
	_debug_victory_btn.pressed.connect(debug_preview_victory)
	vbox.add_child(_debug_victory_btn)

	_debug_gameover_btn = Button.new()
	_debug_gameover_btn.text = "Preview Game Over"
	_debug_gameover_btn.focus_mode = Control.FOCUS_NONE
	_debug_gameover_btn.add_theme_font_size_override("font_size", 12)
	_debug_gameover_btn.pressed.connect(debug_preview_game_over)
	vbox.add_child(_debug_gameover_btn)

	_debug_endless_btn = Button.new()
	_debug_endless_btn.text = "Start Endless"
	_debug_endless_btn.focus_mode = Control.FOCUS_NONE
	_debug_endless_btn.add_theme_font_size_override("font_size", 12)
	_debug_endless_btn.pressed.connect(debug_start_endless)
	vbox.add_child(_debug_endless_btn)


func _hide_debug_panel() -> void:
	if _debug_layer != null:
		_debug_layer.visible = false


func _toggle_debug_panel() -> void:
	if _debug_layer == null:
		return
	_debug_layer.visible = not _debug_layer.visible
	if _debug_layer.visible:
		_sync_debug_buttons()


func _sync_debug_buttons() -> void:
	var tree := get_tree()
	var cur := tree.current_scene if tree != null else null
	if _debug_skip_btn != null:
		_debug_skip_btn.disabled = cur == null or not cur.has_method("debug_skip_battle")
	if _debug_shop_btn != null:
		_debug_shop_btn.disabled = cur == null or cur.name == "ShopScreen"


func debug_skip_battle() -> void:
	if not OS.is_debug_build() or _transitioning:
		return
	var tree := get_tree()
	var cur := tree.current_scene if tree != null else null
	if cur != null and cur.has_method("debug_skip_battle"):
		cur.debug_skip_battle()
		_sync_debug_buttons()


func debug_go_to_shop() -> void:
	if not OS.is_debug_build() or _transitioning:
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var cur := tree.current_scene
	if cur.name == "ShopScreen":
		return
	if cur.has_method("_stop_menu_bgm"):
		cur._stop_menu_bgm()
	if cur.get("run_state") is RunState:
		var rs: RunState = cur.run_state
		RunState.active_run = rs
		rs.save_to_disk(true)
	else:
		var rs := RunState.new()
		rs.coins = 30
		RunState.active_run = rs
		RunState.pending_load_from_save = false
		rs.save_to_disk(true)
	_hide_debug_panel()
	transition_to_scene("res://scenes/shop.tscn")


func _snapshot_debug_run_state(as_victory: bool) -> RunState:
	var tree := get_tree()
	var cur := tree.current_scene if tree != null else null
	var rs: RunState = null
	if cur != null and cur.get("run_state") is RunState:
		rs = cur.run_state
	else:
		rs = RunState.new()
	rs.layer = 5 if as_victory else maxi(rs.layer, 2)
	rs.coins = maxi(rs.coins, 48 if as_victory else 14)
	rs.battles_won = maxi(rs.battles_won, 15 if as_victory else 4)
	rs.rounds_won = maxi(rs.rounds_won, 38 if as_victory else 11)
	rs.total_damage_dealt = maxi(rs.total_damage_dealt, 1850 if as_victory else 420)
	if rs.first_empty_ring_slot() == 0:
		rs.equip_ring(0, "gold")
		rs.equip_ring(1, "nail")
	if as_victory:
		RunState.unlock_endless()
		rs.endless_unlocked = true
		rs.lives = maxi(rs.lives, 2)
		rs.current_life_hp = maxi(rs.current_life_hp, 45)
	else:
		rs.lives = 0
		rs.current_life_hp = 0
	return rs


func debug_preview_victory() -> void:
	if not OS.is_debug_build() or _transitioning:
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var rs := _snapshot_debug_run_state(true)
	RunState.active_run = rs
	RunState.cutscene_mode = "ending"
	RunState.end_screen_mode = "victory"
	RunState.end_enemy_name = ""
	_hide_debug_panel()
	transition_to_scene("res://scenes/intro_cutscene.tscn")


func debug_start_endless() -> void:
	if not OS.is_debug_build() or _transitioning:
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var cur := tree.current_scene
	if cur.has_method("_stop_menu_bgm"):
		cur._stop_menu_bgm()
	var rs := RunState.new()
	rs.reset_endless_run()
	RunState.active_run = rs
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = false
	RunState.tutorial_prompt_pending = false
	RunState.clear_save()
	_hide_debug_panel()
	transition_to_scene("res://scenes/main.tscn")


func debug_preview_game_over() -> void:
	if not OS.is_debug_build() or _transitioning:
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var cur := tree.current_scene
	var enemy_name := "Si Penjudi"
	var c = cur.get("combat")
	if c != null and c.get("enemy_def") != null:
		enemy_name = String(c.enemy_def.display_name)
	var rs := _snapshot_debug_run_state(false)
	RunState.active_run = rs
	RunState.end_screen_mode = "gameover"
	RunState.end_enemy_name = enemy_name
	_hide_debug_panel()
	transition_to_scene("res://scenes/end_screen.tscn")
