extends Control
class_name IntroCutscene

## Interactive visual-novel cutscene for both New Game intro (Scenes 01-06) and 5-layer clear ending (Scene 07).

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const MENU_SCENE_PATH := "res://scenes/start_menu.tscn"
const CUTSCENE_BGM_PATH := "res://assets/audio/bgm/Week 19 - Dark Portents MYSTERIOUS TRAVELER.ogg"
const END_SCREEN_SCENE_PATH := "res://scenes/end_screen.tscn"
const WIN_CHECKER_COLOR := Color("e83e9e")

const CharacterVoiceUtil := preload("res://scripts/audio/character_voice.gd")
const SFX_CARD_FAN := preload("res://assets/audio/sfx/699357__valenspire__paper_twist_12.wav")
const SFX_SWISH := preload("res://assets/audio/sfx/swich_gesture.wav")
const SFX_IMPACT := preload("res://assets/audio/sfx/348246__newagesoup__punch-boxing-05-reverb.wav")
const SFX_BONG := preload("res://assets/audio/sfx/bong_001.ogg")

const TEX_CS_01 := preload("res://assets/cutscene/cs_01.png")
const TEX_CS_02 := preload("res://assets/cutscene/cs_02.png")
const TEX_CS_03 := preload("res://assets/cutscene/cs_03.png")
const TEX_CS_04 := preload("res://assets/cutscene/cs_04.png")
const TEX_CS_05 := preload("res://assets/cutscene/cs_05.png")
const TEX_CS_06 := preload("res://assets/cutscene/cs_06.png")
const TEX_CS_WIN := preload("res://assets/cutscene/cs_win.png")

const SCENE_CONFIGS: Dictionary = {
	1: {"transition": "black_fade", "zoom_from": 1.07, "zoom_to": 1.01, "pan_from": Vector2(-18.0, 0.0), "pan_to": Vector2(10.0, 0.0), "tint": Color.WHITE, "flicker": false},
	2: {"transition": "cut_zoom", "zoom_from": 1.12, "zoom_to": 1.03, "pan_from": Vector2(0.0, 12.0), "pan_to": Vector2(0.0, -6.0), "tint": Color.WHITE, "flicker": false},
	3: {"transition": "cross_fan", "zoom_from": 1.02, "zoom_to": 1.08, "pan_from": Vector2(-6.0, 0.0), "pan_to": Vector2(12.0, -4.0), "tint": Color.WHITE, "flicker": false},
	4: {"transition": "eye_glint", "zoom_from": 1.04, "zoom_to": 1.15, "pan_from": Vector2(0.0, 0.0), "pan_to": Vector2(-14.0, -14.0), "tint": Color(1.0, 0.94, 1.0), "flicker": true},
	5: {"transition": "flash_warp", "zoom_from": 1.11, "zoom_to": 1.02, "pan_from": Vector2(-10.0, -8.0), "pan_to": Vector2(8.0, 6.0), "tint": Color.WHITE, "flicker": false},
	6: {"transition": "table_slam", "zoom_from": 1.16, "zoom_to": 1.03, "pan_from": Vector2(0.0, -10.0), "pan_to": Vector2(0.0, 6.0), "tint": Color.WHITE, "flicker": false},
	7: {"transition": "black_fade", "zoom_from": 1.02, "zoom_to": 1.09, "pan_from": Vector2(10.0, 0.0), "pan_to": Vector2(-14.0, 4.0), "tint": Color(0.86, 0.88, 0.98), "flicker": false},
}

