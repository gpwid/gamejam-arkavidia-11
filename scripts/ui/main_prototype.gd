extends Control

## Battle & Shop controller wired to the 720p tabletop art scene (scenes/main.tscn).

const SHOP_ITEM_SCENE := preload("res://scenes/ui/shop_item.tscn")
const START_MENU_SCENE_PATH := "res://scenes/start_menu.tscn"

const TEX_PH_ROCK := preload("res://assets/characters/player_hand_base_rock.png")
const TEX_PH_SCISSORS := preload("res://assets/characters/player_hand_base_scissors.png")
const TEX_PH_PAPER := preload("res://assets/characters/player_hand_base_paper.png")
const TEX_PH_HURT := preload("res://assets/characters/player_hand_base_hurt.png")

const TEX_EH_ROCK := preload("res://assets/characters/enemy_hand_rock.png")
const TEX_EH_SCISSOR := preload("res://assets/characters/enemy_hand_scissor.png")
const TEX_EH_PAPER := preload("res://assets/characters/enemy_hand_paper.png")

const MC_PORTRAITS := {
	"neutral": preload("res://assets/characters/mc_neutral.png"),
	"happy": preload("res://assets/characters/mc_happy.png"),
	"smug": preload("res://assets/characters/mc_smug.png"),
	"shock": preload("res://assets/characters/mc_shock.png"),
}
const ENEMY_PORTRAITS := {
	"bruiser": {
		"neutral": preload("res://assets/characters/bruiser_neutral.png"),
		"smug": preload("res://assets/characters/bruiser_smug.png"),
		"hurt": preload("res://assets/characters/bruiser_hurt.png"),
	},
	"tailor": {
		"neutral": preload("res://assets/characters/tailor_neutral.png"),
		"smug": preload("res://assets/characters/tailor_smug.png"),
		"hurt": preload("res://assets/characters/tailor_hurt.png"),
	},
	"stamper": {
		"neutral": preload("res://assets/characters/stamper_neutral.png"),
		"smug": preload("res://assets/characters/stamper_smug.png"),
		"hurt": preload("res://assets/characters/stamper_hurt.png"),
	},
	"mimic": {
		"neutral": preload("res://assets/characters/mimic_neutral.png"),
		"smug": preload("res://assets/characters/mimic_smug.png"),
		"hurt": preload("res://assets/characters/mimic_hurt.png"),
	},
	"gambler": {
		"neutral": preload("res://assets/characters/gambler_neutral.png"),
		"smug": preload("res://assets/characters/gambler_smug.png"),
		"hurt": preload("res://assets/characters/gambler_hurt.png"),
	},
	"judge": {
		"neutral": preload("res://assets/characters/judge_neutral.png"),
		"smug": preload("res://assets/characters/judge_smug.png"),
		"hurt": preload("res://assets/characters/judge_hurt.png"),
	},
}

const TEX_FX_EXCLAIM := preload("res://assets/characters/fx_exclaim.png")
const TEX_FX_GLOOM := preload("res://assets/characters/fx_gloom.png")

const TEX_HEART_FULL := preload("res://assets/ui/icon_heart_full.png")
const TEX_HEART_BROKEN := preload("res://assets/ui/icon_heart_broken.png")
const TEX_ICO_ROCK := preload("res://assets/ui/icon_rock.png")
const TEX_ICO_SCISSOR := preload("res://assets/ui/icon_scissor.png")
const TEX_ICO_PAPER := preload("res://assets/ui/icon_paper.png")

const TEX_STAGE_1 := preload("res://assets/ui/card_stage_box_1of3.png")
const TEX_STAGE_2 := preload("res://assets/ui/card_stage_box_2of3.png")
const TEX_STAGE_3 := preload("res://assets/ui/card_stage_box_3of3.png")
const TEX_TURN_PLAYER := preload("res://assets/ui/card_turn.png")
const TEX_TURN_ENEMY := preload("res://assets/ui/card_turn_enemy.png")
const TEX_BELL_IDLE := preload("res://assets/ui/bell.png")
const TEX_BELL_RANG := preload("res://assets/ui/bell_rang.png")

const SFX_CLICK := preload("res://assets/audio/sfx/click.wav")
const SFX_BELL := preload("res://assets/audio/sfx/bong_001.ogg")
const SFX_CONFIRM := preload("res://assets/audio/sfx/confirmation_001.ogg")

const LAYER_TITLES := ["1 - Limbo", "2 - Lust", "3 - Gluttony", "4 - Greed", "5 - Wrath", "Endless"]

