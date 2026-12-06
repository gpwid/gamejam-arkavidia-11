class_name SplashScreen
extends Control

## Studio splash screen: displays Sparkle Studio SVG logo, shifts blue elements to BARE HANDS purple, and transitions to StartMenu.

const START_MENU_SCENE_PATH := "res://scenes/start_menu.tscn"
const SFX_CHIME := preload("res://assets/audio/sfx/bong_001.ogg")

@onready var _bg_rect: ColorRect = %BgRect
@onready var _aura_rect: ColorRect = %AuraGlow
@onready var _logo_rect: TextureRect = %StudioLogo

var _seq_tween: Tween = null
var _sfx_player: AudioStreamPlayer = null
var _leaving: bool = false
var _shift_started: bool = false


func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SplashChime"
	_sfx_player.bus = &"SFX"
	add_child(_sfx_player)

	_set_shader_shift(0.0, -0.10)
	_set_aura_shift(0.0)
	if DisplayServer.get_name() == "headless":
		return
	_play_intro_sequence()


func _input(event: InputEvent) -> void:
	if _leaving or _is_game_transitioning():
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_QUOTELEFT or event.physical_keycode == KEY_QUOTELEFT:
			return
	var pressed_key: bool = event is InputEventKey and event.pressed and not event.echo
	var pressed_mouse: bool = event is InputEventMouseButton and event.pressed
	var pressed_touch: bool = event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	if pressed_key or pressed_mouse or pressed_touch:
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		_finish_to_menu(true)


func _play_intro_sequence() -> void:
	_logo_rect.pivot_offset = _logo_rect.size * 0.5
	_logo_rect.modulate.a = 0.0
	_logo_rect.scale = Vector2(0.90, 0.90)
	_bg_rect.color = Color(0.025, 0.032, 0.062, 1.0)

	_seq_tween = create_tween()
	# 1. Reveal original Sparkle Studio logo (white + blue)
	_seq_tween.set_parallel(true)
	_seq_tween.tween_property(_logo_rect, "modulate:a", 1.0, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_seq_tween.tween_property(_logo_rect, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_seq_tween.set_parallel(false)

	# 2. Brief hold in original blue
	_seq_tween.tween_interval(0.36)

	# 3. Sweep blue accents into BARE HANDS purple + subtle pop
	_seq_tween.tween_callback(_play_shift_chime)
	_seq_tween.set_parallel(true)
	_seq_tween.tween_method(_set_color_shift_only, 0.0, 1.0, 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_seq_tween.tween_method(_set_sweep_only, -0.10, 0.65, 0.88).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_seq_tween.tween_method(_set_aura_shift, 0.0, 1.0, 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_seq_tween.tween_property(_bg_rect, "color", Color(0.055, 0.018, 0.095, 1.0), 0.88).set_trans(Tween.TRANS_SINE)
	_seq_tween.tween_property(_logo_rect, "scale", Vector2(1.04, 1.04), 0.30).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_seq_tween.set_parallel(false)
	_seq_tween.tween_property(_logo_rect, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 4. Hold transformed purple logo then transition into StartMenu
	_seq_tween.tween_interval(0.45)
	_seq_tween.tween_callback(_finish_to_menu.bind(false))


func _play_shift_chime() -> void:
	if _shift_started or _sfx_player == null or SFX_CHIME == null:
		return
	_shift_started = true
	_sfx_player.stream = SFX_CHIME
	_sfx_player.volume_db = -13.0
	_sfx_player.pitch_scale = 1.28
	_sfx_player.play()


func _set_color_shift_only(v: float) -> void:
	var mat := _logo_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("color_shift", v)


func _set_sweep_only(v: float) -> void:
	var mat := _logo_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("sweep_pos", v)


func _set_shader_shift(shift: float, sweep: float) -> void:
	var mat := _logo_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("color_shift", shift)
		mat.set_shader_parameter("sweep_pos", sweep)


func _set_aura_shift(v: float) -> void:
	var mat := _aura_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("shift", v)


func _is_game_transitioning() -> bool:
	var gs := get_node_or_null("/root/GameSettings")
	return gs != null and gs.has_method("is_transitioning") and gs.is_transitioning()


func _finish_to_menu(skipped: bool) -> void:
	if _leaving:
		return
	_leaving = true
	if _seq_tween != null and _seq_tween.is_valid():
		_seq_tween.kill()
	if skipped:
		_set_shader_shift(1.0, 0.65)
		_set_aura_shift(1.0)
	var gs := get_node_or_null("/root/GameSettings")
	var dur := 0.22 if skipped else 0.36
	var fill := Color(0.05, 0.01, 0.09, 1.0)
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(START_MENU_SCENE_PATH, dur, fill)
	elif is_inside_tree():
		get_tree().change_scene_to_file(START_MENU_SCENE_PATH)