const INTRO_STEPS: Array[Dictionary] = [
	{"scene": 1, "speaker": "Nora", "voice": "nora", "mood": "tired", "text": "Capek banget... Sial, jadi pejuang rupiah emang nggak ada entengnya."},
	{"scene": 1, "speaker": "Pesulap", "voice": "magician", "mood": "mystery", "text": "[i]Ssst, Nona.[/i]", "flash": Color(0.55, 0.15, 0.85, 0.22)},
	{"scene": 1, "speaker": "Nora", "voice": "nora", "mood": "neutral", "text": "Hm? Manggil saya?"},
	{"scene": 2, "speaker": "Pesulap", "voice": "magician", "mood": "mystery", "text": "Kelihatannya Nona lagi butuh istirahat sebentar."},
	{"scene": 2, "speaker": "Nora", "voice": "nora", "mood": "angry", "text": "Kalau mau nawarin barang, maaf, lagi nggak minat."},
	{"scene": 2, "speaker": "Pesulap", "voice": "magician", "mood": "mystery", "text": "Saya bukan jualan. Cuma mau ngajak [color=#7C00C8]main[/color] sebentar."},
	{"scene": 3, "speaker": "Pesulap", "voice": "magician", "mood": "mystery", "text": "[color=#7C00C8]Batu, Gunting, Kertas.[/color] Berani adu untung?"},
	{"scene": 3, "speaker": "Nora", "voice": "nora", "mood": "angry", "text": "Serius manggil cuma buat suit doang?"},
	{"scene": 3, "speaker": "Pesulap", "voice": "magician", "mood": "smug", "text": "Beberapa ronde aja. Penasaran lihat seberapa hoki tangan Nona."},
	{"scene": 4, "speaker": "Nora", "voice": "nora", "mood": "panic", "text": "Eh, tunggu... kok lampunya kedap-kedip gini?!", "shake": 5.5, "flash": Color(0.78, 0.35, 1.0, 0.35)},
	{"scene": 4, "speaker": "Pesulap", "voice": "magician", "mood": "solemn", "text": "Setiap permainan butuh [color=#7C00C8]tempat mulainya[/color] sendiri."},
	{"scene": 4, "speaker": "Nora", "voice": "nora", "mood": "panic", "text": "[shake rate=22 level=7]Maksudnya gimana sih?![/shake]", "shake": 11.0, "flash": Color(0.95, 0.72, 1.0, 0.72)},
	{"scene": 5, "speaker": "Nora", "voice": "nora", "mood": "panic", "text": "[shake rate=16 level=5]Ini... di mana?![/shake]", "shake": 7.5},
	{"scene": 5, "speaker": "Suara Pesulap", "voice": "magician", "mood": "solemn", "text": "Selamat datang di [color=#7C00C8]arena permainan[/color]."},
	{"scene": 5, "speaker": "Nora", "voice": "nora", "mood": "panic", "text": "[shake rate=18 level=5]Kamu narik aku ke sini cuma buat main batu-gunting-kertas?![/shake]", "shake": 6.5},
	{"scene": 6, "speaker": "Suara Pesulap", "voice": "magician", "mood": "solemn", "text": "Kalau mau pulang, ya harus [color=#7C00C8]menang[/color] dulu."},
	{"scene": 6, "speaker": "Nora", "voice": "nora", "mood": "tired", "text": "Kalau aku kalah gimana?"},
	{"scene": 6, "speaker": "Suara Pesulap", "voice": "magician", "mood": "mystery", "text": "Nggak usah mikir sejauh itu dulu."},
	{"scene": 6, "speaker": "Nora", "voice": "nora", "mood": "angry", "text": "Itu bikin makin panik, tahu nggak!", "shake": 4.5},
]

const ENDING_STEPS: Array[Dictionary] = [
	{"scene": 7, "speaker": "Nora", "voice": "nora", "mood": "tired", "text": "Ugh... Ini di mana?"},
	{"scene": 7, "speaker": "Nora", "voice": "nora", "mood": "tired", "text": "Jangan bilang ketiduran di stasiun lagi..."},
	{"scene": 7, "speaker": "Nora", "voice": "nora", "mood": "smug", "text": "Eh, bentar... kok dompetku tiba-tiba tebel banget gini?", "flash": Color(1.0, 0.65, 0.92, 0.25)},
]

@onready var _art_viewport: Control = %ArtViewport
@onready var _art_curr: TextureRect = %ArtCurr
@onready var _art_next: TextureRect = %ArtNext
@onready var _flash_overlay: ColorRect = %FlashOverlay
@onready var _upper_lid: ColorRect = %UpperLid
@onready var _lower_lid: ColorRect = %LowerLid
@onready var _dark_wipe: ColorRect = %DarkWipeOverlay
@onready var _dialog_rig: Control = %DialogRig
@onready var _speaker_badge: PanelContainer = %SpeakerBadge
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _dialogue_text: RichTextLabel = %DialogueText
@onready var _advance_prompt: Label = %AdvancePrompt
@onready var _btn_pause: TextureButton = %BtnPause
@onready var _btn_skip: Button = %BtnSkip
@onready var _pause_popup: ColorRect = %PausePopup
@onready var _resume_btn: BaseButton = %ResumeBtn
@onready var _skip_pause_btn: BaseButton = %SkipPauseBtn
@onready var _menu_btn: BaseButton = %MenuBtn