const PLAYER_HAND_READY_Y := 468.0
const PLAYER_HAND_HIDDEN_Y := 760.0
const PLAYER_HAND_PULL_Y := 512.0
const PLAYER_HAND_CLASH_Y := 424.0
const ENEMY_HAND_HIDDEN_Y := -290.0
const ENEMY_HAND_CLASH_Y := -18.0
const AVATAR_RED_FLASH := Color(1.0, 0.25, 0.25, 1.0)
const AVATAR_GREEN_FLASH := Color(0.30, 1.0, 0.45, 1.0)

var run_state: RunState = RunState.new()
var combat: CombatEngine = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var selected_gesture: GameTypes.Gesture = GameTypes.Gesture.ROCK
var in_shop: bool = false
var shop_offers: Array[Dictionary] = []
var _last_enemy_id: String = ""
var _resolving_turn: bool = false
var _impact_tween: Tween = null
var _impact_seq: int = 0
var _turn_seq: int = 0
var _bell_ring_seq: int = 0
var _portrait_base_pos: Dictionary = {}
var _portrait_tweens: Dictionary = {}
var _last_avatar_fx: Dictionary = {}

@onready var _tabletop_area: Control = %TabletopArea
@onready var _law_dial: Control = %LawDial
@onready var _triangle_visuals: Control = %TriangleVisuals
@onready var _arrow_group: Control = %ArrowGroup
@onready var _arrow_sp: TextureRect = %ArrowSP
@onready var _arrow_pr: TextureRect = %ArrowPR
@onready var _arrow_rs: TextureRect = %ArrowRS
@onready var _broken_edge_icon: TextureRect = %BrokenEdgeIcon
@onready var _dial_flash: Polygon2D = %DialFlash
@onready var _dial_result_lbl: Label = %DialResultLabel
@onready var _dial_sub_lbl: Label = %DialSubLabel
@onready var _magician_btn: Button = %MagicianBtn
@onready var _enemy_hand: TextureRect = %EnemyHand
@onready var _player_hand: TextureRect = %PlayerHand

@onready var _btn_pause: TextureButton = %BtnPause
@onready var _rings_row: HBoxContainer = %RingsRow
@onready var _ring_widgets: Array[RingSlotWidget] = [
	%RingSlot0, %RingSlot1, %RingSlot2, %RingSlot3, %RingSlot4
]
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
@onready var _card_stage_box: TextureRect = %CardStageBox
@onready var _layer_title_lbl: Label = %LayerTitleLabel
@onready var _card_turn: TextureRect = %CardTurn
@onready var _coins_lbl: Label = %CoinsLabel
@onready var _bell_btn: TextureButton = %BellBtn

@onready var _shop_overlay: ColorRect = %ShopOverlay
@onready var _shop_coins_lbl: Label = %ShopCoinsLabel
@onready var _shop_offers_row: HFlowContainer = %ShopOffersRow
@onready var _buy_zone: DropZoneWidget = %BuyZone
@onready var _sell_zone: DropZoneWidget = %SellZone
@onready var _shop_log_lbl: Label = %ShopLogLabel
@onready var _reroll_btn: DialogButton = %RerollBtn
@onready var _next_layer_btn: DialogButton = %NextLayerBtn

@onready var _pause_popup: ColorRect = %PausePopup
@onready var _resume_btn: DialogButton = %ResumeBtn
@onready var _restart_btn: DialogButton = %RestartBtn
@onready var _menu_btn: DialogButton = %MenuBtn

@onready var _end_overlay: ColorRect = %EndOverlay
@onready var _end_title_lbl: Label = %EndTitleLabel
@onready var _end_desc_lbl: Label = %EndDescLabel
@onready var _endless_btn: DialogButton = %EndlessBtn
@onready var _retry_btn: DialogButton = %RetryBtn

@onready var _sfx_player: AudioStreamPlayer = %SfxPlayer


func _ready() -> void:
	rng.randomize()
	_portrait_base_pos[_player_portrait_frame] = _player_portrait_frame.position
	_portrait_base_pos[_enemy_portrait_frame] = _enemy_portrait_frame.position
	_apply_alpha_click_mask(_btn_pause)
	_apply_alpha_click_mask(_bell_btn)
	_connect_signals()
	_apply_button_styles()

	if RunState.pending_load_from_save:
		RunState.pending_load_from_save = false
		var loaded := run_state.load_from_disk()
		if loaded["ok"]:
			if loaded["in_shop"]:
				_open_shop()
			else:
				_start_next_battle()
			return
	_start_new_run()


func _apply_alpha_click_mask(btn: TextureButton) -> void:
	if btn.texture_normal == null:
		return
	var img: Image = btn.texture_normal.get_image()
	if img != null and not img.is_empty():
		var mask := BitMap.new()
		mask.create_from_image_alpha(img, 0.25)
		btn.texture_click_mask = mask


