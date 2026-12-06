extends Control

## Battle & Shop controller wired to the 720p tabletop art scene (scenes/main.tscn).

const START_MENU_SCENE_PATH := "res://scenes/start_menu.tscn"
const CUTSCENE_SCENE_PATH := "res://scenes/intro_cutscene.tscn"
const SHOP_SCENE_PATH := "res://scenes/shop.tscn"
const END_SCREEN_SCENE_PATH := "res://scenes/end_screen.tscn"
const CharacterVoiceUtil := preload("res://scripts/audio/character_voice.gd")
const ShopTooltipUtil := preload("res://scripts/ui/shop_tooltip.gd")
const TutorialOverlayType := preload("res://scripts/ui/tutorial_overlay.gd")

const TEX_EH_ROCK := preload("res://assets/characters/hands/enemy/enemy_hand_rock.png")
const TEX_EH_SCISSOR := preload("res://assets/characters/hands/enemy/enemy_hand_scissors.png")
const TEX_EH_PAPER := preload("res://assets/characters/hands/enemy/enemy_hand_paper.png")

const MC_PORTRAITS := {
	"neutral": preload("res://assets/characters/portraits/mc_neutral.png"),
	"happy": preload("res://assets/characters/portraits/mc_happy.png"),
	"smug": preload("res://assets/characters/portraits/mc_smug.png"),
	"shock": preload("res://assets/characters/portraits/mc_shock.png"),
}
const ENEMY_PORTRAITS := {
	"bruiser": {
		"neutral": preload("res://assets/characters/portraits/bruiser_neutral.png"),
		"smug": preload("res://assets/characters/portraits/bruiser_smug.png"),
		"hurt": preload("res://assets/characters/portraits/bruiser_hurt.png"),
	},
	"tailor": {
		"neutral": preload("res://assets/characters/portraits/tailor_neutral.png"),
		"smug": preload("res://assets/characters/portraits/tailor_smug.png"),
		"hurt": preload("res://assets/characters/portraits/tailor_hurt.png"),
	},
	"stamper": {
		"neutral": preload("res://assets/characters/portraits/stamper_neutral.png"),
		"smug": preload("res://assets/characters/portraits/stamper_smug.png"),
		"hurt": preload("res://assets/characters/portraits/stamper_hurt.png"),
	},
	"mimic": {
		"neutral": preload("res://assets/characters/portraits/mimic_neutral.png"),
		"smug": preload("res://assets/characters/portraits/mimic_smug.png"),
		"hurt": preload("res://assets/characters/portraits/mimic_hurt.png"),
	},
	"gambler": {
		"neutral": preload("res://assets/characters/portraits/gambler_neutral.png"),
		"smug": preload("res://assets/characters/portraits/gambler_smug.png"),
		"hurt": preload("res://assets/characters/portraits/gambler_hurt.png"),
	},
	"judge": {
		"neutral": preload("res://assets/characters/portraits/judge_neutral.png"),
		"smug": preload("res://assets/characters/portraits/judge_smug.png"),
		"hurt": preload("res://assets/characters/portraits/judge_hurt.png"),
	},
	"magician": {
		"neutral": preload("res://assets/characters/portraits/magician_neutral.png"),
		"smug": preload("res://assets/characters/portraits/magician_smug.png"),
		"hurt": preload("res://assets/characters/portraits/magician_hurt.png"),
	},
}

const TEX_FX_EXCLAIM := preload("res://assets/ui/fx/fx_exclaim.png")
const TEX_FX_GLOOM := preload("res://assets/ui/fx/fx_gloom.png")

const TEX_HEART_FULL := preload("res://assets/ui/icons/icon_heart_full.png")
const TEX_HEART_BROKEN := preload("res://assets/ui/icons/icon_heart_broken.png")
const TEX_ICO_ROCK := preload("res://assets/ui/icons/icon_rock.png")
const TEX_ICO_SCISSOR := preload("res://assets/ui/icons/icon_scissors.png")
const TEX_ICO_PAPER := preload("res://assets/ui/icons/icon_paper.png")

const TEX_STAGE_1 := preload("res://assets/ui/cards/card_stage_1of3.png")
const TEX_STAGE_2 := preload("res://assets/ui/cards/card_stage_2of3.png")
const TEX_STAGE_3 := preload("res://assets/ui/cards/card_stage_3of3.png")
const TEX_TURN_PLAYER := preload("res://assets/ui/cards/card_turn_player.png")
const TEX_TURN_ENEMY := preload("res://assets/ui/cards/card_turn_enemy.png")
const TEX_BELL_IDLE := preload("res://assets/ui/icons/icon_bell_idle.png")
const TEX_BELL_RANG := preload("res://assets/ui/icons/icon_bell_rang.png")
const SFX_LAW_FLIP := preload("res://assets/audio/sfx/swich_gesture.wav")
const SFX_LAW_BREAK := preload("res://assets/audio/sfx/574821__wenpire__slash1.ogg")
const SFX_LAW_BONG := preload("res://assets/audio/sfx/bong_001.ogg")

const LAYER_TITLES := ["1 - Limbo", "2 - Lust", "3 - Gluttony", "4 - Greed", "5 - Wrath", "Endless"]

const PLAYER_HAND_READY_Y := 450.0
const PLAYER_HAND_HIDDEN_Y := 760.0
const PLAYER_HAND_PULL_Y := 494.0
const PLAYER_HAND_CLASH_Y := 406.0
const HAND_TAPER_PARAMS := {
	GameTypes.Gesture.ROCK: {"cx": 0.528, "scale": 1.58},
	GameTypes.Gesture.PAPER: {"cx": 0.502, "scale": 1.66},
	GameTypes.Gesture.SCISSORS: {"cx": 0.485, "scale": 1.68},
}
const ENEMY_HAND_HIDDEN_Y := -290.0
const ENEMY_HAND_CLASH_Y := -18.0
const AVATAR_RED_FLASH := Color(1.0, 0.25, 0.25, 1.0)
const AVATAR_GREEN_FLASH := Color(0.30, 1.0, 0.45, 1.0)
const HAND_WIN_FLASH := Color(1.16, 1.09, 0.78, 1.0)
const DIAL_ICON_SELECTED_SCALE := Vector2(1.12, 1.12)
const DIAL_ICON_LOCKED_TINT := Color(0.36, 0.33, 0.40, 0.85)
const DIAL_ICON_PULSE_SCALE := Vector2(1.30, 1.30)

var run_state: RunState = RunState.new()
var combat: CombatEngine = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var selected_gesture: GameTypes.Gesture = GameTypes.Gesture.ROCK
var _last_enemy_id: String = ""
var _resolving_turn: bool = false
var _char_transitioning: bool = false
var _skip_transition_hold: bool = false
var _leaving: bool = false
var _clash_tween: Tween = null
var _char_transition_tween: Tween = null
var _hand_intro_tween: Tween = null
var _hand_pose_tween: Tween = null
var _hand_hurt_tween: Tween = null
var _impact_tween: Tween = null
var _dial_fade_tween: Tween = null
var _dial_shake_tween: Tween = null
var _impact_seq: int = 0
var _turn_seq: int = 0
var _char_transition_seq: int = 0
var _bell_ring_seq: int = 0
var _enemy_box_home_pos: Vector2 = Vector2.ZERO
var _speech_bubble_home_pos: Vector2 = Vector2.ZERO
var _portrait_base_pos: Dictionary = {}
var _portrait_tweens: Dictionary = {}
var _last_avatar_fx: Dictionary = {}
var _dial_icon_tweens: Dictionary = {}
var _dial_icon_fx_tweens: Dictionary = {}
var _dial_icon_base_pos: Dictionary = {}
var _dial_icon_targets: Dictionary = {}
var _last_dial_icon_fx: Dictionary = {}
var _voice_player: AudioStreamPlayer
var _law_sfx_player: AudioStreamPlayer
var _law_sfx_chime: AudioStreamPlayer
var _law_tween: Tween = null
var _last_boss_law_fx: String = ""
var _quip_state: Dictionary = {}
var _hand_tex_cache_glove: String = ""
var _hand_tex_cache: Dictionary = {}
var _ring_tex_cache: Dictionary = {}
var _last_displayed_coins: int = -1
var _battle_tooltip: ShopTooltipUtil
var _tooltip_owner: Control = null
var _medic_exclude_badge: PanelContainer = null
var _medic_exclude_lbl: Label = null
var displayed_medic_excluded_gesture: int = -1

@onready var _tabletop_area: Control = %TabletopArea
@onready var _law_dial: Control = %LawDial
@onready var _triangle_visuals: Control = %TriangleVisuals
@onready var _arrow_group: Control = %ArrowGroup
@onready var _arrow_sp: TextureRect = %ArrowSP
@onready var _arrow_pr: TextureRect = %ArrowPR
@onready var _arrow_rs: TextureRect = %ArrowRS
@onready var _icon_top_paper: TextureRect = %IconTopPaper
@onready var _icon_right_rock: TextureRect = %IconRightRock
@onready var _icon_left_scissors: TextureRect = %IconLeftScissors
@onready var _paper_lock_mark: Control = %PaperLockMark
@onready var _rock_lock_mark: Control = %RockLockMark
@onready var _scissors_lock_mark: Control = %ScissorsLockMark
@onready var _broken_edge_icon: TextureRect = %BrokenEdgeIcon
@onready var _dial_flash: Polygon2D = %DialFlash
@onready var _dial_result_lbl: Label = %DialResultLabel
@onready var _dial_sub_lbl: Label = %DialSubLabel
@onready var _magician_btn: Button = %MagicianBtn
@onready var _enemy_hand: TextureRect = %EnemyHand
@onready var _player_hand: Control = %PlayerHand
@onready var _hand_visual: Control = %HandVisual
@onready var _base_hand: TextureRect = %BaseHand
@onready var _ring_overlays: Array[TextureRect] = [
	%RingOverlay0, %RingOverlay1, %RingOverlay2, %RingOverlay3, %RingOverlay4
]

@onready var _btn_pause: TextureButton = %BtnPause
@onready var _player_box: Control = %PlayerBox
@onready var _player_portrait_frame: PanelContainer = %PortraitFrame
@onready var _player_portrait: TextureRect = %PlayerPortrait
@onready var _hp_bar: ProgressBar = %PlayerHpBar
@onready var _player_hp_graphic: ColorRect = %PlayerHpGraphic
@onready var _hp_val_lbl: Label = %PlayerHpLabel
@onready var _heart_icons: Array[TextureRect] = [%Heart0, %Heart1, %Heart2]

@onready var _enemy_quip_lbl: Label = %EnemyQuipLabel
@onready var _enemy_portrait_frame: PanelContainer = %EnemyPortraitFrame
@onready var _enemy_portrait_btn: TextureButton = %EnemyPortraitBtn
@onready var _enemy_fx_icon: TextureRect = %EnemyFxIcon
@onready var _enemy_name_lbl: Label = %EnemyNameLabel
@onready var _enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var _enemy_hp_graphic: ColorRect = %EnemyHpGraphic
@onready var _enemy_hp_lbl: Label = %EnemyHpLabel
@onready var _bag_container: HBoxContainer = %BagContainer
@onready var _enemy_curse_row: HBoxContainer = %EnemyCurseRow
@onready var _card_enemy_box: Control = %CardEnemyBox
@onready var _speech_bubble: Control = %SpeechBubble
@onready var _card_stage_box: TextureRect = %CardStageBox
@onready var _layer_title_lbl: Label = %LayerTitleLabel
@onready var _card_turn: TextureRect = %CardTurn
@onready var _coins_lbl: Label = %CoinsLabel
@onready var _bell_btn: TextureButton = %BellBtn
@onready var _bell_hint_lbl: Label = %BellHintLabel