var _sfx_player: AudioStreamPlayer
var _mode: String = "intro"
var _steps: Array[Dictionary] = []
var _step_index: int = -1
var _current_scene_id: int = 0
var _leaving: bool = false
var _is_typing: bool = false
var _is_transitioning: bool = false
var _total_visible_chars: int = 0
var _shown_chars: int = 0
var _char_timer: float = 0.0
var _pause_timer: float = 0.0
var _plain_text: String = ""
var _shake_strength: float = 0.0
var _flicker_active: bool = false
var _flicker_time: float = 0.0
var _base_art_tint: Color = Color.WHITE
var _prompt_time: float = 0.0
var _cam_tween: Tween = null
var _transition_tween: Tween = null
var _empty_platform_tex: Texture2D = null
var _dialog_rig_home: Vector2 = Vector2.ZERO
var _dialog_voice: String = "nora"
var _dialog_mood: String = "neutral"
var _dialog_anim_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_rig_home = _dialog_rig.position
	_empty_platform_tex = _build_empty_platform_texture()

	_mode = RunState.cutscene_mode if RunState.cutscene_mode == "ending" else "intro"
	RunState.cutscene_mode = "intro"
	_steps = ENDING_STEPS if _mode == "ending" else INTRO_STEPS

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "CutsceneSfx"
	_sfx_player.bus = &"SFX"
	add_child(_sfx_player)

	if _btn_pause != null:
		_btn_pause.focus_mode = Control.FOCUS_NONE
		UiTheme.apply_alpha_click_mask(_btn_pause)
		_btn_pause.pressed.connect(_open_pause)
	if _btn_skip != null:
		_btn_skip.focus_mode = Control.FOCUS_NONE
		_btn_skip.pressed.connect(skip_cutscene)
	if _resume_btn != null:
		_resume_btn.pressed.connect(_close_pause)
	if _skip_pause_btn != null:
		_skip_pause_btn.pressed.connect(skip_cutscene)
	if _menu_btn != null:
		_menu_btn.pressed.connect(_on_back_to_menu)

	_start_cutscene_bgm()
	_advance_prompt.visible = false
	_dialog_rig.modulate.a = 0.0
	_show_step(0)


func _start_cutscene_bgm() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_bgm") and ResourceLoader.exists(CUTSCENE_BGM_PATH):
		var bgm := load(CUTSCENE_BGM_PATH) as AudioStream
		if bgm != null:
			audio.play_bgm(bgm, -9.0, 1.2, 1.2)


func _build_empty_platform_texture() -> Texture2D:
	# Frame strictly left of Nora's figure (x > 1380) at 16:9 so Scene 07 shows the empty platform.
	var atlas := AtlasTexture.new()
	atlas.atlas = TEX_CS_01
	atlas.region = Rect2(0.0, 310.0, 1368.0, 770.0)
	return atlas


func _scene_texture(scene_id: int) -> Texture2D:
	match scene_id:
		1:
			return TEX_CS_01
		2:
			return TEX_CS_02
		3:
			return TEX_CS_03
		4:
			return TEX_CS_04
		5:
			return TEX_CS_05
		6:
			return TEX_CS_06
		7:
			return TEX_CS_WIN
	return TEX_CS_01