func _connect_signals() -> void:
	_btn_pause.pressed.connect(func() -> void: _pause_popup.visible = true)
	_resume_btn.pressed.connect(func() -> void: _pause_popup.visible = false)
	_restart_btn.pressed.connect(func() -> void:
		_pause_popup.visible = false
		_start_new_run()
	)
	_menu_btn.pressed.connect(_on_menu_pressed)
	_enemy_portrait_btn.pressed.connect(_on_poke_enemy)
	_bell_btn.pressed.connect(_on_bell_pressed)
	_bell_btn.mouse_entered.connect(func() -> void: _bell_btn.scale = Vector2(1.05, 1.05))
	_bell_btn.mouse_exited.connect(func() -> void: _bell_btn.scale = Vector2.ONE)
	_magician_btn.pressed.connect(_on_magician_flip_pressed)
	_reroll_btn.pressed.connect(_on_reroll_pressed)
	_next_layer_btn.pressed.connect(_on_leave_shop_pressed)
	_buy_zone.payload_dropped.connect(_on_shop_buy_dropped)
	_sell_zone.payload_dropped.connect(_on_sell_ring_dropped)
	_endless_btn.pressed.connect(_on_enter_endless)
	_retry_btn.pressed.connect(_start_new_run)
	_hp_bar.value_changed.connect(func(_v: float) -> void: _sync_hp_bar_shader(_hp_bar, _player_hp_graphic))
	_enemy_hp_bar.value_changed.connect(func(_v: float) -> void: _sync_hp_bar_shader(_enemy_hp_bar, _enemy_hp_graphic))

	for rw in _ring_widgets:
		rw.ring_moved.connect(_on_ring_moved)
		rw.shop_ring_dropped_on_slot.connect(_on_shop_ring_dropped_on_slot)