@onready var _tutorial_overlay: TutorialOverlayType = %TutorialOverlay
@onready var _pause_popup: ColorRect = %PausePopup
@onready var _resume_btn: DialogButton = %ResumeBtn
@onready var _restart_btn: DialogButton = %RestartBtn
@onready var _menu_btn: DialogButton = %MenuBtn


func _ready() -> void:
	rng.randomize()
	_portrait_base_pos[_player_portrait_frame] = _player_portrait_frame.position
	_portrait_base_pos[_enemy_portrait_frame] = _enemy_portrait_frame.position
	_enemy_box_home_pos = _card_enemy_box.position
	_speech_bubble_home_pos = _speech_bubble.position
	_card_enemy_box.pivot_offset = _card_enemy_box.size * 0.5
	_speech_bubble.pivot_offset = _speech_bubble.size * 0.5
	_card_stage_box.pivot_offset = _card_stage_box.size * 0.5
	for entry in _dial_gesture_slots():
		var icon: TextureRect = entry["icon"]
		_dial_icon_base_pos[icon] = icon.position
	UiTheme.apply_alpha_click_mask(_btn_pause)
	UiTheme.apply_alpha_click_mask(_bell_btn)
	_ensure_medic_exclude_badge()
	_bell_btn.focus_mode = Control.FOCUS_NONE
	_btn_pause.focus_mode = Control.FOCUS_NONE
	_enemy_portrait_btn.focus_mode = Control.FOCUS_NONE
	_magician_btn.focus_mode = Control.FOCUS_NONE
	_setup_modal_focus_navigation()
	var audio := _get_audio()
	if audio != null:
		audio.mark_skip_auto_click(_bell_btn)
		audio.mark_skip_auto_click(_enemy_portrait_btn)
		audio.mark_skip_auto_click(_magician_btn)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "EnemyVoice"
	_voice_player.bus = &"SFX"
	add_child(_voice_player)
	_law_sfx_player = AudioStreamPlayer.new()
	_law_sfx_player.name = "LawCuePrimary"
	_law_sfx_player.bus = &"SFX"
	add_child(_law_sfx_player)
	_law_sfx_chime = AudioStreamPlayer.new()
	_law_sfx_chime.name = "LawCueChime"
	_law_sfx_chime.bus = &"SFX"
	add_child(_law_sfx_chime)
	_battle_tooltip = ShopTooltipUtil.new()
	_battle_tooltip.name = "BattleTooltip"
	add_child(_battle_tooltip)
	_player_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_name_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	_connect_signals()

	if RunState.active_run != null:
		run_state = RunState.active_run
		RunState.active_run = null
		RunState.pending_endless_start = false
		_start_next_battle()
		_maybe_start_battle_tutorial()
		return
	if RunState.pending_load_from_save:
		RunState.pending_load_from_save = false
		RunState.pending_endless_start = false
		var loaded := run_state.load_from_disk()
		if loaded["ok"]:
			if loaded["in_shop"]:
				_go_to_shop()
			else:
				_start_next_battle()
			return
	if RunState.pending_endless_start:
		RunState.pending_endless_start = false
		_start_new_run(true)
		return
	_start_new_run(false)
	_maybe_start_battle_tutorial()


func _process(delta: float) -> void:
	if _pause_popup.visible or _leaving:
		return
	var voice_id := combat.enemy_def.id if combat != null and combat.enemy_def != null else "bruiser"
	CharacterVoiceUtil.tick_bubble(delta, _quip_state, _enemy_quip_lbl, _voice_player, voice_id)


func _speak_enemy_quip(text: String, mood: String = "neutral") -> void:
	var voice_id := combat.enemy_def.id if combat != null and combat.enemy_def != null else "bruiser"
	CharacterVoiceUtil.start_bubble(_quip_state, _enemy_quip_lbl, text, mood, voice_id)
func _connect_signals() -> void:
	_btn_pause.pressed.connect(func() -> void:
		if _is_turn_busy() or _is_leaving_or_transitioning():
			return
		_open_pause_popup()
	)
	_resume_btn.pressed.connect(func() -> void:
		if _is_leaving_or_transitioning():
			return
		_close_pause_popup()
	)
	_restart_btn.pressed.connect(func() -> void:
		if _is_leaving_or_transitioning():
			return
		var keep_endless := run_state.endless_mode
		_close_pause_popup()
		_start_new_run(keep_endless)
	)
	_menu_btn.pressed.connect(_on_menu_pressed)
	_enemy_portrait_btn.pressed.connect(_on_poke_enemy)
	_enemy_portrait_btn.mouse_entered.connect(func() -> void: _show_enemy_tooltip(_enemy_portrait_btn))
	_enemy_portrait_btn.mouse_exited.connect(func() -> void: _hide_tooltip_for(_enemy_portrait_btn))
	_enemy_name_lbl.mouse_entered.connect(func() -> void: _show_enemy_tooltip(_enemy_name_lbl))
	_enemy_name_lbl.mouse_exited.connect(func() -> void: _hide_tooltip_for(_enemy_name_lbl))
	_player_box.mouse_entered.connect(_show_player_tooltip)
	_player_box.mouse_exited.connect(func() -> void: _hide_tooltip_for(_player_box))
	_bell_btn.pressed.connect(_on_bell_pressed)
	_bell_btn.mouse_entered.connect(func() -> void:
		_bell_btn.scale = Vector2(1.05, 1.05)
		_show_bell_tooltip()
	)
	_bell_btn.mouse_exited.connect(func() -> void:
		_bell_btn.scale = Vector2.ONE
		_hide_tooltip_for(_bell_btn)
	)
	_magician_btn.pressed.connect(_on_magician_flip_pressed)
	_hp_bar.value_changed.connect(func(_v: float) -> void: _sync_hp_bar_shader(_hp_bar, _player_hp_graphic))
	_enemy_hp_bar.value_changed.connect(func(_v: float) -> void: _sync_hp_bar_shader(_enemy_hp_bar, _enemy_hp_graphic))


func _unhandled_input(event: InputEvent) -> void:
	if _is_leaving_or_transitioning():
		return
	if event is InputEventKey and event.pressed and not event.echo and not _has_shortcut_modifier(event) and event.keycode == KEY_ESCAPE:
		if not _resolving_turn and not _char_transitioning:
			if _pause_popup.visible:
				_close_pause_popup()
			else:
				_open_pause_popup()
			_mark_input_handled()
		return

	if _char_transitioning and not _pause_popup.visible:
		var is_skip_key: bool = (event is InputEventKey and event.pressed and not event.echo and not _has_shortcut_modifier(event) and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])
		var is_skip_click: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
		if is_skip_key or is_skip_click:
			if bool(_quip_state.get("active", false)):
				CharacterVoiceUtil.finish_bubble(_quip_state, _enemy_quip_lbl)
			else:
				_skip_transition_hold = true
			_mark_input_handled()
		return

	if _pause_popup.visible or _is_turn_busy():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if _has_shortcut_modifier(event):
			return
		match event.keycode:
			KEY_1, KEY_KP_1:
				_select_gesture(GameTypes.Gesture.ROCK)
				_mark_input_handled()
			KEY_2, KEY_KP_2:
				_select_gesture(GameTypes.Gesture.SCISSORS)
				_mark_input_handled()
			KEY_3, KEY_KP_3:
				_select_gesture(GameTypes.Gesture.PAPER)
				_mark_input_handled()
			KEY_RIGHT:
				_cycle_gesture(1)
				_mark_input_handled()
			KEY_LEFT:
				_cycle_gesture(-1)
				_mark_input_handled()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				_on_bell_pressed()
				_mark_input_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_RIGHT:
			_cycle_gesture(1)
			_mark_input_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_gesture(-1)
			_mark_input_handled()


static func _has_shortcut_modifier(event: InputEventKey) -> bool:
	return event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed


func _mark_input_handled() -> void:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _get_audio() -> Node:
	return get_node_or_null("/root/AudioManager")


func _is_turn_busy() -> bool:
	return _resolving_turn or _char_transitioning or (_tutorial_overlay != null and _tutorial_overlay.is_open())


func _maybe_start_battle_tutorial() -> void:
	if not RunState.tutorial_prompt_pending or _tutorial_overlay == null:
		return
	_hide_tooltip()
	RunState.tutorial_prompt_pending = false
	var steps: Array[Dictionary] = [
		{
			"nodes": [_law_dial],
			"pad": 12.0,
			"anchor": "top_left",
			"mood": "mystery",
			"text": "Lihat [color=#7C00C8]roda di tengah[/color] ini. Kertas bungkus Batu, Batu pecahin Gunting, Gunting potong Kertas. Pilih gesturmu pakai [color=#7C00C8]angka 1 sampai 3[/color], [color=#7C00C8]tombol panah[/color], atau [color=#7C00C8]scroll wheel mouse-mu[/color].",
		},
		{
			"nodes": [_card_enemy_box],
			"pad": 10.0,
			"anchor": "bottom_mid",
			"mood": "mystery",
			"text": "Di kanan atas ada [color=#7C00C8]HP lawan[/color] sama [color=#7C00C8]isi kantongnya[/color]. Hitung dulu apa yang tersisa di kantong itu sebelum kamu nebak langkah.",
		},
		{
			"nodes": [_card_enemy_box, _card_stage_box],
			"pad": 10.0,
			"anchor": "top_center",
			"mood": "mystery",
			"text": "Di tiap laga berikutnya, kamu bakal ketemu [color=#7C00C8]lawan baru[/color] dengan trik beda. Amati [color=#7C00C8]pola langkahnya[/color], dan arahkan kursor ke potret lawan buat cek [color=#7C00C8]aturan khusus[/color] mereka.",
		},
		{
			"nodes": [_player_box],
			"pad": 10.0,
			"anchor": "top_center",
			"mood": "mystery",
			"text": "Kiri bawah ini [color=#7C00C8]HP[/color] sama [color=#7C00C8]tiga nyawamu[/color]. Kalau HP habis, satu hati pecah tapi HP balik penuh lagi. Oh iya, [color=#7C00C8]sarung tanganmu[/color] itu punya efek khusus juga, tapi santai aja, nanti aku jelasin pas udah sampai di toko.",
		},
		{
			"nodes": [_coins_lbl, _bell_btn],
			"pad": 14.0,
			"anchor": "bottom_left",
			"mood": "smug",
			"text": "Kalau sudah siap, tekan [color=#7C00C8]bel[/color] di kanan bawah atau pencet [color=#7C00C8]Spasi[/color]. Menang adu tangan ngasih kamu [color=#7C00C8]koin[/color] buat belanja nanti.",
		},
	]
	_tutorial_overlay.start_prompt_and_steps(
		steps,
		func() -> void:
			run_state.tutorial_active = true
			run_state.save_to_disk(false)
			_sync_magician_btn(),
		func() -> void:
			run_state.tutorial_active = false
			run_state.tutorial_shop_done = true
			run_state.save_to_disk(false)
	)
	_sync_magician_btn()