func _process(delta: float) -> void:
	if _pause_popup != null and _pause_popup.visible:
		return

	if _shake_strength > 0.05:
		_shake_strength = maxf(0.0, _shake_strength - delta * 24.0)
		var off := Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		_art_viewport.position = off
		_dialog_rig.position = _dialog_rig_home + off * 0.45
	else:
		_art_viewport.position = Vector2.ZERO
		_dialog_rig.position = _dialog_rig_home

	if _flicker_active:
		_flicker_time += delta * 17.0
		var pulse := 0.84 + 0.16 * sin(_flicker_time) + 0.08 * sin(_flicker_time * 3.7)
		_art_curr.modulate = _base_art_tint * clampf(pulse, 0.72, 1.12)

	if not _is_ready_for_prompt():
		_advance_prompt.visible = false
	else:
		_advance_prompt.visible = true
		_prompt_time += delta * 5.0
		_advance_prompt.modulate.a = 0.55 + 0.45 * absf(sin(_prompt_time))

	if not _is_typing or _is_transitioning:
		CharacterVoiceUtil.apply_text_motion(_dialogue_text, _dialog_anim_time, _dialog_voice, _dialog_mood, false)
		return

	_dialog_anim_time += delta
	CharacterVoiceUtil.apply_text_motion(_dialogue_text, _dialog_anim_time, _dialog_voice, _dialog_mood, true)

	if _pause_timer > 0.0:
		_pause_timer -= delta
		return

	_char_timer -= delta
	while _is_typing and _char_timer <= 0.0:
		_shown_chars += 1
		_dialogue_text.visible_characters = _shown_chars
		if _shown_chars >= _total_visible_chars:
			_finish_typing()
			return
		var ch := _plain_text.substr(_shown_chars - 1, 1)
		_play_voice_blip(ch, _shown_chars)
		_char_timer += CharacterVoiceUtil.get_char_delay(_dialog_voice, _dialog_mood, ch)


func _is_ready_for_prompt() -> bool:
	return not _is_typing and not _is_transitioning and not _leaving


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_method("is_debug_open") and gs.is_debug_open():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _pause_popup.visible:
			_close_pause()
		else:
			_open_pause()
		return
	if _pause_popup.visible:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		advance()


func advance() -> void:
	if _leaving:
		return
	if _is_transitioning:
		_fast_forward_transition()
		return
	if _is_typing:
		_finish_typing()
		return
	_show_step(_step_index + 1)


func skip_cutscene() -> void:
	if _leaving:
		return
	if _pause_popup != null:
		_pause_popup.visible = false
	_finish_and_continue()


func get_mode() -> String:
	return _mode


func get_step_count() -> int:
	return _steps.size()


func get_current_step_index() -> int:
	return _step_index


func get_current_scene_id() -> int:
	return _current_scene_id


func _show_step(idx: int) -> void:
	if idx >= _steps.size():
		_finish_and_continue()
		return

	var prev_speaker := ""
	if _step_index >= 0 and _step_index < _steps.size():
		prev_speaker = String(_steps[_step_index].get("speaker", ""))

	_step_index = idx
	var step := _steps[idx]
	var scene_id := int(step.get("scene", 1))
	var scene_changed := scene_id != _current_scene_id

	if scene_changed:
		var prev_scene := _current_scene_id
		_current_scene_id = scene_id
		_play_scene_transition(prev_scene, scene_id, step, prev_speaker)
	else:
		_apply_step_dialogue(step, prev_speaker)