func _apply_button_styles() -> void:
	_buy_zone.apply_colors(Color("d6ebd9"), Color("1c7c3e"))
	_sell_zone.apply_colors(Color("f2d5d8"), Color("b8223c"))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not _end_overlay.visible and not in_shop:
			_pause_popup.visible = not _pause_popup.visible
		return

	if _end_overlay.visible or _pause_popup.visible or in_shop or _resolving_turn:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_select_gesture(GameTypes.Gesture.ROCK)
			KEY_2:
				_select_gesture(GameTypes.Gesture.SCISSORS)
			KEY_3:
				_select_gesture(GameTypes.Gesture.PAPER)
			KEY_SPACE, KEY_ENTER:
				_on_bell_pressed()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_RIGHT:
			_cycle_gesture(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_gesture(-1)


func _play_sfx(stream: AudioStream, pitch: float = 1.0) -> void:
	if _sfx_player == null or stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.pitch_scale = pitch
	_sfx_player.play()


func _start_new_run() -> void:
	run_state.reset_run()
	_last_enemy_id = ""
	_end_overlay.visible = false
	_pause_popup.visible = false
	_start_next_battle()


func _start_next_battle() -> void:
	in_shop = false
	_resolving_turn = false
	_shop_overlay.visible = false
	_rings_row.visible = false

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
	_card_turn.texture = TEX_TURN_PLAYER
	_enemy_quip_lbl.text = _pick_quip("intro", "...")
	_reset_avatar_feedback(_player_portrait_frame, _player_portrait)
	_reset_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn)
	_set_enemy_portrait_state("neutral")
	_set_player_portrait_state("neutral")

	_enemy_hand.visible = false
	_enemy_hand.position.y = ENEMY_HAND_HIDDEN_Y
	_sync_player_hand_pose()
	if DisplayServer.get_name() != "headless":
		_player_hand.position.y = PLAYER_HAND_HIDDEN_Y
		var intro_tw := create_tween()
		intro_tw.tween_property(_player_hand, "position:y", PLAYER_HAND_READY_Y, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_player_hand.position.y = PLAYER_HAND_READY_Y

	if combat.battle_over and not combat.player_won_battle:
		_show_game_over()
		return
	run_state.save_to_disk(false)
	_refresh_all()


func _pick_enemy_id(enc: GameTypes.EncounterType) -> String:
	if enc == GameTypes.EncounterType.BOSS:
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
	if combat == null or not combat.can_player_pick_gesture(g):
		return
	selected_gesture = g
	_play_sfx(SFX_CLICK, 1.0 + float(int(g)) * 0.08)
	_refresh_all()


func _cycle_gesture(dir: int) -> void:
	for step in range(1, 4):
		var candidate := posmod(int(selected_gesture) + dir * step, 3) as GameTypes.Gesture
		if combat != null and combat.can_player_pick_gesture(candidate):
			_select_gesture(candidate)
			return


func _on_poke_enemy() -> void:
	if combat == null:
		return
	_play_sfx(SFX_CLICK, 1.35)
	_set_enemy_portrait_state("hurt")
	_enemy_fx_icon.texture = TEX_FX_EXCLAIM
	_enemy_fx_icon.visible = true
	_enemy_quip_lbl.text = _pick_quip("poke", "Jangan sentuh!")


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
	if combat != null and combat.try_magician_flip():
		_play_sfx(SFX_CONFIRM, 1.2)
		_play_dial_impact("FLIP!", "Segitiga Terputar", Color(0.35, 0.72, 1.0), 0, false)
		_refresh_all()


func _on_bell_pressed() -> void:
	if combat == null or combat.battle_over or _resolving_turn:
		return
	if not combat.can_player_pick_gesture(selected_gesture):
		_cycle_gesture(1)
		return

	_play_sfx(SFX_CLICK, 0.9)
	_card_turn.texture = TEX_TURN_ENEMY
	_ring_bell_visual()

	var rep := combat.resolve_turn(selected_gesture)
	_update_enemy_hand_texture(rep["enemy_gesture"] as GameTypes.Gesture)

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
			if not rep["shattered_rings"].is_empty():
				sub_parts.append("Kaca Pecah!")
			if rep["locked_finger"] != -1:
				sub_parts.append("%s Terkunci!" % GameTypes.finger_name(rep["locked_finger"]))

	if rep["boss_event"] == "invert":
		sub_parts.append("Terbalik!")
	elif rep["boss_event"] == "break_edge":
		sub_parts.append("Jalur Putus!")
	if rep.get("bag_refilled", false):
		sub_parts.append("Marah!")

	var sub_txt := " | ".join(sub_parts)
	var outcome := rep["outcome"] as GameTypes.Outcome
	var ring_cnt := int(rep["ring_triggers"].size())

	if DisplayServer.get_name() == "headless":
		_apply_turn_visuals(rep, outcome, main_txt, sub_txt, impact_col, ring_cnt, hurt_flash)
		if combat.battle_over:
			if combat.player_won_battle:
				_handle_battle_victory()
			else:
				_show_game_over()
		else:
			_card_turn.texture = TEX_TURN_PLAYER
			_refresh_all()
		return

	_resolving_turn = true
	_turn_seq += 1
	var my_turn_seq := _turn_seq
	_enemy_hand.visible = false
	_enemy_hand.position.y = ENEMY_HAND_HIDDEN_Y

	var seq_tw := create_tween()
	# 1. Wind-up: player hand pulls back before clash.
	seq_tw.tween_property(_player_hand, "position:y", PLAYER_HAND_PULL_Y, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 2. Clash forward: enemy hand reveals and lunges in while player hand strikes forward.
	seq_tw.tween_callback(func() -> void:
		if my_turn_seq != _turn_seq:
			return
		_enemy_hand.visible = true
		_play_sfx(SFX_BELL, 1.0)
	)
	seq_tw.tween_property(_player_hand, "position:y", PLAYER_HAND_CLASH_Y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	seq_tw.parallel().tween_property(_enemy_hand, "position:y", ENEMY_HAND_CLASH_Y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Impact inside the dial + recoil back to ready position.
	seq_tw.tween_callback(func() -> void:
		if my_turn_seq != _turn_seq:
			return
		_apply_turn_visuals(rep, outcome, main_txt, sub_txt, impact_col, ring_cnt, hurt_flash)
		if not combat.can_player_pick_gesture(selected_gesture):
			_cycle_gesture(1)
		_refresh_all()
		if hurt_flash:
			_player_hand.texture = TEX_PH_HURT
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
		if combat.battle_over:
			if combat.player_won_battle:
				_handle_battle_victory()
			else:
				_show_game_over()
		else:
			_card_turn.texture = TEX_TURN_PLAYER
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
	match outcome:
		GameTypes.Outcome.WIN:
			_set_enemy_portrait_state("hurt")
			_set_player_portrait_state("smug")
			_enemy_fx_icon.texture = TEX_FX_GLOOM
			_enemy_fx_icon.visible = true
			_play_sfx(SFX_CONFIRM, 1.1)
			var dmg_e := int(rep.get("damage_to_enemy", 0))
			if dmg_e > 0:
				_play_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn, AVATAR_RED_FLASH, true)
			if rep.get("poisoned", false):
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_RED_FLASH, true)
			else:
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_GREEN_FLASH, false)
			if dmg_e > 0 and dmg_e <= 12 and combat.enemy_def.quips.has("small_hit"):
				quip_text = _pick_quip("small_hit", "")
			else:
				quip_text = _pick_quip("hurt", "")
		GameTypes.Outcome.DRAW:
			_set_enemy_portrait_state("neutral")
			_set_player_portrait_state("neutral")
			_enemy_fx_icon.visible = false
			quip_text = _pick_quip("draw", "")
			if rep.get("poisoned", false):
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_RED_FLASH, true)
		GameTypes.Outcome.LOSE:
			_set_enemy_portrait_state("smug")
			_set_player_portrait_state("shock")
			_enemy_fx_icon.texture = TEX_FX_EXCLAIM
			_enemy_fx_icon.visible = true
			_player_hand.texture = TEX_PH_HURT
			_play_avatar_feedback(_enemy_portrait_frame, _enemy_portrait_btn, AVATAR_GREEN_FLASH, false)
			if int(rep.get("damage_to_player", 0)) > 0 or rep.get("poisoned", false):
				_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_RED_FLASH, true)
			quip_text = _pick_quip("win", "")

	if rep["boss_event"] == "invert":
		quip_text = _pick_quip("invert", "Aturan berubah.")
	elif rep["boss_event"] == "break_edge":
		quip_text = _pick_quip("break_edge", "Satu jalur putus!")
	elif rep.get("bag_refilled", false):
		var enrage_q := _pick_quip("enrage", "")
		if enrage_q != "":
			quip_text = enrage_q

	if quip_text != "":
		_enemy_quip_lbl.text = quip_text

	_play_dial_impact(main_txt, sub_txt, impact_col, ring_cnt, hurt_flash)