func _start_new_run(endless: bool = false) -> void:
	RunState.pending_endless_start = false
	if endless:
		run_state.reset_endless_run()
	else:
		run_state.reset_run()
	_last_enemy_id = ""
	_last_displayed_coins = -1
	_leaving = false
	if _tutorial_overlay != null:
		_tutorial_overlay.close_immediate()
	_close_pause_popup()
	_start_next_battle()


func _start_next_battle(from_char_transition: bool = false) -> void:
	var preserved_seq := _char_transition_seq
	_kill_battle_tweens()
	if from_char_transition:
		_char_transition_seq = preserved_seq
		_char_transitioning = true
	_resolving_turn = false
	_leaving = false
	_bell_hint_lbl.text = "[SPASI]"
	_bell_btn.modulate = Color.WHITE
	_bell_btn.tooltip_text = ""
	_hide_tooltip()

	var enc := run_state.current_encounter_type()
	var enemy_id := _pick_enemy_id(enc)
	var curses := _roll_curses(run_state.layer, enc)

	combat = CombatEngine.new(run_state, enemy_id, run_state.layer, enc, curses, rng)
	selected_gesture = GameTypes.Gesture.ROCK
	_impact_seq += 1
	_turn_seq += 1
	_bell_ring_seq += 1
	_bell_btn.texture_normal = TEX_BELL_IDLE
	_bell_btn.scale = Vector2.ONE
	_enemy_fx_icon.visible = false
	_dial_result_lbl.visible = false
	_dial_sub_lbl.visible = false
	_triangle_visuals.modulate.a = 1.0
	_last_boss_law_fx = ""
	_law_dial.rotation = 0.0
	_law_dial.scale = Vector2.ONE
	_broken_edge_icon.pivot_offset = Vector2(9.0, 64.0)
	_broken_edge_icon.scale = Vector2.ONE
	_reset_dial_gesture_icons()
	_card_turn.texture = TEX_TURN_PLAYER
	var intro_quip := _pick_quip("intro", "...")
	if not from_char_transition:
		_speak_enemy_quip(intro_quip, "intro")
	else:
		_enemy_quip_lbl.text = ""
		CharacterVoiceUtil.finish_bubble(_quip_state, _enemy_quip_lbl)
	_reset_avatar_feedback(_player_portrait_frame, _player_portrait)
	_reset_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn)
	_set_enemy_portrait_state("neutral")
	_set_player_portrait_state("neutral")

	_enemy_hand.visible = false
	_enemy_hand.position.y = ENEMY_HAND_HIDDEN_Y
	_sync_player_hand_pose()
	if DisplayServer.get_name() != "headless":
		_player_hand.position.y = PLAYER_HAND_HIDDEN_Y
		_hand_intro_tween = create_tween()
		_hand_intro_tween.tween_property(_player_hand, "position:y", PLAYER_HAND_READY_Y, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_player_hand.position.y = PLAYER_HAND_READY_Y

	if combat.battle_over and not combat.player_won_battle:
		_go_to_game_over()
		return
	var audio := _get_audio()
	if audio != null:
		audio.play_character_bgm(combat.enemy_def.id)
	run_state.save_to_disk(false)
	_refresh_all()
	if from_char_transition and DisplayServer.get_name() != "headless":
		_play_character_enter_transition(preserved_seq, intro_quip)


func _pick_enemy_id(enc: GameTypes.EncounterType) -> String:
	if enc == GameTypes.EncounterType.BOSS:
		if run_state != null and not run_state.endless_mode and run_state.layer == 5:
			return "magician"
		return "judge"
	var pool: Array = GameCatalog.regular_enemies()
	var candidates: Array[String] = []
	for e in pool:
		if e.id != _last_enemy_id:
			candidates.append(e.id)
	var chosen: String = candidates[rng.randi_range(0, candidates.size() - 1)]
	_last_enemy_id = chosen
	return chosen


func _roll_curses(layer: int, enc: GameTypes.EncounterType) -> Array[String]:
	var count := 0
	if run_state != null and run_state.endless_mode:
		var b := run_state.current_endless_battle()
		if b <= 2:
			count = 0
		elif b <= 9:
			count = 1 if enc != GameTypes.EncounterType.NORMAL else 0
		elif b <= 15:
			if enc == GameTypes.EncounterType.BOSS and b >= 12:
				count = 2
			else:
				count = 1
		else:
			if enc == GameTypes.EncounterType.NORMAL:
				count = 1
			elif enc == GameTypes.EncounterType.BOSS and b >= 24:
				count = 3
			else:
				count = 2
	else:
		if layer >= 6:
			count = 2 if enc != GameTypes.EncounterType.NORMAL else 1
		elif layer >= 2 and enc != GameTypes.EncounterType.NORMAL:
			count = 1
	if count == 0:
		return []

	var ids: Array[String] = []
	for c in GameCatalog.all_curses():
		ids.append(c.id)
	var picked: Array[String] = []
	for _i in range(count):
		if ids.is_empty():
			break
		var idx := rng.randi_range(0, ids.size() - 1)
		picked.append(ids[idx])
		ids.remove_at(idx)
	return picked


func _select_gesture(g: GameTypes.Gesture) -> void:
	if combat == null or combat.battle_over:
		return
	if not combat.can_player_pick_gesture(g):
		_on_rejected_gesture_select(g)
		return
	if selected_gesture == g:
		return
	selected_gesture = g
	var audio := _get_audio()
	if audio != null:
		audio.play_gesture_select(g)
	_refresh_all()
	_play_player_hand_gesture_pulse()


func _on_rejected_gesture_select(g: GameTypes.Gesture) -> void:
	var audio := _get_audio()
	if audio != null:
		audio.play_ui_click(0.75)
	_play_dial_icon_feedback(g, false, true)


func _cycle_gesture(dir: int, silent: bool = false) -> void:
	for step in range(1, 4):
		var candidate := posmod(int(selected_gesture) + dir * step, 3) as GameTypes.Gesture
		if combat != null and combat.can_player_pick_gesture(candidate):
			if silent:
				selected_gesture = candidate
				_refresh_all()
			else:
				_select_gesture(candidate)
			return


func _on_poke_enemy() -> void:
	if combat == null or _is_turn_busy() or _pause_popup.visible or _is_leaving_or_transitioning():
		return
	var audio := _get_audio()
	if audio != null:
		audio.play_ui_click(1.35)
	_set_enemy_portrait_state("hurt")
	_enemy_fx_icon.texture = TEX_FX_EXCLAIM
	_enemy_fx_icon.visible = true
	_speak_enemy_quip(_pick_quip("poke", "Jangan sentuh!"), "poke")


func _ring_bell_visual() -> void:
	_bell_ring_seq += 1
	var my_seq := _bell_ring_seq
	_bell_btn.texture_normal = TEX_BELL_RANG
	if DisplayServer.get_name() == "headless":
		return
	_bell_btn.scale = Vector2(1.10, 0.90)
	var tw := create_tween()
	tw.tween_property(_bell_btn, "scale", Vector2(0.96, 1.04), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bell_btn, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_callback(func() -> void:
		if my_seq == _bell_ring_seq:
			_bell_btn.texture_normal = TEX_BELL_IDLE
	)


func _on_magician_flip_pressed() -> void:
	if _is_turn_busy() or _pause_popup.visible or _is_leaving_or_transitioning():
		return
	if combat != null and combat.try_magician_flip():
		var audio := _get_audio()
		if audio != null:
			audio.play_shop_confirm(1.2)
		_play_dial_impact("FLIP!", "Segitiga Terputar", Color(0.35, 0.72, 1.0), 0, false)
		_refresh_all()


func _on_bell_pressed() -> void:
	if combat == null or combat.battle_over or _is_turn_busy() or _pause_popup.visible or _is_leaving_or_transitioning():
		return
	if not combat.can_player_pick_gesture(selected_gesture):
		_cycle_gesture(1)
		return

	var audio := _get_audio()
	if audio != null:
		audio.play_bell()
	_card_turn.texture = TEX_TURN_ENEMY
	_ring_bell_visual()

	var rep := combat.resolve_turn(selected_gesture)
	run_state.total_damage_dealt += int(rep.get("damage_to_enemy", 0))
	if int(rep.get("outcome", -1)) == int(GameTypes.Outcome.WIN):
		run_state.rounds_won += 1
	_update_enemy_hand_texture(rep["enemy_gesture"] as GameTypes.Gesture)
	var rock_newly_locked: bool = (
		combat.forbidden_rock_turns > 0
		and int(rep.get("outcome", -1)) == int(GameTypes.Outcome.LOSE)
		and combat.enemy_def.id == "bruiser"
		and int(rep.get("enemy_gesture", -1)) == int(GameTypes.Gesture.ROCK)
	)

	var main_txt := ""
	var sub_parts: Array[String] = []
	var impact_col := Color("ffd24a")
	var hurt_flash := false

	match rep["outcome"]:
		GameTypes.Outcome.WIN:
			main_txt = "-%d" % rep["damage_to_enemy"]
			impact_col = Color("ff9d2e") if int(rep["damage_to_enemy"]) >= 50 else Color("ffd24a")
			sub_parts.append("MENANG!")
			if rep["coins_gained"] > 0:
				sub_parts.append("+$%d" % rep["coins_gained"])
			if rep["healed"] > 0:
				sub_parts.append("+%d HP" % rep["healed"])
			if not rep["ring_triggers"].is_empty():
				sub_parts.append("%dx Cincin" % rep["ring_triggers"].size())
			if rep["magnet_discarded"]:
				sub_parts.append("Magnet!")
		GameTypes.Outcome.DRAW:
			main_txt = "%dx" % rep["draw_multiplier"]
			impact_col = Color("4db8ff")
			sub_parts.append("SERI!")
		GameTypes.Outcome.LOSE:
			hurt_flash = true
			main_txt = "-%d" % rep["damage_to_player"]
			impact_col = Color("ff3855")
			if rep["life_broken"]:
				sub_parts.append("HEALTH GATE!")
			else:
				sub_parts.append("KALAH!")
			if rep.get("iron_counter_stored", 0) > 0:
				sub_parts.append("+%d Muatan!" % int(rep["iron_counter_stored"]))
			if not rep["shattered_rings"].is_empty():
				sub_parts.append("Kaca Pecah!")
			if rep["locked_finger"] != -1:
				sub_parts.append("%s Terkunci!" % GameTypes.finger_name(rep["locked_finger"]))

	if rep["boss_event"] == "invert":
		sub_parts.append("Terbalik!")
	elif rep["boss_event"] == "break_edge":
		sub_parts.append("Jalur Putus!")
	if rep.get("magician_phase2_triggered", false):
		sub_parts.append("Grand Illusion!")
		sub_parts.append("Final Act!")
	if rep.get("bag_refilled", false):
		sub_parts.append("Marah!")

	var sub_txt := " | ".join(sub_parts)
	var outcome := rep["outcome"] as GameTypes.Outcome
	var ring_cnt := int(rep["ring_triggers"].size())

	if DisplayServer.get_name() == "headless":
		_apply_turn_impact(rep, outcome, main_txt, sub_txt, impact_col, ring_cnt, hurt_flash, false)
		_complete_turn_resolution(rock_newly_locked)
		return

	_resolving_turn = true
	_sync_magician_btn()
	_turn_seq += 1
	var my_turn_seq := _turn_seq
	_enemy_hand.visible = false
	_enemy_hand.position.y = ENEMY_HAND_HIDDEN_Y

	if _hand_intro_tween != null and _hand_intro_tween.is_valid():
		_hand_intro_tween.kill()
	if _clash_tween != null and _clash_tween.is_valid():
		_clash_tween.kill()
	_reset_player_hand_feedback()
	var seq_tw := create_tween()
	_clash_tween = seq_tw
	# 1. Wind-up: player hand pulls back and slightly coils before clash.
	seq_tw.tween_property(_player_hand, "position:y", PLAYER_HAND_PULL_Y, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	seq_tw.parallel().tween_property(_hand_visual, "scale", Vector2(1.04, 0.94), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 2. Clash forward: enemy hand reveals and lunges in while player hand strikes forward.
	seq_tw.tween_callback(func() -> void:
		if my_turn_seq != _turn_seq:
			return
		_enemy_hand.visible = true
	)
	seq_tw.tween_property(_player_hand, "position:y", PLAYER_HAND_CLASH_Y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	seq_tw.parallel().tween_property(_enemy_hand, "position:y", ENEMY_HAND_CLASH_Y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	seq_tw.parallel().tween_property(_hand_visual, "scale", Vector2(0.96, 1.05), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Impact inside the dial + recoil back to ready position.
	seq_tw.tween_callback(func() -> void:
		if my_turn_seq != _turn_seq:
			return
		_apply_turn_impact(rep, outcome, main_txt, sub_txt, impact_col, ring_cnt, hurt_flash, true)
	)
	seq_tw.tween_property(_player_hand, "position:y", PLAYER_HAND_READY_Y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 4. Hold enemy pose briefly, then enemy hand retreats off-screen.
	seq_tw.tween_interval(0.45)
	seq_tw.tween_property(_enemy_hand, "position:y", ENEMY_HAND_HIDDEN_Y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	seq_tw.tween_callback(func() -> void:
		if my_turn_seq != _turn_seq:
			return
		_enemy_hand.visible = false
		_resolving_turn = false
		_sync_magician_btn()
		_complete_turn_resolution(rock_newly_locked)
	)


func _normalize_selected_gesture_post_clash() -> void:
	if combat == null or combat.battle_over:
		return
	if not combat.can_player_pick_gesture(selected_gesture):
		_cycle_gesture(1, true)


func _apply_turn_impact(
	rep: Dictionary,
	outcome: GameTypes.Outcome,
	main_txt: String,
	sub_txt: String,
	impact_col: Color,
	ring_cnt: int,
	hurt_flash: bool,
	_keep_hurt_pose: bool
) -> void:
	_apply_turn_visuals(rep, outcome, main_txt, sub_txt, impact_col, ring_cnt, hurt_flash)
	_normalize_selected_gesture_post_clash()
	_refresh_all()


func _complete_turn_resolution(rock_newly_locked: bool) -> void:
	if combat.battle_over:
		if DisplayServer.get_name() == "headless":
			if combat.player_won_battle:
				_handle_battle_victory()
			else:
				_go_to_game_over()
		else:
			_transition_after_battle_end()
	else:
		_card_turn.texture = TEX_TURN_PLAYER
		if rock_newly_locked:
			_play_dial_icon_feedback(GameTypes.Gesture.ROCK, true, false)
		if DisplayServer.get_name() != "headless" and combat != null and combat.enemy_def.id == "magician" and combat.magician_phase_two and _enemy_portrait_btn.texture_normal == ENEMY_PORTRAITS["magician"]["hurt"]:
			_set_enemy_portrait_state("smug")


func _transition_after_battle_end() -> void:
	if _char_transitioning or combat == null:
		return
	_char_transitioning = true
	_skip_transition_hold = false
	_char_transition_seq += 1
	var my_seq := _char_transition_seq
	_sync_magician_btn()

	while combat != null and bool(_quip_state.get("active", false)) and is_inside_tree() and my_seq == _char_transition_seq and not _leaving:
		await get_tree().process_frame

	var hold_elapsed := 0.0
	while hold_elapsed < 0.42 and not _skip_transition_hold and is_inside_tree() and my_seq == _char_transition_seq and not _leaving:
		await get_tree().process_frame
		hold_elapsed += get_process_delta_time()

	if my_seq != _char_transition_seq or _leaving or combat == null:
		return

	await _play_character_exit_transition(my_seq)
	if my_seq != _char_transition_seq or _leaving or combat == null:
		return

	if not combat.player_won_battle:
		_char_transitioning = false
		_go_to_game_over()
	else:
		_handle_battle_victory(true)


func _play_character_exit_transition(my_seq: int) -> void:
	if _card_enemy_box == null or _speech_bubble == null or not is_inside_tree():
		return
	if _char_transition_tween != null and _char_transition_tween.is_valid():
		_char_transition_tween.kill()
	if _law_sfx_player != null:
		_law_sfx_player.stream = SFX_LAW_FLIP
		_law_sfx_player.volume_db = -5.0
		_law_sfx_player.pitch_scale = 0.85
		_law_sfx_player.play()
	_card_enemy_box.pivot_offset = _card_enemy_box.size * 0.5
	_speech_bubble.pivot_offset = _speech_bubble.size * 0.5
	_card_stage_box.pivot_offset = _card_stage_box.size * 0.5

	var tw := create_tween().set_parallel(true)
	_char_transition_tween = tw
	tw.tween_property(_speech_bubble, "scale", Vector2(0.55, 0.55), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_speech_bubble, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_card_enemy_box, "position:x", _enemy_box_home_pos.x + 330.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_card_enemy_box, "rotation", deg_to_rad(8.0), 0.26).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_card_enemy_box, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_card_stage_box, "scale", Vector2(0.88, 0.88), 0.20).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	if my_seq != _char_transition_seq:
		return


func _play_character_enter_transition(my_seq: int, intro_quip: String) -> void:
	if _card_enemy_box == null or _speech_bubble == null or not is_inside_tree():
		_char_transitioning = false
		_sync_magician_btn()
		_speak_enemy_quip(intro_quip, "intro")
		return
	if _char_transition_tween != null and _char_transition_tween.is_valid():
		_char_transition_tween.kill()
	if _law_sfx_player != null:
		_law_sfx_player.stream = SFX_LAW_FLIP
		_law_sfx_player.volume_db = -4.5
		_law_sfx_player.pitch_scale = 1.22
		_law_sfx_player.play()
	_card_enemy_box.pivot_offset = _card_enemy_box.size * 0.5
	_speech_bubble.pivot_offset = _speech_bubble.size * 0.5
	_card_stage_box.pivot_offset = _card_stage_box.size * 0.5

	_card_enemy_box.position = Vector2(_enemy_box_home_pos.x + 330.0, _enemy_box_home_pos.y)
	_card_enemy_box.rotation = deg_to_rad(-7.0)
	_card_enemy_box.scale = Vector2(1.06, 0.94)
	_card_enemy_box.modulate.a = 0.0
	_speech_bubble.scale = Vector2(0.45, 0.45)
	_speech_bubble.modulate.a = 0.0
	_card_stage_box.scale = Vector2(1.16, 0.88)

	var tw := create_tween().set_parallel(true)
	_char_transition_tween = tw
	tw.tween_property(_card_enemy_box, "position", _enemy_box_home_pos, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_enemy_box, "rotation", 0.0, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_enemy_box, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_enemy_box, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_card_stage_box, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_speech_bubble, "scale", Vector2.ONE, 0.22).set_delay(0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_speech_bubble, "modulate:a", 1.0, 0.16).set_delay(0.16).set_trans(Tween.TRANS_QUAD)
	tw.finished.connect(func() -> void:
		if my_seq != _char_transition_seq:
			return
		_char_transitioning = false
		_sync_magician_btn()
		_speak_enemy_quip(intro_quip, "intro")
	)


func _apply_turn_visuals(
	rep: Dictionary,
	outcome: GameTypes.Outcome,
	main_txt: String,
	sub_txt: String,
	impact_col: Color,
	ring_cnt: int,
	hurt_flash: bool
) -> void:
	var quip_text := ""
	var quip_mood := "neutral"
	var audio := _get_audio()
	match outcome:
		GameTypes.Outcome.WIN:
			_set_enemy_portrait_state("hurt")
			_set_player_portrait_state("smug")
			_enemy_fx_icon.texture = TEX_FX_GLOOM
			_enemy_fx_icon.visible = true
			_play_player_hand_outcome_feedback(true)
			if audio != null and rep.has("player_gesture"):
				audio.play_gesture_win(rep["player_gesture"] as GameTypes.Gesture)
			var dmg_e := int(rep.get("damage_to_enemy", 0))
			if dmg_e > 0:
				_play_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn, AVATAR_RED_FLASH, true)
			if rep.get("poisoned", false):
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_RED_FLASH, true)
			else:
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_GREEN_FLASH, false)
			if dmg_e > 0 and dmg_e <= 12 and combat.enemy_def.quips.has("small_hit"):
				quip_text = _pick_quip("small_hit", "")
				quip_mood = "small_hit"
			else:
				quip_text = _pick_quip("hurt", "")
				quip_mood = "hurt"
		GameTypes.Outcome.DRAW:
			var draw_state := "smug" if (combat != null and combat.enemy_def.id == "magician" and combat.magician_phase_two) else "neutral"
			_set_enemy_portrait_state(draw_state)
			_set_player_portrait_state("neutral")
			_enemy_fx_icon.visible = false
			_play_player_hand_outcome_feedback(false)
			quip_text = _pick_quip("draw", "")
			quip_mood = "draw"
			if rep.get("poisoned", false):
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_RED_FLASH, true)
		GameTypes.Outcome.LOSE:
			_set_enemy_portrait_state("smug")
			_set_player_portrait_state("shock")
			_enemy_fx_icon.texture = TEX_FX_EXCLAIM
			_enemy_fx_icon.visible = true
			_play_player_hand_hurt_feedback()
			if audio != null and rep.has("enemy_gesture"):
				audio.play_gesture_win(rep["enemy_gesture"] as GameTypes.Gesture)
			_play_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn, AVATAR_GREEN_FLASH, false)
			if int(rep.get("damage_to_player", 0)) > 0 or rep.get("poisoned", false):
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_RED_FLASH, true)
			quip_text = _pick_quip("win", "")
			quip_mood = "win"

	if rep["boss_event"] == "invert":
		quip_text = _pick_quip("invert", "Aturan berubah.")
		quip_mood = "invert"
	elif rep["boss_event"] == "break_edge":
		quip_text = _pick_quip("break_edge", "Satu jalur putus!")
		quip_mood = "break_edge"
	elif rep.get("bag_refilled", false):
		var enrage_q := _pick_quip("enrage", "")
		if enrage_q != "":
			quip_text = enrage_q
			quip_mood = "enrage"
	if rep.get("magician_phase2_triggered", false):
		quip_text = _pick_quip("phase2", "Grand Illusion! Final Act dimulai!")
		quip_mood = "smug"
		if audio != null and audio.config != null:
			var final_act_entry := audio.config.get_character_entry("magician_final_act") as CharacterAudioEntry
			if final_act_entry != null and final_act_entry.bgm != null:
				audio.play_character_bgm("magician_final_act")

	if quip_text != "":
		_speak_enemy_quip(quip_text, quip_mood)

	var boss_ev := str(rep.get("boss_event", ""))
	var has_law_fx := (boss_ev == "invert" or boss_ev == "break_edge")
	_play_dial_impact(main_txt, sub_txt, impact_col, ring_cnt, hurt_flash, has_law_fx)
	if has_law_fx:
		_play_boss_law_effect(boss_ev)


func _play_boss_law_effect(boss_ev: String) -> void:
	_last_boss_law_fx = boss_ev
	if _law_sfx_player != null:
		_law_sfx_player.stream = SFX_LAW_FLIP if boss_ev == "invert" else SFX_LAW_BREAK
		_law_sfx_player.volume_db = -3.0
		_law_sfx_player.pitch_scale = 0.62 if boss_ev == "invert" else 1.15
		_law_sfx_player.play()
	if _law_sfx_chime != null:
		_law_sfx_chime.stream = SFX_LAW_BONG
		_law_sfx_chime.volume_db = -4.0
		_law_sfx_chime.pitch_scale = 0.66 if boss_ev == "invert" else 0.54
		_law_sfx_chime.play()

	if combat != null:
		_update_law_triangle(combat.triangle_mode == GameTypes.TriangleMode.INVERTED, combat.broken_pair)

	if DisplayServer.get_name() == "headless":
		return

	var aura_col := Color(0.28, 0.82, 1.0, 1.0) if boss_ev == "invert" else Color(1.0, 0.28, 0.62, 1.0)
	_play_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn, aura_col, true)
	_dial_flash.color = Color(aura_col.r, aura_col.g, aura_col.b, 0.78)
	_triangle_visuals.modulate.a = 1.0

	if _law_tween != null and _law_tween.is_valid():
		_law_tween.kill()
	_law_tween = create_tween().set_parallel(true)
	_law_tween.tween_property(_dial_flash, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD)

	_law_dial.pivot_offset = _law_dial.size * 0.5
	if boss_ev == "invert":
		_law_dial.rotation = deg_to_rad(-180.0)
		_law_dial.scale = Vector2(1.30, 1.30)
		_law_tween.tween_property(_law_dial, "rotation", 0.0, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_law_tween.tween_property(_law_dial, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_arrow_group.modulate = Color(1.7, 2.0, 2.5, 1.0)
		_law_tween.tween_property(_arrow_group, "modulate", Color(0.35, 0.72, 1.0) if (combat != null and combat.triangle_mode == GameTypes.TriangleMode.INVERTED) else Color.WHITE, 0.55)
	else:
		_law_dial.scale = Vector2(1.22, 1.22)
		_law_tween.tween_property(_law_dial, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if _broken_edge_icon != null:
			_broken_edge_icon.pivot_offset = Vector2(9.0, 64.0)
			_broken_edge_icon.scale = Vector2(2.0, 2.0)
			_law_tween.tween_property(_broken_edge_icon, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _dial_shake_tween != null and _dial_shake_tween.is_valid():
		_dial_shake_tween.kill()
	var big_shake := create_tween()
	_dial_shake_tween = big_shake
	for off in [Vector2(11, -7), Vector2(-11, 7), Vector2(8, 5), Vector2(-8, -4), Vector2(4, 2), Vector2.ZERO]:
		big_shake.tween_property(_tabletop_area, "position", off, 0.04)


func _play_dial_impact(main_text: String, sub_text: String, col: Color, ring_count: int, hurt_flash: bool, skip_dial_tween: bool = false) -> void:
	_impact_seq += 1
	var my_seq := _impact_seq
	if _impact_tween != null and _impact_tween.is_valid():
		_impact_tween.kill()
	if _dial_fade_tween != null and _dial_fade_tween.is_valid():
		_dial_fade_tween.kill()
	if _dial_shake_tween != null and _dial_shake_tween.is_valid():
		_dial_shake_tween.kill()
	_tabletop_area.position = Vector2.ZERO

	_dial_result_lbl.text = main_text
	_dial_result_lbl.add_theme_color_override("font_color", col)
	_dial_result_lbl.visible = true
	_dial_result_lbl.modulate.a = 1.0
	_dial_result_lbl.scale = Vector2(0.35, 0.35)

	_dial_sub_lbl.text = sub_text
	_dial_sub_lbl.visible = sub_text != ""
	_dial_sub_lbl.modulate.a = 1.0

	if not skip_dial_tween:
		_dial_flash.color = Color(col.r, col.g, col.b, 0.50)
		_law_dial.scale = Vector2(1.12, 1.12)
	_triangle_visuals.modulate.a = 0.18

	_impact_tween = create_tween().set_parallel(true)
	_impact_tween.tween_property(_dial_result_lbl, "scale", Vector2(1.22, 1.22), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_impact_tween.tween_property(_dial_result_lbl, "scale", Vector2.ONE, 0.10).set_delay(0.10)
	if not skip_dial_tween:
		_impact_tween.tween_property(_law_dial, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_impact_tween.tween_property(_dial_flash, "color:a", 0.0, 0.30)

	# Micro screen-shake on TabletopArea.
	var shake_tw := create_tween()
	_dial_shake_tween = shake_tw
	var amp := 7.0 if hurt_flash or ring_count > 0 else 4.0
	shake_tw.tween_property(_tabletop_area, "position", Vector2(amp, -amp * 0.6), 0.03)
	shake_tw.tween_property(_tabletop_area, "position", Vector2(-amp * 0.8, amp * 0.5), 0.04)
	shake_tw.tween_property(_tabletop_area, "position", Vector2(amp * 0.4, -amp * 0.3), 0.04)
	shake_tw.tween_property(_tabletop_area, "position", Vector2.ZERO, 0.05)

	# Ascending ring chimes (Balatro-style feedback).
	for i in range(mini(ring_count, 4)):
		var chime_tw := create_tween()
		chime_tw.tween_interval(0.06 * float(i + 1))
		chime_tw.tween_callback(func() -> void:
			if my_seq != _impact_seq:
				return
			var audio := _get_audio()
			if audio != null:
				audio.play_shop_confirm(1.05 + float(i) * 0.12)
		)

	# Hold then fade out number and restore triangle visuals.
	var fade_tw := create_tween()
	_dial_fade_tween = fade_tw
	fade_tw.tween_interval(0.80)
	fade_tw.set_parallel(true)
	fade_tw.tween_property(_dial_result_lbl, "modulate:a", 0.0, 0.24)
	fade_tw.tween_property(_dial_sub_lbl, "modulate:a", 0.0, 0.24)
	fade_tw.tween_property(_triangle_visuals, "modulate:a", 1.0, 0.24)
	fade_tw.chain().tween_callback(func() -> void:
		if my_seq == _impact_seq:
			_dial_result_lbl.visible = false
			_dial_sub_lbl.visible = false
	)


func battle_over_safe() -> bool:
	return combat == null or combat.battle_over


func _sync_player_hand_pose() -> void:
	if _base_hand == null:
		return
	var g_id: String = run_state.glove_id if run_state != null else GameCatalog.DEFAULT_GLOVE_ID
	if _hand_tex_cache_glove != g_id or _hand_tex_cache.is_empty():
		_hand_tex_cache_glove = g_id
		_hand_tex_cache.clear()
		for g: GameTypes.Gesture in [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.Gesture.PAPER]:
			_hand_tex_cache[g] = GameCatalog.get_player_hand_texture(g_id, g)
	_base_hand.texture = _hand_tex_cache.get(selected_gesture, GameCatalog.get_player_hand_texture(g_id, selected_gesture))
	var mat := _base_hand.material as ShaderMaterial
	if mat != null:
		var tp: Dictionary = HAND_TAPER_PARAMS.get(selected_gesture, {"cx": 0.505, "scale": 1.55})
		mat.set_shader_parameter("wrist_center_x", float(tp["cx"]))
		mat.set_shader_parameter("forearm_scale", float(tp["scale"]))
	_sync_player_hand_rings()


func _sync_player_hand_rings() -> void:
	for f in range(mini(GameTypes.FINGER_COUNT, _ring_overlays.size())):
		var overlay: TextureRect = _ring_overlays[f]
		if overlay == null:
			continue
		var slot_data = run_state.ring_slots[f] if (run_state != null and f < run_state.ring_slots.size()) else null
		var locked: bool = combat != null and combat.is_finger_locked(f)
		if slot_data == null or locked:
			overlay.visible = false
			overlay.texture = null
			continue
		var tex := _get_cached_ring_overlay_texture(selected_gesture, f)
		if tex == null:
			overlay.visible = false
			overlay.texture = null
			continue
		overlay.texture = tex
		overlay.modulate = GameCatalog.get_ring_color(str(slot_data.get("id", "")))
		overlay.visible = true


func _get_cached_ring_overlay_texture(gesture: GameTypes.Gesture, finger_index: int) -> Texture2D:
	if gesture == GameTypes.Gesture.SCISSORS and finger_index == GameTypes.Finger.THUMB:
		return null
	var key := "%d:%d" % [int(gesture), finger_index]
	if _ring_tex_cache.has(key):
		return _ring_tex_cache[key] as Texture2D
	var tex := GameCatalog.get_player_hand_ring_texture(gesture, finger_index)
	_ring_tex_cache[key] = tex
	return tex


func _reset_player_hand_feedback() -> void:
	if _hand_pose_tween != null and _hand_pose_tween.is_valid():
		_hand_pose_tween.kill()
	_hand_pose_tween = null
	if _hand_hurt_tween != null and _hand_hurt_tween.is_valid():
		_hand_hurt_tween.kill()
	_hand_hurt_tween = null
	if _player_hand != null:
		_player_hand.scale = Vector2.ONE
		_player_hand.rotation = 0.0
	if _hand_visual != null:
		_hand_visual.position = Vector2.ZERO
		_hand_visual.scale = Vector2.ONE
		_hand_visual.rotation = PI
		_hand_visual.modulate = Color.WHITE


func _play_player_hand_gesture_pulse() -> void:
	if _hand_visual == null or _resolving_turn:
		return
	if DisplayServer.get_name() == "headless" or not _hand_visual.is_inside_tree():
		return
	_reset_player_hand_feedback()
	_hand_visual.position = Vector2(0.0, 5.0)
	_hand_visual.scale = Vector2(0.95, 1.05)
	var tw := create_tween().set_parallel(true)
	_hand_pose_tween = tw
	tw.tween_property(_hand_visual, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hand_visual, "position", Vector2.ZERO, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_player_hand_outcome_feedback(is_win: bool) -> void:
	_reset_player_hand_feedback()
	if _hand_visual == null:
		return
	if DisplayServer.get_name() == "headless" or not _hand_visual.is_inside_tree():
		return
	if is_win:
		_hand_visual.modulate = HAND_WIN_FLASH
		_hand_visual.scale = Vector2(1.05, 0.96)
		var tw := create_tween().set_parallel(true)
		_hand_pose_tween = tw
		tw.tween_property(_hand_visual, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_hand_visual, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_hand_visual.scale = Vector2(1.03, 0.97)
		var tw := create_tween()
		_hand_pose_tween = tw
		tw.tween_property(_hand_visual, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_player_hand_hurt_feedback() -> void:
	_reset_player_hand_feedback()
	if _hand_visual == null:
		return
	if DisplayServer.get_name() == "headless" or not _hand_visual.is_inside_tree():
		return
	_hand_visual.modulate = AVATAR_RED_FLASH
	_hand_visual.scale = Vector2(1.05, 0.94)
	var style_tw := create_tween().set_parallel(true)
	_hand_pose_tween = style_tw
	style_tw.tween_property(_hand_visual, "modulate", Color.WHITE, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	style_tw.tween_property(_hand_visual, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var shake_tw := create_tween()
	_hand_hurt_tween = shake_tw
	shake_tw.tween_property(_hand_visual, "position", Vector2(-5.0, 12.0), 0.04)
	shake_tw.tween_property(_hand_visual, "position", Vector2(5.0, 9.0), 0.04)
	shake_tw.tween_property(_hand_visual, "position", Vector2(-3.0, 5.0), 0.04)
	shake_tw.tween_property(_hand_visual, "position", Vector2(2.0, 2.0), 0.04)
	shake_tw.tween_property(_hand_visual, "position", Vector2.ZERO, 0.05)


func _handle_battle_victory(from_char_transition: bool = false) -> void:
	var enc := run_state.current_encounter_type()
	var clear_coins := 4 if enc == GameTypes.EncounterType.NORMAL else (6 if enc == GameTypes.EncounterType.ELITE else 10)
	run_state.coins += clear_coins
	run_state.battles_won += 1
	_last_displayed_coins = UiTheme.update_coin_display(_coins_lbl, run_state.coins, _last_displayed_coins)

	if not run_state.endless_mode and run_state.layer == 5 and enc == GameTypes.EncounterType.BOSS:
		run_state.endless_unlocked = true
		RunState.unlock_endless()
		_go_to_ending_cutscene()
		return

	var go_shop := run_state.advance_after_win()
	if go_shop:
		_go_to_shop()
	else:
		_start_next_battle(from_char_transition)


func debug_skip_battle() -> void:
	if not OS.is_debug_build() or combat == null or _is_leaving_or_transitioning():
		return
	_turn_seq += 1
	_resolving_turn = false
	if _pause_popup.visible:
		_close_pause_popup()
	combat.enemy_hp = 0
	combat.battle_over = true
	combat.player_won_battle = true
	_handle_battle_victory()


func _go_to_shop() -> void:
	if _is_leaving_or_transitioning():
		return
	_leaving = true
	_turn_seq += 1
	_impact_seq += 1
	_kill_battle_tweens()
	if _tutorial_overlay != null:
		_tutorial_overlay.close_immediate()
	_close_pause_popup()
	RunState.active_run = run_state
	run_state.save_to_disk(true)
	_goto_scene(SHOP_SCENE_PATH)


func _go_to_ending_cutscene() -> void:
	if _is_leaving_or_transitioning():
		return
	_leaving = true
	_turn_seq += 1
	_impact_seq += 1
	_kill_battle_tweens()
	_close_pause_popup()
	RunState.active_run = run_state
	RunState.cutscene_mode = "ending"
	RunState.end_screen_mode = "victory"
	RunState.end_enemy_name = ""
	_goto_scene(CUTSCENE_SCENE_PATH)


func _go_to_game_over() -> void:
	if _is_leaving_or_transitioning():
		return
	_leaving = true
	_turn_seq += 1
	_impact_seq += 1
	_kill_battle_tweens()
	_close_pause_popup()
	RunState.end_enemy_name = combat.enemy_def.display_name if combat != null and combat.enemy_def != null else "Musuh"
	RunState.end_screen_mode = "gameover"
	RunState.active_run = run_state
	RunState.clear_save()
	_goto_scene(END_SCREEN_SCENE_PATH)


func _goto_scene(path: String) -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(path)
	else:
		get_tree().change_scene_to_file(path)


func _on_menu_pressed() -> void:
	if _is_leaving_or_transitioning():
		return
	_leaving = true
	_turn_seq += 1
	_impact_seq += 1
	_kill_battle_tweens()
	_close_pause_popup()
	RunState.active_run = null
	RunState.pending_endless_start = false
	run_state.save_to_disk(false)
	_goto_scene(START_MENU_SCENE_PATH)


func _refresh_all() -> void:
	_last_displayed_coins = UiTheme.update_coin_display(_coins_lbl, run_state.coins, _last_displayed_coins)
	if run_state.endless_mode:
		_layer_title_lbl.text = "Endless #%d" % run_state.current_endless_battle()
		_layer_title_lbl.add_theme_color_override("font_color", Color("5e00a3"))
	else:
		_layer_title_lbl.text = LAYER_TITLES[clampi(run_state.layer - 1, 0, LAYER_TITLES.size() - 1)]
		_layer_title_lbl.add_theme_color_override("font_color", Color.BLACK)

	match run_state.encounter_index:
		0:
			_card_stage_box.texture = TEX_STAGE_1
		1:
			_card_stage_box.texture = TEX_STAGE_2
		_:
			_card_stage_box.texture = TEX_STAGE_3

	if combat != null:
		_refresh_battle()

	_refresh_player_bar()


func _refresh_battle() -> void:
	_hide_tooltip()
	_enemy_name_lbl.text = combat.enemy_def.display_name
	_enemy_portrait_btn.tooltip_text = ""
	_enemy_name_lbl.tooltip_text = ""
	_enemy_hp_bar.max_value = combat.enemy_max_hp
	_sync_hp_bar_shader(_enemy_hp_bar, _enemy_hp_graphic)
	var e_hp_tw := create_tween()
	e_hp_tw.tween_property(_enemy_hp_bar, "value", float(combat.enemy_hp), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_enemy_hp_lbl.text = "%d / %d" % [combat.enemy_hp, combat.enemy_max_hp]
	_enemy_hand.modulate = _enemy_tint_color(combat.enemy_def.id)

	# Enemy curses
	for c in _enemy_curse_row.get_children():
		c.queue_free()
	for cid in combat.curses:
		var cdef := GameCatalog.get_curse(cid)
		if cdef == null:
			continue
		var pill := Label.new()
		pill.text = "[%s]" % cdef.display_name
		pill.tooltip_text = ""
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.add_theme_color_override("font_color", Color("7a00b8"))
		pill.add_theme_font_size_override("font_size", 11)
		var curse_title := cdef.display_name
		var curse_desc := cdef.desc
		pill.mouse_entered.connect(func() -> void:
			_show_tooltip_for(pill, {
				"category": "KUTUKAN",
				"title": curse_title,
				"thumb": ShopTooltipUtil.stat_icon("magic"),
				"accent": Color("b65cff"),
				"stats": [{"icon": "magic", "text": curse_desc}],
			}, pill.get_global_rect())
		)
		pill.mouse_exited.connect(func() -> void: _hide_tooltip_for(pill))
		_enemy_curse_row.add_child(pill)

	# Enemy bag counts (Rock, Scissors, Paper, Hidden ?)
	for c in _bag_container.get_children():
		c.queue_free()
	var counts := {GameTypes.Gesture.ROCK: 0, GameTypes.Gesture.SCISSORS: 0, GameTypes.Gesture.PAPER: 0}
	var hidden_count := 0
	for item in combat.bag:
		if item["used"]:
			continue
		if item["hidden"]:
			hidden_count += 1
		else:
			counts[item["gesture"]] = int(counts[item["gesture"]]) + 1

	_add_bag_counter(TEX_ICO_PAPER, counts[GameTypes.Gesture.PAPER], "Stok Kertas", "paper")
	_add_bag_counter(TEX_ICO_SCISSOR, counts[GameTypes.Gesture.SCISSORS], "Stok Gunting", "scissors")
	_add_bag_counter(TEX_ICO_ROCK, counts[GameTypes.Gesture.ROCK], "Stok Batu", "rock")
	if hidden_count > 0:
		_add_mystery_bag_counter(hidden_count)

	# Law Triangle arrows (Normal vs Inverted + Broken edge) & gesture icon states
	var inverted := combat.triangle_mode == GameTypes.TriangleMode.INVERTED
	_update_law_triangle(inverted, combat.broken_pair)
	_sync_law_dial_gestures()

	_sync_magician_btn()

	# Player hand pose
	_sync_player_hand_pose()


func _sync_magician_btn() -> void:
	_magician_btn.visible = combat != null and run_state.glove_id == "magician" and combat.glove_effects_enabled()
	_magician_btn.disabled = combat == null or combat.magician_flip_used or _is_turn_busy() or combat.battle_over


func _setup_modal_focus_navigation() -> void:
	var pause_ring: Array[Control] = [_resume_btn, _restart_btn, _menu_btn]
	for i in range(pause_ring.size()):
		var cur := pause_ring[i]
		var prev := pause_ring[(i - 1 + pause_ring.size()) % pause_ring.size()]
		var nxt := pause_ring[(i + 1) % pause_ring.size()]
		cur.focus_neighbor_top = prev.get_path()
		cur.focus_neighbor_bottom = nxt.get_path()
		cur.focus_previous = prev.get_path()
		cur.focus_next = nxt.get_path()


func _open_pause_popup() -> void:
	_hide_tooltip()
	_pause_popup.visible = true
	if is_inside_tree():
		_resume_btn.grab_focus()


func _close_pause_popup() -> void:
	_pause_popup.visible = false
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()


func _is_leaving_or_transitioning() -> bool:
	if _leaving:
		return true
	var gs := get_node_or_null("/root/GameSettings")
	return gs != null and gs.is_transitioning()


func _kill_battle_tweens() -> void:
	_char_transition_seq += 1
	_char_transitioning = false
	for tw: Tween in [_clash_tween, _char_transition_tween, _hand_intro_tween, _hand_pose_tween, _hand_hurt_tween, _impact_tween, _dial_fade_tween, _dial_shake_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_clash_tween = null
	_char_transition_tween = null
	_hand_intro_tween = null
	_hand_pose_tween = null
	_hand_hurt_tween = null
	_impact_tween = null
	_dial_fade_tween = null
	_dial_shake_tween = null
	if _card_enemy_box != null:
		_card_enemy_box.position = _enemy_box_home_pos
		_card_enemy_box.rotation = 0.0
		_card_enemy_box.scale = Vector2.ONE
		_card_enemy_box.modulate = Color.WHITE
	if _speech_bubble != null:
		_speech_bubble.position = _speech_bubble_home_pos
		_speech_bubble.rotation = 0.0
		_speech_bubble.scale = Vector2.ONE
		_speech_bubble.modulate = Color.WHITE
	if _card_stage_box != null:
		_card_stage_box.scale = Vector2.ONE
	if _tabletop_area != null:
		_tabletop_area.position = Vector2.ZERO
	_reset_player_hand_feedback()
	if _law_dial != null:
		_law_dial.scale = Vector2.ONE
		_law_dial.rotation = 0.0
	if _law_tween != null and _law_tween.is_valid():
		_law_tween.kill()
	_law_tween = null
	if _dial_flash != null:
		_dial_flash.color.a = 0.0


func _add_bag_counter(tex: Texture2D, count: int, tip: String = "", icon_key: String = "magic") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	if tip != "":
		row.tooltip_text = ""
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_entered.connect(func() -> void:
			_show_tooltip_for(row, {
				"category": "ISI KANTONG",
				"title": tip,
				"thumb": tex,
				"accent": Color("d896ff"),
				"badge": "%dx" % count,
				"badge_col": Color("f3d8ff"),
				"badge_bg": Color(0.18, 0.08, 0.28, 1.0),
				"stats": [{"icon": icon_key, "text": "Tersisa %d di kantong lawan saat ini." % count}],
			}, row.get_global_rect())
		)
		row.mouse_exited.connect(func() -> void: _hide_tooltip_for(row))
	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(22, 22)
	ico.texture = tex
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ico)
	var lbl := Label.new()
	lbl.text = "%dx" % count
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color.BLACK)
	lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(lbl)
	_bag_container.add_child(row)


func _add_mystery_bag_counter(count: int) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(2, 18)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0, 0, 0, 0.3)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag_container.add_child(sep)

	var pill := PanelContainer.new()
	pill.name = "MysteryBagPill"
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.tooltip_text = ""
	pill.mouse_entered.connect(func() -> void:
		_show_tooltip_for(pill, {
			"category": "ISI KANTONG",
			"title": "Stok Tertutup (?)",
			"thumb": ShopTooltipUtil.stat_icon("magic"),
			"accent": Color("b65cff"),
			"badge": "%dx" % count,
			"badge_col": Color("f3d8ff"),
			"badge_bg": Color(0.24, 0.06, 0.36, 1.0),
			"stats": [{"icon": "magic", "text": "%d gestur acak tersembunyi (bisa Batu, Gunting, atau Kertas)." % count}],
		}, pill.get_global_rect())
	)
	pill.mouse_exited.connect(func() -> void: _hide_tooltip_for(pill))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("7a00b8")
	sb.border_color = Color.BLACK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	sb.shadow_color = Color(0, 0, 0, 0.9)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(2, 2)
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = "? %dx" % count
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", 13)
	pill.add_child(lbl)
	_bag_container.add_child(pill)


func _update_law_triangle(inverted: bool, pair: Array) -> void:
	_arrow_group.scale = Vector2(-1.0, 1.0) if inverted else Vector2.ONE
	_arrow_group.modulate = Color(0.35, 0.72, 1.0) if inverted else Color.WHITE

	for arrow in [_arrow_sp, _arrow_pr, _arrow_rs]:
		_set_arrow_mask(arrow, false, false)

	_broken_edge_icon.visible = pair.size() == 2
	if not _broken_edge_icon.visible:
		return

	var has_p := pair.has(GameTypes.Gesture.PAPER)
	var has_r := pair.has(GameTypes.Gesture.ROCK)
	if has_p and has_r:
		_broken_edge_icon.rotation = 0.0
		_set_arrow_mask(_arrow_sp if inverted else _arrow_pr, true, false)
		_set_arrow_mask(_arrow_pr if inverted else _arrow_rs, false, true)
	elif has_r:
		_broken_edge_icon.rotation = 2.0944
		_set_arrow_mask(_arrow_rs, true, false)
		_set_arrow_mask(_arrow_sp, false, true)
	else:
		_broken_edge_icon.rotation = 4.18879
		_set_arrow_mask(_arrow_pr if inverted else _arrow_sp, true, false)
		_set_arrow_mask(_arrow_rs if inverted else _arrow_pr, false, true)


func _set_arrow_mask(arrow: TextureRect, hide_arrow: bool, hide_flat: bool) -> void:
	var mat := arrow.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("hide_arrow_leg", hide_arrow)
		mat.set_shader_parameter("hide_flat_leg", hide_flat)


func _ensure_medic_exclude_badge() -> void:
	if _medic_exclude_badge != null or _triangle_visuals == null:
		return
	var panel := PanelContainer.new()
	panel.name = "MedicExcludeBadge"
	panel.visible = false
	panel.z_index = 4
	panel.custom_minimum_size = Vector2(46.0, 16.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.20, 0.22, 0.96)
	sb.border_color = Color("38e5be")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	panel.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", preload("res://assets/fonts/DaysOne-Regular.ttf"))
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color("9cf7e2"))
	lbl.text = "BUKAN"
	panel.add_child(lbl)
	panel.mouse_entered.connect(func() -> void:
		if combat != null and displayed_medic_excluded_gesture != -1:
			_show_tooltip_for(panel, {
				"category": "SARUNG MEDIS",
				"title": "Gestur Terungkap",
				"thumb": ShopTooltipUtil.glove_thumb("medic"),
				"accent": Color("38e5be"),
				"stats": [{"icon": "magic", "text": "Lawan PASTI TIDAK memakai %s giliran ini." % GameTypes.gesture_name(displayed_medic_excluded_gesture as GameTypes.Gesture)}],
			}, panel.get_global_rect())
	)
	panel.mouse_exited.connect(func() -> void: _hide_tooltip_for(panel))
	_triangle_visuals.add_child(panel)
	_medic_exclude_badge = panel
	_medic_exclude_lbl = lbl


func _dial_gesture_slots() -> Array[Dictionary]:
	return [
		{"gesture": GameTypes.Gesture.ROCK, "icon": _icon_right_rock, "lock": _rock_lock_mark},
		{"gesture": GameTypes.Gesture.SCISSORS, "icon": _icon_left_scissors, "lock": _scissors_lock_mark},
		{"gesture": GameTypes.Gesture.PAPER, "icon": _icon_top_paper, "lock": _paper_lock_mark},
	]


func _reset_dial_gesture_icons() -> void:
	_last_dial_icon_fx.clear()
	displayed_medic_excluded_gesture = -1
	if _medic_exclude_badge != null:
		_medic_exclude_badge.visible = false
	for entry in _dial_gesture_slots():
		var icon: TextureRect = entry["icon"]
		var lock_mark: Control = entry["lock"]
		_kill_dial_icon_tween(icon)
		_dial_icon_targets.erase(icon)
		icon.position = _dial_icon_base_pos.get(icon, icon.position)
		icon.scale = Vector2.ONE
		icon.self_modulate = Color.WHITE
		lock_mark.visible = false
		lock_mark.modulate = Color.WHITE
		for line in lock_mark.get_children():
			if line is Line2D and (line.name == "FgA" or line.name == "FgB"):
				line.default_color = UiTheme.COL_CRIMSON


func _sync_law_dial_gestures() -> void:
	for entry in _dial_gesture_slots():
		var g: GameTypes.Gesture = entry["gesture"]
		var icon: TextureRect = entry["icon"]
		var lock_mark: Control = entry["lock"]
		var is_locked := combat != null and not combat.can_player_pick_gesture(g)
		var is_selected := (not is_locked) and (selected_gesture == g)

		var target_col := Color.WHITE
		var target_scale := Vector2.ONE
		if is_locked:
			target_col = DIAL_ICON_LOCKED_TINT
			target_scale = Vector2.ONE
		elif is_selected:
			target_col = UiTheme.COL_GOLD
			target_scale = DIAL_ICON_SELECTED_SCALE

		lock_mark.visible = is_locked
		_apply_dial_icon_visual(icon, target_col, target_scale)

	_sync_medic_exclude_badge()


func _sync_medic_exclude_badge() -> void:
	_ensure_medic_exclude_badge()
	var excluded := combat.revealed_not_coming_gesture if (combat != null and not combat.battle_over and combat.glove_effects_enabled() and run_state.glove_id == "medic") else -1
	displayed_medic_excluded_gesture = excluded
	if _medic_exclude_badge == null:
		return
	if excluded == -1:
		_medic_exclude_badge.visible = false
		return
	var target_icon: TextureRect = null
	for entry in _dial_gesture_slots():
		if int(entry["gesture"]) == excluded:
			target_icon = entry["icon"]
			break
	if target_icon == null:
		_medic_exclude_badge.visible = false
		return
	var base_p: Vector2 = _dial_icon_base_pos.get(target_icon, target_icon.position)
	var offset := Vector2(-11.0, -18.0) if excluded == int(GameTypes.Gesture.PAPER) else Vector2(-11.0, 27.0)
	_medic_exclude_badge.position = base_p + offset
	_medic_exclude_lbl.text = "BUKAN"
	_medic_exclude_badge.tooltip_text = ""
	_medic_exclude_badge.visible = true


func _apply_dial_icon_visual(icon: TextureRect, target_col: Color, target_scale: Vector2) -> void:
	var prev: Dictionary = _dial_icon_targets.get(icon, {})
	if not prev.is_empty() and prev.get("col") == target_col and prev.get("scale") == target_scale:
		return
	_dial_icon_targets[icon] = {"col": target_col, "scale": target_scale}

	_kill_dial_icon_tween(icon)
	if DisplayServer.get_name() == "headless" or not icon.is_inside_tree():
		icon.self_modulate = target_col
		icon.scale = target_scale
		return

	var tw := create_tween().set_parallel(true)
	tw.tween_property(icon, "self_modulate", target_col, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "scale", target_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_dial_icon_tweens[icon] = tw


func _kill_dial_icon_tween(icon: TextureRect) -> void:
	var tw: Tween = _dial_icon_tweens.get(icon, null)
	if tw != null and tw.is_valid():
		tw.kill()
	_dial_icon_tweens.erase(icon)
	if _dial_icon_fx_tweens.has(icon):
		for fx_tw in _dial_icon_fx_tweens[icon]:
			if fx_tw != null and fx_tw.is_valid():
				fx_tw.kill()
		_dial_icon_fx_tweens.erase(icon)


func _play_dial_icon_feedback(g: GameTypes.Gesture, pulse_scale: bool, shake: bool) -> void:
	var slot := {}
	for entry in _dial_gesture_slots():
		if entry["gesture"] == g:
			slot = entry
			break
	if slot.is_empty():
		return

	var icon: TextureRect = slot["icon"]
	var lock_mark: Control = slot["lock"]
	var is_locked := combat != null and not combat.can_player_pick_gesture(g)
	var is_selected := (not is_locked) and (selected_gesture == g)
	var rest_col := DIAL_ICON_LOCKED_TINT if is_locked else (UiTheme.COL_GOLD if is_selected else Color.WHITE)
	var rest_scale := DIAL_ICON_SELECTED_SCALE if is_selected else Vector2.ONE

	_kill_dial_icon_tween(icon)
	_dial_icon_targets[icon] = {"col": rest_col, "scale": rest_scale}
	var base_pos: Vector2 = _dial_icon_base_pos.get(icon, icon.position)
	icon.position = base_pos
	_last_dial_icon_fx[g] = {"col": AVATAR_RED_FLASH, "pulse": pulse_scale, "shake": shake}

	if DisplayServer.get_name() == "headless" or not icon.is_inside_tree():
		icon.self_modulate = rest_col
		icon.scale = rest_scale
		lock_mark.modulate = Color.WHITE
		return

	var fx_tweens: Array[Tween] = []
	icon.self_modulate = AVATAR_RED_FLASH
	var col_tw := create_tween().set_parallel(true)
	col_tw.tween_property(icon, "self_modulate", rest_col, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if lock_mark.visible:
		lock_mark.modulate = Color(1.45, 0.75, 0.80, 1.0)
		col_tw.tween_property(lock_mark, "modulate", Color.WHITE, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fx_tweens.append(col_tw)

	if pulse_scale:
		icon.scale = DIAL_ICON_PULSE_SCALE
		var scale_tw := create_tween()
		scale_tw.tween_property(icon, "scale", rest_scale, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fx_tweens.append(scale_tw)
	else:
		icon.scale = rest_scale

	if shake:
		var shake_tw := create_tween()
		for off in [Vector2(4, -2), Vector2(-4, 2), Vector2(3, 1), Vector2(-3, -1), Vector2(1.5, 0.5), Vector2.ZERO]:
			shake_tw.tween_property(icon, "position", base_pos + off, 0.035)
		fx_tweens.append(shake_tw)

	_dial_icon_fx_tweens[icon] = fx_tweens


func _update_enemy_hand_texture(g: GameTypes.Gesture) -> void:
	match g:
		GameTypes.Gesture.ROCK:
			_enemy_hand.texture = TEX_EH_ROCK
		GameTypes.Gesture.SCISSORS:
			_enemy_hand.texture = TEX_EH_SCISSOR
		GameTypes.Gesture.PAPER:
			_enemy_hand.texture = TEX_EH_PAPER


func _set_enemy_portrait_state(state: String) -> void:
	var enemy_id: String = combat.enemy_def.id if combat != null else "gambler"
	var portraits: Dictionary = ENEMY_PORTRAITS.get(enemy_id, ENEMY_PORTRAITS["gambler"])
	_enemy_portrait_btn.texture_normal = portraits.get(state, portraits["neutral"])


func _pick_quip(key: String, fallback: String = "") -> String:
	if combat == null:
		return fallback
	var entry = combat.enemy_def.quips.get(key, null)
	if entry is Array:
		var pool: Array = entry
		if pool.is_empty():
			return fallback
		if pool.size() == 1:
			return str(pool[0])
		var prev := _enemy_quip_lbl.text
		for _try in range(4):
			var candidate := str(pool[rng.randi_range(0, pool.size() - 1)])
			if candidate != prev:
				return candidate
		return str(pool[0])
	if entry is String and entry != "":
		return entry
	return fallback


func _set_player_portrait_state(state: String) -> void:
	_player_portrait.texture = MC_PORTRAITS.get(state, MC_PORTRAITS["neutral"])


func _reset_avatar_feedback(frame: Control, avatar: CanvasItem) -> void:
	if _portrait_tweens.has(frame):
		for tw in _portrait_tweens[frame]:
			if tw != null and tw.is_valid():
				tw.kill()
		_portrait_tweens.erase(frame)
	frame.position = _portrait_base_pos.get(frame, frame.position)
	avatar.modulate = Color.WHITE


func _play_avatar_feedback(frame: Control, avatar: CanvasItem, flash_col: Color, shake: bool) -> void:
	_reset_avatar_feedback(frame, avatar)
	_last_avatar_fx[avatar] = {"color": flash_col, "shake": shake}
	if DisplayServer.get_name() == "headless":
		return

	var base_pos: Vector2 = _portrait_base_pos.get(frame, frame.position)
	var active_tweens: Array[Tween] = []
	avatar.modulate = flash_col
	var col_tw := create_tween()
	col_tw.tween_property(avatar, "modulate", Color.WHITE, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	active_tweens.append(col_tw)

	if shake:
		var shake_tw := create_tween()
		for off in [Vector2(6, -3), Vector2(-6, 3), Vector2(4, 2), Vector2(-4, -2), Vector2(2, 1), Vector2.ZERO]:
			shake_tw.tween_property(frame, "position", base_pos + off, 0.04)
		active_tweens.append(shake_tw)

	_portrait_tweens[frame] = active_tweens


func _enemy_tint_color(enemy_id: String) -> Color:
	match enemy_id:
		"tailor":
			return Color(0.16, 0.85, 0.78)
		"bruiser":
			return Color(0.85, 0.35, 0.35)
		"stamper":
			return Color(0.65, 0.72, 0.82)
		"mimic":
			return Color(0.72, 0.55, 0.92)
		"gambler":
			return Color(0.95, 0.76, 0.35)
		"judge":
			return Color(0.88, 0.88, 0.95)
		"magician":
			return Color(0.84, 0.45, 1.0)
	return Color.WHITE


func _refresh_player_bar() -> void:
	_sync_hp_bar_shader(_hp_bar, _player_hp_graphic)
	var p_hp_tw := create_tween()
	p_hp_tw.tween_property(_hp_bar, "value", float(run_state.current_life_hp), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hp_val_lbl.text = "%d / %d" % [run_state.current_life_hp, GameTypes.LIFE_MAX_HP]
	for i in range(GameTypes.MAX_LIVES):
		_heart_icons[i].texture = TEX_HEART_FULL if i < run_state.lives else TEX_HEART_BROKEN

	_player_box.tooltip_text = ""
	_player_portrait_frame.tooltip_text = ""


func _is_battle_tooltip_blocked() -> bool:
	return _leaving or _pause_popup.visible or (_tutorial_overlay != null and _tutorial_overlay.is_open())


func _show_tooltip_for(owner: Control, payload: Dictionary, anchor_rect: Rect2) -> void:
	if _battle_tooltip == null or _is_battle_tooltip_blocked():
		return
	_tooltip_owner = owner
	_battle_tooltip.show_item(payload, anchor_rect)


func _hide_tooltip_for(owner: Control) -> void:
	if _tooltip_owner == owner:
		_hide_tooltip()


func _hide_tooltip() -> void:
	_tooltip_owner = null
	if _battle_tooltip != null:
		_battle_tooltip.hide_tooltip()


func _show_enemy_tooltip(owner: Control = null) -> void:
	if combat == null or combat.enemy_def == null:
		return
	var owner_ctrl := owner if owner != null else _enemy_portrait_btn
	var enc := run_state.current_encounter_type()
	var cat := "BOSS" if enc == GameTypes.EncounterType.BOSS else ("ELITE" if enc == GameTypes.EncounterType.ELITE else "LAWAN")
	var accent := UiTheme.COL_CRIMSON if enc == GameTypes.EncounterType.BOSS else (UiTheme.COL_PURPLE if enc == GameTypes.EncounterType.ELITE else UiTheme.COL_GOLD)
	var mult := combat.gambler_damage_mult * (1.25 if (combat.enemy_def.id == "magician" and combat.magician_final_act_turns > 0) else 1.0)
	var atk_extra := (" x%.2f" % mult).trim_suffix("0").trim_suffix(".") if mult > 1.0 else ""
	var stats: Array = []
	if combat.enrage_stacks > 0:
		stats.append({"icon": "atk_up", "text": "Marah: x%d tumpukan." % combat.enrage_stacks, "color": Color("ff9e5e")})
	if combat.enemy_def.id == "magician":
		if combat.magician_phase_two:
			stats.append({"icon": "magic", "text": "Phase 2: Grand Illusion (2 kartu ? tersamar).", "color": Color("e2a8ff")})
		else:
			stats.append({"icon": "magic", "text": "Phase 1: Sleight of Hand (1 kartu ? tersamar).", "color": Color("d8d0e8")})
		if combat.magician_final_act_turns > 0:
			stats.append({"icon": "atk_up", "text": "Final Act: +25%% ATK (%d serangan tersisa)." % combat.magician_final_act_turns, "color": Color("ff9e5e")})
	stats.append({"icon": "magic", "text": combat.enemy_def.gimmick_desc})
	stats.append({"icon": "def", "text": "Klik potret untuk menyentuh.", "color": UiTheme.COL_TEXT_MUTED})
	var thumb_state := "smug" if (combat.enemy_def.id == "magician" and combat.magician_phase_two) else "neutral"
	var thumb: Texture2D = ENEMY_PORTRAITS.get(combat.enemy_def.id, {}).get(thumb_state, _enemy_portrait_btn.texture_normal)
	_show_tooltip_for(owner_ctrl, {
		"category": cat,
		"title": combat.enemy_def.display_name,
		"thumb": thumb,
		"accent": accent,
		"badge": "ATK %d%s" % [combat.enemy_attack, atk_extra],
		"badge_col": Color("ff8a98"),
		"badge_bg": Color(0.22, 0.05, 0.08, 1.0),
		"stats": stats,
	}, _card_enemy_box.get_global_rect())


func _show_player_tooltip() -> void:
	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var stats := ShopTooltipUtil.glove_stats_rows(g_def)
	var mastery := run_state.get_glove_mastery(g_def.id)
	if mastery > 0:
		stats.insert(0, {"icon": "atk_up", "text": "Endless Mastery Lv.%d (+%d%% efek sarung)" % [mastery, mastery * 10], "color": UiTheme.COL_GOLD})
	stats.append({
		"icon": "atk",
		"text": "ATK Dasar: Batu %d, Gunting %d, Kertas %d" % [
			int(run_state.gesture_base_damage.get(GameTypes.Gesture.ROCK, GameTypes.BASE_GESTURE_DAMAGE)),
			int(run_state.gesture_base_damage.get(GameTypes.Gesture.SCISSORS, GameTypes.BASE_GESTURE_DAMAGE)),
			int(run_state.gesture_base_damage.get(GameTypes.Gesture.PAPER, GameTypes.BASE_GESTURE_DAMAGE)),
		],
		"color": Color("d8d0e8"),
	})
	_show_tooltip_for(_player_box, {
		"category": "SARUNG AKTIF",
		"title": g_def.display_name,
		"thumb": ShopTooltipUtil.glove_thumb(g_def.id),
		"accent": UiTheme.COL_GOLD,
		"badge": "%d/%d HP" % [run_state.current_life_hp, GameTypes.LIFE_MAX_HP],
		"badge_col": UiTheme.COL_GREEN if run_state.current_life_hp > 20 else Color("ff8a98"),
		"badge_bg": Color(0.08, 0.24, 0.14, 1.0) if run_state.current_life_hp > 20 else Color(0.22, 0.05, 0.08, 1.0),
		"stats": stats,
	}, _player_box.get_global_rect())


func _show_bell_tooltip() -> void:
	_show_tooltip_for(_bell_btn, {
		"compact": true,
		"title": "Gebrak Bel [SPASI]",
		"accent": UiTheme.COL_GOLD,
	}, _bell_btn.get_global_rect())


func _sync_hp_bar_shader(bar: ProgressBar, graphic: ColorRect) -> void:
	var mat := graphic.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fill_ratio", clampf(bar.value / maxf(bar.max_value, 1.0), 0.0, 1.0))