func _play_scene_transition(prev_scene: int, scene_id: int, step: Dictionary, prev_speaker: String) -> void:
	if _transition_tween != null:
		_transition_tween.kill()
	_is_transitioning = true
	_is_typing = false
	_advance_prompt.visible = false

	var cfg: Dictionary = SCENE_CONFIGS.get(scene_id, SCENE_CONFIGS[1])
	var transition_type := String(cfg.get("transition", "black_fade"))
	var next_tex := _scene_texture(scene_id)
	_base_art_tint = cfg.get("tint", Color.WHITE)
	_flicker_active = bool(cfg.get("flicker", false))

	if prev_scene == 0:
		_art_curr.texture = next_tex
		_art_curr.modulate = _base_art_tint
		_start_ken_burns(cfg)
		if _mode == "ending" and DisplayServer.get_name() != "headless":
			_play_blink_wake_up(step, prev_speaker)
			return
		_dark_wipe.color = Color(0.03, 0.02, 0.05, 1.0)
		_dark_wipe.visible = true
		_dialog_rig.modulate.a = 0.0
		_transition_tween = create_tween()
		_transition_tween.tween_property(_dark_wipe, "color:a", 0.0, 0.75).set_trans(Tween.TRANS_SINE)
		_transition_tween.parallel().tween_property(_dialog_rig, "modulate:a", 1.0, 0.45).set_delay(0.25)
		_transition_tween.finished.connect(func() -> void:
			_finish_scene_transition(step, prev_speaker)
		)
		return

	match transition_type:
		"cut_zoom":
			_play_sfx(SFX_BONG, -9.0, 0.85)
			_transition_tween = create_tween()
			_dark_wipe.color = Color(0.03, 0.02, 0.05, 0.0)
			_transition_tween.tween_property(_dark_wipe, "color:a", 0.85, 0.14)
			_transition_tween.tween_callback(func() -> void:
				_art_curr.texture = next_tex
				_art_curr.modulate = _base_art_tint
				_start_ken_burns(cfg)
			)
			_transition_tween.tween_property(_dark_wipe, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC)
			_transition_tween.finished.connect(func() -> void:
				_finish_scene_transition(step, prev_speaker)
			)
		"cross_fan":
			_play_sfx(SFX_CARD_FAN, -5.0, 1.0)
			_art_next.texture = next_tex
			_art_next.modulate = Color(_base_art_tint.r, _base_art_tint.g, _base_art_tint.b, 0.0)
			_art_next.scale = Vector2(1.06, 1.06)
			_art_next.position = Vector2.ZERO
			_art_next.visible = true
			_transition_tween = create_tween()
			_transition_tween.tween_property(_art_next, "modulate:a", 1.0, 0.36).set_trans(Tween.TRANS_QUAD)
			_transition_tween.parallel().tween_property(_art_next, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_QUAD)
			_transition_tween.finished.connect(func() -> void:
				_art_curr.texture = next_tex
				_art_curr.modulate = _base_art_tint
				_art_next.visible = false
				_start_ken_burns(cfg)
				_finish_scene_transition(step, prev_speaker)
			)
		"eye_glint":
			_play_sfx(SFX_SWISH, -4.0, 0.82)
			_flash_overlay.color = Color(0.76, 0.30, 1.0, 0.0)
			_transition_tween = create_tween()
			_transition_tween.tween_property(_flash_overlay, "color:a", 0.65, 0.12)
			_transition_tween.tween_callback(func() -> void:
				_art_curr.texture = next_tex
				_art_curr.modulate = _base_art_tint
				_start_ken_burns(cfg)
			)
			_transition_tween.tween_property(_flash_overlay, "color:a", 0.0, 0.40).set_trans(Tween.TRANS_EXPO)
			_transition_tween.finished.connect(func() -> void:
				_finish_scene_transition(step, prev_speaker)
			)
		"flash_warp":
			_play_sfx(SFX_IMPACT, -7.0, 0.78)
			_flash_overlay.color = Color(0.92, 0.72, 1.0, 0.0)
			_dark_wipe.color = Color(0.03, 0.01, 0.06, 0.0)
			_transition_tween = create_tween()
			_transition_tween.tween_property(_flash_overlay, "color:a", 0.92, 0.14)
			_transition_tween.tween_property(_dark_wipe, "color:a", 1.0, 0.18)
			_transition_tween.tween_callback(func() -> void:
				_flash_overlay.color.a = 0.0
				_art_curr.texture = next_tex
				_art_curr.modulate = _base_art_tint
				_start_ken_burns(cfg)
			)
			_transition_tween.tween_interval(0.18)
			_transition_tween.tween_property(_dark_wipe, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
			_transition_tween.finished.connect(func() -> void:
				_finish_scene_transition(step, prev_speaker)
			)
		"table_slam":
			_play_sfx(SFX_IMPACT, -8.0, 1.05)
			_transition_tween = create_tween()
			_dark_wipe.color = Color(0.02, 0.01, 0.04, 0.0)
			_transition_tween.tween_property(_dark_wipe, "color:a", 0.75, 0.12)
			_transition_tween.tween_callback(func() -> void:
				_art_curr.texture = next_tex
				_art_curr.modulate = _base_art_tint
				_start_ken_burns(cfg)
			)
			_transition_tween.tween_property(_dark_wipe, "color:a", 0.0, 0.25).set_trans(Tween.TRANS_BACK)
			_transition_tween.finished.connect(func() -> void:
				_finish_scene_transition(step, prev_speaker)
			)
		_:
			_transition_tween = create_tween()
			_dark_wipe.color = Color(0.02, 0.01, 0.04, 0.0)
			_transition_tween.tween_property(_dark_wipe, "color:a", 1.0, 0.38)
			_transition_tween.tween_callback(func() -> void:
				_art_curr.texture = next_tex
				_art_curr.modulate = _base_art_tint
				_start_ken_burns(cfg)
			)
			_transition_tween.tween_interval(0.12)
			_transition_tween.tween_property(_dark_wipe, "color:a", 0.0, 0.52).set_trans(Tween.TRANS_SINE)
			_transition_tween.finished.connect(func() -> void:
				_finish_scene_transition(step, prev_speaker)
			)


func _play_blink_wake_up(step: Dictionary, prev_speaker: String) -> void:
	_dark_wipe.color.a = 0.0
	_dialog_rig.modulate.a = 0.0
	var half_h := maxf(360.0, size.y * 0.5)
	_upper_lid.visible = true
	_lower_lid.visible = true
	_upper_lid.position.y = 0.0
	_lower_lid.position.y = half_h
	_transition_tween = create_tween()
	_transition_tween.tween_interval(0.16)
	# First heavy blink slit
	_transition_tween.tween_property(_upper_lid, "position:y", -half_h * 0.34, 0.24).set_trans(Tween.TRANS_SINE)
	_transition_tween.parallel().tween_property(_lower_lid, "position:y", half_h + half_h * 0.34, 0.24).set_trans(Tween.TRANS_SINE)
	_transition_tween.tween_property(_upper_lid, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD)
	_transition_tween.parallel().tween_property(_lower_lid, "position:y", half_h, 0.16).set_trans(Tween.TRANS_QUAD)
	_transition_tween.tween_interval(0.10)
	# Second clearer blink
	_transition_tween.tween_property(_upper_lid, "position:y", -half_h * 0.65, 0.26).set_trans(Tween.TRANS_SINE)
	_transition_tween.parallel().tween_property(_lower_lid, "position:y", half_h + half_h * 0.65, 0.26).set_trans(Tween.TRANS_SINE)
	_transition_tween.tween_property(_upper_lid, "position:y", -half_h * 0.12, 0.13).set_trans(Tween.TRANS_QUAD)
	_transition_tween.parallel().tween_property(_lower_lid, "position:y", half_h + half_h * 0.12, 0.13).set_trans(Tween.TRANS_QUAD)
	# Wide open wake-up
	_transition_tween.tween_property(_upper_lid, "position:y", -half_h - 10.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition_tween.parallel().tween_property(_lower_lid, "position:y", half_h * 2.0 + 10.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition_tween.parallel().tween_property(_dialog_rig, "modulate:a", 1.0, 0.35).set_delay(0.18)
	_transition_tween.finished.connect(func() -> void:
		_upper_lid.visible = false
		_lower_lid.visible = false
		_finish_scene_transition(step, prev_speaker)
	)


func _finish_scene_transition(step: Dictionary, prev_speaker: String) -> void:
	_is_transitioning = false
	_dark_wipe.color.a = 0.0
	if _upper_lid != null:
		_upper_lid.visible = false
	if _lower_lid != null:
		_lower_lid.visible = false
	_art_next.visible = false
	_apply_step_dialogue(step, prev_speaker)


func _fast_forward_transition() -> void:
	if _transition_tween != null:
		_transition_tween.kill()
		_transition_tween = null
	var cfg: Dictionary = SCENE_CONFIGS.get(_current_scene_id, SCENE_CONFIGS[1])
	_art_curr.texture = _scene_texture(_current_scene_id)
	_art_curr.modulate = _base_art_tint
	_art_next.visible = false
	_flash_overlay.color.a = 0.0
	_dark_wipe.color.a = 0.0
	_dialog_rig.modulate.a = 1.0
	_start_ken_burns(cfg)
	var step := _steps[_step_index]
	var prev_speaker := String(_steps[_step_index - 1].get("speaker", "")) if _step_index > 0 else ""
	_finish_scene_transition(step, prev_speaker)


func _start_ken_burns(cfg: Dictionary) -> void:
	if _cam_tween != null:
		_cam_tween.kill()
	var z0 := float(cfg.get("zoom_from", 1.04))
	var z1 := float(cfg.get("zoom_to", 1.0))
	var p0: Vector2 = cfg.get("pan_from", Vector2.ZERO)
	var p1: Vector2 = cfg.get("pan_to", Vector2.ZERO)
	_art_curr.scale = Vector2(z0, z0)
	_art_curr.position = p0
	_cam_tween = create_tween()
	_cam_tween.set_parallel(true)
	_cam_tween.tween_property(_art_curr, "scale", Vector2(z1, z1), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(_art_curr, "position", p1, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _apply_step_dialogue(step: Dictionary, prev_speaker: String) -> void:
	var speaker := String(step.get("speaker", "Nora"))
	var voice := String(step.get("voice", "nora"))
	var bbcode := String(step.get("text", ""))

	_speaker_label.text = speaker.to_upper()
	var is_magician := voice == "magician"
	var badge_sb := _speaker_badge.get_theme_stylebox("panel") as StyleBoxFlat
	if badge_sb != null:
		badge_sb.bg_color = Color(0.08, 0.03, 0.14, 1.0) if is_magician else Color(0.04, 0.04, 0.05, 1.0)
		badge_sb.border_color = Color(0.75, 0.18, 1.0, 1.0) if is_magician else Color(1.0, 0.85, 0.42, 1.0)
	_speaker_label.add_theme_color_override("font_color", Color(0.88, 0.68, 1.0, 1.0) if is_magician else Color(1.0, 0.96, 0.88, 1.0))

	if speaker != prev_speaker or _dialog_rig.modulate.a < 0.99:
		_dialog_rig.modulate.a = 1.0
		_dialog_rig.scale = Vector2(0.985, 0.985)
		_speaker_badge.scale = Vector2(0.86, 0.86)
		var punch := create_tween().set_parallel(true)
		punch.tween_property(_dialog_rig, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		punch.tween_property(_speaker_badge, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if step.has("flash"):
		var fc: Color = step["flash"]
		_flash_overlay.color = fc
		var ftw := create_tween()
		ftw.tween_property(_flash_overlay, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD)

	if step.has("shake"):
		_shake_strength = maxf(_shake_strength, float(step["shake"]))

	_dialogue_text.text = bbcode
	_plain_text = _dialogue_text.get_parsed_text()
	_dialog_voice = voice
	_dialog_mood = CharacterVoiceUtil.resolve_mood(voice, String(step.get("mood", "neutral")), _plain_text)
	_dialog_anim_time = 0.0
	_total_visible_chars = _plain_text.length()
	_shown_chars = 0
	_char_timer = 0.0
	_pause_timer = 0.0
	_dialogue_text.visible_characters = 0
	_is_typing = _total_visible_chars > 0
	_advance_prompt.visible = not _is_typing


func _finish_typing() -> void:
	_is_typing = false
	_shown_chars = _total_visible_chars
	_dialogue_text.visible_characters = -1
	CharacterVoiceUtil.apply_text_motion(_dialogue_text, _dialog_anim_time, _dialog_voice, _dialog_mood, false)
	_prompt_time = 0.0
	_advance_prompt.visible = true


func _play_voice_blip(ch: String, char_idx: int) -> void:
	if not CharacterVoiceUtil.should_play_blip(_dialog_voice, _dialog_mood, char_idx, ch):
		return
	var progress := float(char_idx) / float(maxi(_total_visible_chars, 1))
	CharacterVoiceUtil.play_syllable(_sfx_player, _dialog_voice, _plain_text, progress, 0.0, _dialog_mood)


func _play_sfx(stream: AudioStream, vol_db: float, pitch: float) -> void:
	if _sfx_player == null or stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = vol_db
	_sfx_player.pitch_scale = pitch
	_sfx_player.play()


func _open_pause() -> void:
	if _leaving or _pause_popup == null:
		return
	_pause_popup.visible = true
	if _resume_btn != null:
		_resume_btn.grab_focus()


func _close_pause() -> void:
	if _pause_popup != null:
		_pause_popup.visible = false
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()


func _on_back_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = false
	RunState.endless_just_unlocked = false
	RunState.end_enemy_name = ""
	RunState.tutorial_prompt_pending = false
	if _pause_popup != null:
		_pause_popup.visible = false
	_go_to_scene(MENU_SCENE_PATH)


func _finish_and_continue() -> void:
	if _leaving:
		return
	_leaving = true
	if _transition_tween != null:
		_transition_tween.kill()
	if _cam_tween != null:
		_cam_tween.kill()
	if _mode == "ending":
		RunState.end_screen_mode = "victory"
		RunState.tutorial_prompt_pending = false
		_go_to_scene(END_SCREEN_SCENE_PATH, WIN_CHECKER_COLOR)
	else:
		RunState.tutorial_prompt_pending = true
		_go_to_scene(MAIN_SCENE_PATH, Color.BLACK)


func _go_to_scene(scene_path: String, fill_color: Color = Color.BLACK) -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(scene_path, 0.34, fill_color)
	else:
		get_tree().change_scene_to_file(scene_path)