func _play_dial_impact(main_text: String, sub_text: String, col: Color, ring_count: int, hurt_flash: bool) -> void:
	_impact_seq += 1
	var my_seq := _impact_seq
	if _impact_tween != null and _impact_tween.is_valid():
		_impact_tween.kill()

	_dial_result_lbl.text = main_text
	_dial_result_lbl.add_theme_color_override("font_color", col)
	_dial_result_lbl.visible = true
	_dial_result_lbl.modulate.a = 1.0
	_dial_result_lbl.scale = Vector2(0.35, 0.35)

	_dial_sub_lbl.text = sub_text
	_dial_sub_lbl.visible = sub_text != ""
	_dial_sub_lbl.modulate.a = 1.0

	_dial_flash.color = Color(col.r, col.g, col.b, 0.50)
	_law_dial.scale = Vector2(1.12, 1.12)
	_triangle_visuals.modulate.a = 0.18

	_impact_tween = create_tween().set_parallel(true)
	_impact_tween.tween_property(_dial_result_lbl, "scale", Vector2(1.22, 1.22), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_impact_tween.tween_property(_dial_result_lbl, "scale", Vector2.ONE, 0.10).set_delay(0.10)
	_impact_tween.tween_property(_law_dial, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_impact_tween.tween_property(_dial_flash, "color:a", 0.0, 0.30)

	# Micro screen-shake on TabletopArea.
	var shake_tw := create_tween()
	var amp := 7.0 if hurt_flash or ring_count > 0 else 4.0
	shake_tw.tween_property(_tabletop_area, "position", Vector2(amp, -amp * 0.6), 0.03)
	shake_tw.tween_property(_tabletop_area, "position", Vector2(-amp * 0.8, amp * 0.5), 0.04)
	shake_tw.tween_property(_tabletop_area, "position", Vector2(amp * 0.4, -amp * 0.3), 0.04)
	shake_tw.tween_property(_tabletop_area, "position", Vector2.ZERO, 0.05)

	# Ascending ring chimes (Balatro-style feedback).
	for i in range(mini(ring_count, 4)):
		var chime_tw := create_tween()
		chime_tw.tween_interval(0.06 * float(i + 1))
		chime_tw.tween_callback(_play_sfx.bind(SFX_CONFIRM, 1.05 + float(i) * 0.12))

	# Hold then fade out number and restore triangle visuals.
	var fade_tw := create_tween()
	fade_tw.tween_interval(0.55)
	fade_tw.tween_callback(func() -> void:
		if my_seq == _impact_seq and hurt_flash and not battle_over_safe():
			_sync_player_hand_pose()
	)
	fade_tw.tween_interval(0.25)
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
	match selected_gesture:
		GameTypes.Gesture.ROCK:
			_player_hand.texture = TEX_PH_ROCK
		GameTypes.Gesture.SCISSORS:
			_player_hand.texture = TEX_PH_SCISSORS
		GameTypes.Gesture.PAPER:
			_player_hand.texture = TEX_PH_PAPER


func _handle_battle_victory() -> void:
	var enc := run_state.current_encounter_type()
	var clear_coins := 4 if enc == GameTypes.EncounterType.NORMAL else (6 if enc == GameTypes.EncounterType.ELITE else 10)
	run_state.coins += clear_coins

	if run_state.layer == 5 and enc == GameTypes.EncounterType.BOSS and not run_state.endless_unlocked:
		run_state.endless_unlocked = true
		_show_victory_screen()
		return

	var go_shop := run_state.advance_after_win()
	if go_shop:
		_open_shop()
	else:
		_start_next_battle()


func _open_shop() -> void:
	in_shop = true
	combat = null
	_set_player_portrait_state("happy")
	_shop_overlay.visible = true
	_rings_row.visible = true
	_shop_log_lbl.text = "Menang Bos! Seret barang ke Keranjang atau double-click untuk beli."
	_roll_shop_offers()
	run_state.save_to_disk(true)
	_refresh_all()


func _roll_shop_offers() -> void:
	shop_offers.clear()

	var all_r := GameCatalog.all_rings().duplicate()
	for i in range(all_r.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = all_r[i]
		all_r[i] = all_r[j]
		all_r[j] = tmp
	for i in range(mini(3, all_r.size())):
		var r: GameCatalog.RingDef = all_r[i]
		shop_offers.append({
			"type": "ring",
			"id": r.id,
			"title": r.display_name,
			"cost": r.shop_cost,
			"desc": r.desc,
			"sold": false,
			"can_buy": true,
		})

	var glove_pool: Array = []
	for g in GameCatalog.all_gloves():
		if g.id != run_state.glove_id and g.id != "bare_hands":
			glove_pool.append(g)
	if not glove_pool.is_empty():
		var g_def: GameCatalog.GloveDef = glove_pool[rng.randi_range(0, glove_pool.size() - 1)]
		shop_offers.append({
			"type": "glove",
			"id": g_def.id,
			"title": g_def.display_name,
			"cost": 12,
			"desc": "Umum: %s\nBatu: %s" % [g_def.general_desc, g_def.rock_desc],
			"sold": false,
			"can_buy": true,
		})

	var upg_g := rng.randi_range(0, 2) as GameTypes.Gesture
	shop_offers.append({
		"type": "upgrade",
		"gesture": upg_g,
		"title": "Upgrade %s (+10)" % GameTypes.gesture_name(upg_g),
		"cost": 6,
		"desc": "Naikkan Base Damage %s permanen +10." % GameTypes.gesture_name(upg_g),
		"sold": false,
		"can_buy": true,
	})

	shop_offers.append({
		"type": "bandage",
		"title": "Perban (+30 HP)",
		"cost": 6,
		"desc": "Memulihkan 30 HP pada nyawa aktif.",
		"sold": false,
		"can_buy": run_state.current_life_hp < GameTypes.LIFE_MAX_HP,
	})

	if run_state.lives < GameTypes.MAX_LIVES and rng.randf() < 0.45:
		shop_offers.append({
			"type": "extra_life",
			"title": "Jantung Cadangan",
			"cost": 16,
			"desc": "Menambah +1 Nyawa (maksimal 3).",
			"sold": false,
			"can_buy": true,
		})

	_rebuild_shop_cards()


func _rebuild_shop_cards() -> void:
	for c in _shop_offers_row.get_children():
		c.queue_free()
	for i in range(shop_offers.size()):
		var card := SHOP_ITEM_SCENE.instantiate() as ShopItemWidget
		card.shop_index = i
		card.item_clicked.connect(_on_shop_quick_buy)
		_shop_offers_row.add_child(card)
		card.refresh(shop_offers[i], run_state.coins)


func _on_reroll_pressed() -> void:
	if run_state.coins < 3:
		_shop_log_lbl.text = "Koin tidak cukup untuk Reroll (butuh 3 Koin)."
		return
	run_state.coins -= 3
	_play_sfx(SFX_BELL, 1.2)
	_roll_shop_offers()
	_shop_log_lbl.text = "Stok toko di-reroll!"
	_refresh_all()


func _on_shop_quick_buy(shop_idx: int) -> void:
	_buy_shop_offer(shop_idx, -1)


func _on_shop_buy_dropped(data: Dictionary) -> void:
	_buy_shop_offer(int(data.get("shop_index", -1)), -1)


func _on_shop_ring_dropped_on_slot(shop_idx: int, target_slot: int) -> void:
	_buy_shop_offer(shop_idx, target_slot)


func _buy_shop_offer(shop_idx: int, target_slot: int) -> void:
	if shop_idx < 0 or shop_idx >= shop_offers.size():
		return
	var offer := shop_offers[shop_idx]
	if offer.get("sold", false):
		return
	var cost := int(offer["cost"])
	if run_state.coins < cost:
		_shop_log_lbl.text = "Koin tidak cukup (%d/%d)." % [run_state.coins, cost]
		return

	match offer["type"]:
		"ring":
			var slot := target_slot if target_slot != -1 else run_state.first_empty_ring_slot()
			if slot == -1 or not run_state.equip_ring(slot, offer["id"]):
				_shop_log_lbl.text = "Slot jari penuh! Jual cincin lama dulu."
				return
		"glove":
			run_state.glove_id = offer["id"]
		"upgrade":
			run_state.upgrade_gesture(offer["gesture"])
		"bandage":
			if run_state.current_life_hp >= GameTypes.LIFE_MAX_HP:
				_shop_log_lbl.text = "HP nyawa aktif sudah penuh."
				return
			run_state.heal_active_life(30)
			_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_GREEN_FLASH, false)
		"extra_life":
			if not run_state.add_extra_life():
				_shop_log_lbl.text = "Nyawa sudah maksimal (3)."
				return
			_play_avatar_feedback(_player_portrait_frame, _player_portrait, AVATAR_GREEN_FLASH, false)

	run_state.coins -= cost
	offer["sold"] = true
	_play_sfx(SFX_CONFIRM, 1.0)
	_shop_log_lbl.text = "Membeli %s!" % offer["title"]
	_refresh_all()


func _on_ring_moved(from_idx: int, to_idx: int) -> void:
	if run_state.swap_or_move_ring(from_idx, to_idx):
		_play_sfx(SFX_CLICK, 1.1)
		_shop_log_lbl.text = "Cincin dipindah dari %s ke %s." % [GameTypes.finger_name(from_idx), GameTypes.finger_name(to_idx)]
		_refresh_all()


func _on_sell_ring_dropped(data: Dictionary) -> void:
	var idx := int(data.get("slot_index", -1))
	var refund := run_state.sell_ring(idx)
	if refund > 0:
		_play_sfx(SFX_CONFIRM, 0.85)
		_shop_log_lbl.text = "Cincin dijual seharga +$%d." % refund
		_refresh_all()


func _on_leave_shop_pressed() -> void:
	run_state.advance_after_shop()
	_start_next_battle()


func _show_victory_screen() -> void:
	_end_title_lbl.text = "DIMENSI DITAKLUKKAN!"
	_end_desc_lbl.text = "Kamu mengalahkan Hakim Dimensi di Lapisan 5 dengan sisa %d Nyawa dan $%d." % [run_state.lives, run_state.coins]
	_endless_btn.visible = true
	_retry_btn.label_text = "Main Lagi"
	_end_overlay.visible = true
	_refresh_all()


func _show_game_over() -> void:
	RunState.clear_save()
	var enemy_name := combat.enemy_def.display_name if combat != null else "Musuh"
	_end_title_lbl.text = "GAME OVER"
	_end_desc_lbl.text = "%s mengakhiri run kamu di Lapisan %d.\nPermadeath: semua sarung tangan dan cincin rontok!" % [enemy_name, run_state.layer]
	_endless_btn.visible = false
	_retry_btn.label_text = "COBA LAGI"
	_end_overlay.visible = true
	_refresh_all()


func _on_enter_endless() -> void:
	_end_overlay.visible = false
	run_state.endless_mode = true
	_open_shop()


func _on_menu_pressed() -> void:
	if not _end_overlay.visible:
		run_state.save_to_disk(in_shop)
	get_tree().change_scene_to_file(START_MENU_SCENE_PATH)


func _refresh_all() -> void:
	_coins_lbl.text = "$ %d" % run_state.coins
	_shop_coins_lbl.text = "$ %d" % run_state.coins
	_layer_title_lbl.text = LAYER_TITLES[clampi(run_state.layer - 1, 0, LAYER_TITLES.size() - 1)]

	match run_state.encounter_index:
		0:
			_card_stage_box.texture = TEX_STAGE_1
		1:
			_card_stage_box.texture = TEX_STAGE_2
		_:
			_card_stage_box.texture = TEX_STAGE_3

	if combat != null:
		_refresh_battle()
	else:
		_refresh_shop()

	_refresh_player_bar()


func _refresh_battle() -> void:
	_enemy_name_lbl.text = combat.enemy_def.display_name
	var atk_extra := " (x%.1f!)" % combat.gambler_damage_mult if combat.gambler_damage_mult > 1.0 else ""
	var enrage_extra := " | Marah x%d" % combat.enrage_stacks if combat.enrage_stacks > 0 else ""
	var enemy_tip := _wrap_tooltip("%s  |  ATK: %d%s%s\nEfek: %s\n(Klik avatar untuk menyentuh)" % [
		combat.enemy_def.display_name, combat.enemy_attack, atk_extra, enrage_extra, combat.enemy_def.gimmick_desc
	])
	_enemy_portrait_btn.tooltip_text = enemy_tip
	_enemy_name_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	_enemy_name_lbl.tooltip_text = enemy_tip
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
		pill.tooltip_text = _wrap_tooltip(cdef.desc)
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.add_theme_color_override("font_color", Color("7a00b8"))
		pill.add_theme_font_size_override("font_size", 11)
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

	_add_bag_counter(TEX_ICO_PAPER, counts[GameTypes.Gesture.PAPER], "Stok Kertas terlihat")
	_add_bag_counter(TEX_ICO_SCISSOR, counts[GameTypes.Gesture.SCISSORS], "Stok Gunting terlihat")
	_add_bag_counter(TEX_ICO_ROCK, counts[GameTypes.Gesture.ROCK], "Stok Batu terlihat")
	if hidden_count > 0:
		_add_mystery_bag_counter(hidden_count)

	# Law Triangle arrows (Normal vs Inverted + Broken edge)
	var inverted := combat.triangle_mode == GameTypes.TriangleMode.INVERTED
	_update_law_triangle(inverted, combat.broken_pair)

	_magician_btn.visible = run_state.glove_id == "magician" and combat.glove_effects_enabled()
	_magician_btn.disabled = combat.magician_flip_used

	# Player hand pose
	_sync_player_hand_pose()


func _add_bag_counter(tex: Texture2D, count: int, tip: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	if tip != "":
		row.tooltip_text = "%s: %dx" % [tip, count]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(24, 24)
	ico.texture = tex
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ico)
	var lbl := Label.new()
	lbl.text = "%dx" % count
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color.BLACK)
	lbl.add_theme_font_size_override("font_size", 15)
	row.add_child(lbl)
	_bag_container.add_child(row)


func _add_mystery_bag_counter(count: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = _wrap_tooltip("Stok Acak Tertutup (?): %d gestur tersembunyi (bisa Batu, Gunting, atau Kertas)" % count)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(22, 22)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("7a00b8")
	sb.border_color = Color.BLACK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	badge.add_theme_stylebox_override("panel", sb)
	var q_mark := Label.new()
	q_mark.text = "?"
	q_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q_mark.add_theme_color_override("font_color", Color.WHITE)
	q_mark.add_theme_font_size_override("font_size", 13)
	badge.add_child(q_mark)
	row.add_child(badge)
	var lbl := Label.new()
	lbl.text = "%dx" % count
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color("7a00b8"))
	lbl.add_theme_font_size_override("font_size", 15)
	row.add_child(lbl)
	_bag_container.add_child(row)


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
	return Color.WHITE


func _refresh_shop() -> void:
	_reroll_btn.disabled = run_state.coins < 3
	var cards := _shop_offers_row.get_children()
	for i in range(mini(cards.size(), shop_offers.size())):
		var card := cards[i] as ShopItemWidget
		if card != null:
			card.refresh(shop_offers[i], run_state.coins)


func _refresh_player_bar() -> void:
	_sync_hp_bar_shader(_hp_bar, _player_hp_graphic)
	var p_hp_tw := create_tween()
	p_hp_tw.tween_property(_hp_bar, "value", float(run_state.current_life_hp), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hp_val_lbl.text = "%d / %d" % [run_state.current_life_hp, GameTypes.LIFE_MAX_HP]
	for i in range(GameTypes.MAX_LIVES):
		_heart_icons[i].texture = TEX_HEART_FULL if i < run_state.lives else TEX_HEART_BROKEN

	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var glove_tip := _wrap_tooltip("%s\nUmum: %s\nBatu: %s" % [g_def.display_name, g_def.general_desc, g_def.rock_desc])
	_player_box.tooltip_text = glove_tip
	_player_portrait_frame.tooltip_text = glove_tip

	var active_fingers: Array[int] = []
	if not in_shop:
		active_fingers = GameTypes.active_fingers_for_gesture(selected_gesture)
	for i in range(GameTypes.FINGER_COUNT):
		var locked := combat != null and combat.is_finger_locked(i)
		var highlighted := (not in_shop) and active_fingers.has(i) and not locked
		_ring_widgets[i].refresh(run_state.ring_slots[i], locked, highlighted, in_shop)


func _wrap_tooltip(raw: String, max_cols: int = 38) -> String:
	var out_lines: Array[String] = []
	for line in raw.split("\n"):
		if line.length() <= max_cols:
			out_lines.append(line)
			continue
		var cur := ""
		for word in line.split(" "):
			if cur == "":
				cur = word
			elif cur.length() + 1 + word.length() <= max_cols:
				cur += " " + word
			else:
				out_lines.append(cur)
				cur = word
		if cur != "":
			out_lines.append(cur)
	return "\n".join(out_lines)


func _sync_hp_bar_shader(bar: ProgressBar, graphic: ColorRect) -> void:
	var mat := graphic.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fill_ratio", clampf(bar.value / maxf(bar.max_value, 1.0), 0.0, 1.0))
