extends Control

## Standalone Shop scene (scenes/shop.tscn): Cabinet rack, Gloves/Rings/Pills, SellZone, Sidebar & Reroll Bell.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const START_MENU_SCENE_PATH := "res://scenes/start_menu.tscn"

const CharacterVoiceUtil := preload("res://scripts/audio/character_voice.gd")
const ShopTooltipUtil := preload("res://scripts/ui/shop_tooltip.gd")
const TutorialOverlayType := preload("res://scripts/ui/tutorial_overlay.gd")
const DialogButtonScene := preload("res://scenes/ui/dialog_button.tscn")
const FONT_TITLE := preload("res://assets/fonts/DelaGothicOne-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/DaysOne-Regular.ttf")
const TEX_BELL_IDLE := preload("res://assets/ui/icons/icon_bell_idle.png")
const TEX_BELL_RANG := preload("res://assets/ui/icons/icon_bell_rang.png")
const TEX_SHOP_RING := preload("res://assets/shop/shop_ring_base.png")
const TEX_SHOP_PILL := preload("res://assets/shop/shop_pill_base.png")
const TEX_HEART_FULL := preload("res://assets/ui/icons/icon_heart_full.png")
const TEX_HEART_BROKEN := preload("res://assets/ui/icons/icon_heart_broken.png")

const SHOP_GLOVE_IDS := ["boxing", "medic", "magician", "iron"]
const SHOP_GLOVE_TEX := ShopTooltipUtil.GLOVE_TEX
const RING_COLORS := GameCatalog.RING_COLORS
const PILL_COLORS := [
	Color("ff4458"),
	Color("38e5be"),
	Color("a654ff"),
	Color("ffc629"),
]
const SHOPKEEPER_QUIPS := [
	"Selamat datang..",
	"Pilih yang pas buat strategimu.",
	"Atur posisi cincinmu dulu.",
	"Bunyiin bel kalau mau stok baru ($3).",
]

var run_state: RunState = RunState.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var shop_offers: Array[Dictionary] = []
var _shop_slots: Array[ShopShelfSlot] = []
var _bell_ring_seq: int = 0
var _leaving: bool = false
var _kb_selected_ring_idx: int = -1
var _pause_return_focus: Control = null
var _voice_player: AudioStreamPlayer
var _quip_state: Dictionary = {}
var _last_displayed_coins: int = -1

var _upgrade_popup: ColorRect = null
var _upgrade_title_lbl: Label = null
var _upgrade_glove_desc_lbl: Label = null
var _upgrade_glove_btn: DialogButton = null
var _upgrade_ring_desc_lbl: Label = null
var _upgrade_ring_choices_box: VBoxContainer = null
var _upgrade_ring_choice_btns: Array[Button] = []
var _upgrade_ring_btn: DialogButton = null
var _upgrade_gesture_desc_lbl: Label = null
var _upgrade_gesture_choice_btns: Array[Button] = []
var _upgrade_gesture_btn: DialogButton = null
var _upgrade_defer_btn: DialogButton = null
var _pending_upgrade_btn: DialogButton = null
var _selected_refine_slot: int = -1
var _selected_training_gesture: GameTypes.Gesture = GameTypes.Gesture.ROCK

@onready var _btn_pause: TextureButton = %BtnPause
@onready var _rings_row: HBoxContainer = %RingsRow
@onready var _ring_widgets: Array[RingSlotWidget] = [
	%RingSlot0, %RingSlot1, %RingSlot2, %RingSlot3, %RingSlot4
]
@onready var _hp_stat_icon: TextureRect = %HpStatIcon
@onready var _hp_bar_fill: ColorRect = %HpBarFill
@onready var _hp_lbl: Label = %HpLabel
@onready var _heart_icons: Array[TextureRect] = [%Heart0, %Heart1, %Heart2]
@onready var _atk_sword_icon: TextureRect = %AtkSwordIcon
@onready var _atk_rock_lbl: Label = %AtkRockLabel
@onready var _atk_scissors_lbl: Label = %AtkScissorsLabel
@onready var _atk_paper_lbl: Label = %AtkPaperLabel
@onready var _glove_badge_btn: TextureButton = %GloveBadgeBtn
@onready var _shop_tooltip: PanelContainer = %ShopTooltip
@onready var _sell_zone: DropZoneWidget = %SellZone
@onready var _shop_slots_root: Control = %ShopSlots
@onready var _next_layer_btn: DialogButton = %NextLayerBtn
@onready var _quip_lbl: Label = %ShopkeeperQuipLabel
@onready var _shopkeeper_btn: TextureButton = %ShopkeeperPortraitBtn
@onready var _player_stats_dock: PanelContainer = %PlayerStatsDock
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
	_load_run_state()
	UiTheme.apply_alpha_click_mask(_btn_pause)
	UiTheme.apply_alpha_click_mask(_bell_btn)
	_bell_btn.focus_mode = Control.FOCUS_ALL
	_btn_pause.focus_mode = Control.FOCUS_NONE
	_shopkeeper_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.attach_focus_ring(_bell_btn, 2.0, UiTheme.COL_GOLD, 2.5)
	_wire_pause_focus_navigation()
	var audio := _get_audio()
	if audio != null:
		audio.mark_skip_auto_click(_bell_btn)
		audio.mark_skip_auto_click(_shopkeeper_btn)
		audio.play_shop_bgm()
	_build_shop_slots()
	_build_endless_upgrade_ui()
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "ShopkeeperVoice"
	_voice_player.bus = &"SFX"
	add_child(_voice_player)
	_connect_signals()
	_hp_stat_icon.texture = ShopTooltipUtil.stat_icon("hp")
	_atk_sword_icon.texture = ShopTooltipUtil.stat_icon("atk")
	_glove_badge_btn.focus_mode = Control.FOCUS_NONE
	_shopkeeper_btn.tooltip_text = ""
	_bell_hint_lbl.text = "REROLL $3"
	_bell_btn.tooltip_text = ""
	_say_shopkeeper("Selamat datang..")
	_roll_shop_offers()
	run_state.save_to_disk(true)
	_refresh_all()
	_maybe_start_shop_tutorial()
	_maybe_open_endless_upgrade_intermission()


func _load_run_state() -> void:
	if RunState.active_run != null:
		run_state = RunState.active_run
		RunState.active_run = null
		return
	if RunState.pending_load_from_save:
		RunState.pending_load_from_save = false
		var loaded := run_state.load_from_disk()
		if loaded["ok"]:
			return
	run_state.reset_run()
	run_state.coins = 30 # Standalone launch fallback (F6 editor preview)


func _connect_signals() -> void:
	_btn_pause.pressed.connect(func() -> void:
		if _is_leaving_or_transitioning():
			return
		_open_pause_popup()
	)
	_resume_btn.pressed.connect(func() -> void:
		if _is_leaving_or_transitioning():
			return
		_close_pause_popup()
	)
	_restart_btn.pressed.connect(_on_restart_pressed)
	_menu_btn.pressed.connect(_on_menu_pressed)
	_shopkeeper_btn.pressed.connect(_on_poke_shopkeeper)
	_bell_btn.pressed.connect(_on_reroll_pressed)
	_bell_btn.mouse_entered.connect(func() -> void:
		if not _is_shop_input_blocked():
			_bell_btn.scale = Vector2(1.05, 1.05)
			_show_bell_tooltip()
	)
	_bell_btn.mouse_exited.connect(func() -> void:
		_bell_btn.scale = Vector2.ONE
		_hide_tooltip()
	)
	_bell_btn.focus_entered.connect(_show_bell_tooltip)
	_bell_btn.focus_exited.connect(_hide_tooltip)
	_glove_badge_btn.mouse_entered.connect(_show_equipped_glove_tooltip)
	_glove_badge_btn.mouse_exited.connect(_hide_tooltip)
	_next_layer_btn.pressed.connect(_on_leave_shop_pressed)
	_sell_zone.payload_dropped.connect(_on_sell_ring_dropped)
	_sell_zone.zone_activated.connect(_on_sell_zone_keyboard_activated)
	if _tutorial_overlay != null:
		_tutorial_overlay.finished.connect(func(_ok: bool) -> void: _sync_shop_interactivity())

	for rw in _ring_widgets:
		rw.ring_moved.connect(_on_ring_moved)
		rw.shop_ring_dropped_on_slot.connect(_on_shop_ring_dropped_on_slot)
		rw.slot_activated.connect(_on_ring_slot_keyboard_activated)
		rw.slot_hover_changed.connect(_on_ring_slot_hover_changed)


func _unhandled_input(event: InputEvent) -> void:
	if _is_leaving_or_transitioning():
		return
	if event is InputEventKey and event.pressed and not event.echo and not _has_shortcut_modifier(event):
		match event.keycode:
			KEY_ESCAPE:
				if _pause_popup.visible:
					_close_pause_popup()
				elif _upgrade_popup != null and _upgrade_popup.visible:
					_close_endless_upgrade_popup()
				elif _kb_selected_ring_idx != -1:
					_clear_kb_selection("Pilihan dibatalkan.", true)
				else:
					_open_pause_popup()
				_mark_input_handled()
			KEY_BACKSPACE:
				if not _pause_popup.visible and _kb_selected_ring_idx != -1:
					_clear_kb_selection("Pilihan dibatalkan.", true)
					_mark_input_handled()
			KEY_R:
				if not _is_shop_input_blocked():
					_on_reroll_pressed()
					_mark_input_handled()


static func _has_shortcut_modifier(event: InputEventKey) -> bool:
	return event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed


func _mark_input_handled() -> void:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _build_shop_slots() -> void:
	_shop_slots.clear()
	for i in range(3):
		_add_shop_slot(i, "ring", Vector2(588.0 + i * 82.0, 333.0), Vector2(78.0, 88.0))
	for i in range(4):
		_add_shop_slot(3 + i, "pill", Vector2(588.0 + i * 61.5, 475.0), Vector2(61.0, 102.0))
	var glove_coords := [
		Vector2(102.0, 130.0),
		Vector2(306.0, 130.0),
		Vector2(102.0, 348.0),
		Vector2(306.0, 348.0),
	]
	for i in range(SHOP_GLOVE_IDS.size()):
		_add_shop_slot(7 + i, "glove", glove_coords[i], Vector2(192.0, 200.0))


func _add_shop_slot(idx: int, kind: String, pos: Vector2, sz: Vector2) -> void:
	var slot := ShopShelfSlot.new()
	slot.position = pos
	slot.configure(idx, kind, sz)
	slot.slot_clicked.connect(_on_shop_quick_buy)
	slot.slot_hover_changed.connect(_on_shop_slot_hover_changed)
	_shop_slots_root.add_child(slot)
	_shop_slots.append(slot)


func _roll_shop_offers() -> void:
	shop_offers.clear()

	# Indices 0..2: 3 random Rings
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

	# Indices 3..6: 4 Pills
	shop_offers.append({
		"type": "bandage",
		"title": "Pil Perban (+30 HP)",
		"cost": 6,
		"desc": "Memulihkan 30 HP pada nyawa aktif.",
		"sold": false,
		"can_buy": run_state.current_life_hp < GameTypes.LIFE_MAX_HP,
	})

	var gestures: Array[GameTypes.Gesture] = [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.Gesture.PAPER]
	for i in range(gestures.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp_g := gestures[i]
		gestures[i] = gestures[j]
		gestures[j] = tmp_g

	for i in range(2):
		var g_up := gestures[i]
		shop_offers.append({
			"type": "upgrade",
			"gesture": g_up,
			"title": "Pil %s (+10 ATK)" % GameTypes.gesture_name(g_up),
			"cost": 6,
			"desc": "Naikkan Base Damage %s permanen +10." % GameTypes.gesture_name(g_up),
			"sold": false,
			"can_buy": true,
		})

	if run_state.lives < GameTypes.MAX_LIVES:
		shop_offers.append({
			"type": "extra_life",
			"title": "Pil Jantung (+1 Nyawa)",
			"cost": 16,
			"desc": "Menambah +1 Nyawa (maksimal 3).",
			"sold": false,
			"can_buy": true,
		})
	else:
		var g_last := gestures[2]
		shop_offers.append({
			"type": "upgrade",
			"gesture": g_last,
			"title": "Pil %s (+10 ATK)" % GameTypes.gesture_name(g_last),
			"cost": 6,
			"desc": "Naikkan Base Damage %s permanen +10." % GameTypes.gesture_name(g_last),
			"sold": false,
			"can_buy": true,
		})

	# Indices 7..10: 4 Gloves in the 2x2 compartment
	for g_id in SHOP_GLOVE_IDS:
		var g_def := GameCatalog.get_glove(g_id)
		shop_offers.append({
			"type": "glove",
			"id": g_def.id,
			"title": g_def.display_name,
			"cost": 12,
			"desc": "Umum: %s\nBatu: %s" % [g_def.general_desc, g_def.rock_desc],
			"sold": false,
			"can_buy": run_state.glove_id != g_def.id,
		})


func _get_audio() -> Node:
	return get_node_or_null("/root/AudioManager")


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


func _process(delta: float) -> void:
	if _pause_popup.visible or _leaving:
		return
	CharacterVoiceUtil.tick_bubble(delta, _quip_state, _quip_lbl, _voice_player, "shopkeeper")


func _say_shopkeeper(text: String, mood: String = "neutral") -> void:
	CharacterVoiceUtil.start_bubble(_quip_state, _quip_lbl, text, mood, "shopkeeper")


func _on_poke_shopkeeper() -> void:
	if _is_shop_input_blocked():
		return
	_clear_kb_selection()
	var audio := _get_audio()
	if audio != null:
		audio.play_ui_click(1.25)
	var prev := _quip_lbl.text
	for _i in range(4):
		var candidate: String = SHOPKEEPER_QUIPS[rng.randi_range(0, SHOPKEEPER_QUIPS.size() - 1)]
		if candidate != prev:
			_say_shopkeeper(candidate)
			return
	_say_shopkeeper(SHOPKEEPER_QUIPS[0])


func _on_reroll_pressed() -> void:
	if _is_shop_input_blocked():
		return
	_clear_kb_selection()
	var audio := _get_audio()
	if run_state.coins < 3:
		if audio != null:
			audio.play_ui_click(0.75)
		_say_shopkeeper("Koin kurang untuk Reroll ($3).")
		return
	run_state.coins -= 3
	_ring_bell_visual()
	if audio != null:
		audio.play_bell(1.2)
	_roll_shop_offers()
	run_state.save_to_disk(true)
	_say_shopkeeper("Stok baru siap!")
	_refresh_all()


func _on_shop_quick_buy(shop_idx: int) -> void:
	if _is_shop_input_blocked():
		return
	_clear_kb_selection()
	var had_focus := shop_idx >= 0 and shop_idx < _shop_slots.size() and _shop_slots[shop_idx].has_focus()
	_buy_shop_offer(shop_idx, -1)
	if had_focus and is_inside_tree() and (shop_idx < 0 or shop_idx >= _shop_slots.size() or not _shop_slots[shop_idx].is_visible_in_tree()):
		_focus_fallback_after_slot_sold(shop_idx)


func _on_shop_ring_dropped_on_slot(shop_idx: int, target_slot: int) -> void:
	if _is_shop_input_blocked():
		return
	_clear_kb_selection()
	_buy_shop_offer(shop_idx, target_slot)


func _buy_shop_offer(shop_idx: int, target_slot: int) -> void:
	if _is_shop_input_blocked():
		return
	if shop_idx < 0 or shop_idx >= shop_offers.size():
		return
	var offer := shop_offers[shop_idx]
	if offer.get("sold", false):
		return
	if offer["type"] == "glove" and offer["id"] == run_state.glove_id:
		_say_shopkeeper("Sarung ini udah kepakai.")
		return
	var cost := int(offer["cost"])
	var audio := _get_audio()
	if run_state.coins < cost:
		if audio != null:
			audio.play_ui_click(0.75)
		_say_shopkeeper("Koin kurang (%d/%d)." % [run_state.coins, cost])
		return

	match offer["type"]:
		"ring":
			var slot := target_slot if target_slot != -1 else run_state.first_empty_ring_slot()
			if slot == -1 or not run_state.equip_ring(slot, offer["id"]):
				if audio != null:
					audio.play_ui_click(0.75)
				_say_shopkeeper("Jari penuh. Jual cincin lama dulu.")
				return
		"glove":
			run_state.glove_id = offer["id"]
		"upgrade":
			run_state.upgrade_gesture(offer["gesture"])
		"bandage":
			if run_state.current_life_hp >= GameTypes.LIFE_MAX_HP:
				_say_shopkeeper("HP masih penuh.")
				return
			run_state.heal_active_life(30)
		"extra_life":
			if not run_state.add_extra_life():
				_say_shopkeeper("Nyawa sudah mentok (3).")
				return

	run_state.coins -= cost
	if offer["type"] != "glove":
		offer["sold"] = true
	if audio != null:
		audio.play_shop_confirm(1.0)
	run_state.save_to_disk(true)
	_say_shopkeeper("Deal, %s!" % offer["title"], "smug")
	_refresh_all()


func _on_ring_moved(from_idx: int, to_idx: int) -> void:
	if _is_shop_input_blocked():
		return
	_clear_kb_selection()
	if run_state.swap_or_move_ring(from_idx, to_idx):
		var audio := _get_audio()
		if audio != null:
			audio.play_ui_click(1.1)
		run_state.save_to_disk(true)
		_say_shopkeeper("Geser ke %s." % GameTypes.finger_name(to_idx))
		_refresh_all()


func _on_sell_ring_dropped(data: Dictionary) -> void:
	if _is_shop_input_blocked():
		return
	_clear_kb_selection()
	var idx := int(data.get("slot_index", -1))
	var refund := run_state.sell_ring(idx)
	if refund > 0:
		var audio := _get_audio()
		if audio != null:
			audio.play_shop_confirm(0.85)
		run_state.save_to_disk(true)
		_say_shopkeeper("Terjual +$%d." % refund, "smug")
		_refresh_all()


func _on_ring_slot_keyboard_activated(slot_idx: int) -> void:
	if _is_shop_input_blocked() or slot_idx < 0 or slot_idx >= GameTypes.FINGER_COUNT:
		return
	var audio := _get_audio()
	if _kb_selected_ring_idx == -1:
		if run_state.ring_slots[slot_idx] == null:
			if audio != null:
				audio.play_ui_click(0.75)
			_say_shopkeeper("Slot jari ini kosong.")
			return
		_kb_selected_ring_idx = slot_idx
		_sync_kb_selection_visuals()
		_say_shopkeeper("Pilih jari tujuan atau Sell.")
		if audio != null:
			audio.play_ui_click(1.15)
	elif _kb_selected_ring_idx == slot_idx:
		_clear_kb_selection("Pilihan dibatalkan.", true)
	else:
		var from_idx := _kb_selected_ring_idx
		_on_ring_moved(from_idx, slot_idx)


func _on_sell_zone_keyboard_activated() -> void:
	if _is_shop_input_blocked():
		return
	if _kb_selected_ring_idx != -1:
		_on_sell_ring_dropped({"slot_index": _kb_selected_ring_idx})
		return
	var audio := _get_audio()
	if audio != null:
		audio.play_ui_click(0.75)
	_say_shopkeeper("Pilih cincin di jari dulu.")


func _clear_kb_selection(msg: String = "", play_cancel_sfx: bool = false) -> void:
	var had_selection := _kb_selected_ring_idx != -1
	_kb_selected_ring_idx = -1
	_sync_kb_selection_visuals()
	if had_selection and msg != "":
		_say_shopkeeper(msg)
	if had_selection and play_cancel_sfx:
		var audio := _get_audio()
		if audio != null:
			audio.play_ui_click(0.9)


func _sync_kb_selection_visuals() -> void:
	if _kb_selected_ring_idx >= 0 and _kb_selected_ring_idx < run_state.ring_slots.size():
		if run_state.ring_slots[_kb_selected_ring_idx] == null:
			_kb_selected_ring_idx = -1
	for i in range(mini(GameTypes.FINGER_COUNT, _ring_widgets.size())):
		if _ring_widgets[i] != null:
			_ring_widgets[i].set_kb_selected(i == _kb_selected_ring_idx)
	if _sell_zone != null:
		_sell_zone.set_keyboard_highlighted(_kb_selected_ring_idx != -1)


func _on_leave_shop_pressed() -> void:
	if _is_shop_input_blocked():
		return
	if run_state != null and run_state.has_pending_endless_upgrade():
		_open_endless_upgrade_popup()
		return
	_begin_scene_exit()
	run_state.advance_after_shop()
	RunState.active_run = run_state
	run_state.save_to_disk(false)
	_goto_scene(MAIN_SCENE_PATH)


func _on_restart_pressed() -> void:
	if _is_leaving_or_transitioning():
		return
	_begin_scene_exit()
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = run_state.endless_mode
	RunState.clear_save()
	_goto_scene(MAIN_SCENE_PATH)


func _on_menu_pressed() -> void:
	if _is_leaving_or_transitioning():
		return
	_begin_scene_exit()
	RunState.active_run = null
	RunState.pending_endless_start = false
	run_state.save_to_disk(true)
	_goto_scene(START_MENU_SCENE_PATH)


func _is_leaving_or_transitioning() -> bool:
	if _leaving:
		return true
	var gs := get_node_or_null("/root/GameSettings")
	return gs != null and gs.is_transitioning()


func _maybe_start_shop_tutorial() -> void:
	if not run_state.tutorial_active or run_state.tutorial_shop_done or _tutorial_overlay == null:
		return
	run_state.tutorial_shop_done = true
	run_state.save_to_disk(true)
	var steps: Array[Dictionary] = [
		{
			"rect": Rect2(94.0, 124.0, 410.0, 426.0),
			"pad": 6.0,
			"anchor": "mid_right",
			"mood": "mystery",
			"text": "Nah, ini dia [color=#7C00C8]sarung tangan[/color] yang tadi kubilang. Tiap sarung punya [color=#7C00C8]aturan sama efek pasifnya[/color] sendiri di meja, tapi kamu cuma bisa pakai [color=#7C00C8]satu pasang[/color].",
		},
		{
			"rect": Rect2(548.0, 296.0, 300.0, 134.0),
			"pad": 8.0,
			"anchor": "bottom_left",
			"mood": "mystery",
			"text": "Di rak tengah ini ada [color=#7C00C8]cincin[/color]. Cincin ngasih bonus damage, pengali skor, atau trik khusus selama kepasang di jari. [color=#7C00C8]Seret ke slot bawah[/color] atau klik buat beli.",
		},
		{
			"nodes": [_rings_row],
			"pad": 10.0,
			"anchor": "top_left",
			"mood": "mystery",
			"text": "Sebelum naruh cincin, ingat aturan jarinya. Cincin nyala kalau jarinya [color=#7C00C8]terbuka[/color]. Pas main [color=#7C00C8]Batu[/color], cincin buku jari di [color=#7C00C8]Telunjuk & Tengah[/color] aktif dengan [color=#7C00C8]75% efek[/color].",
		},
		{
			"nodes": [_ring_widgets[1], _ring_widgets[2]],
			"pad": 10.0,
			"anchor": "top_left",
			"mood": "mystery",
			"text": "Kalau pilih [color=#7C00C8]Gunting[/color], cuma jari [color=#7C00C8]Telunjuk dan Tengah[/color] yang terbuka. Cincin Flat/Mult di dua jari itu bakal ke-picu [color=#7C00C8]dua kali lipat[/color].",
		},
		{
			"nodes": [_rings_row],
			"pad": 10.0,
			"anchor": "top_left",
			"mood": "mystery",
			"text": "Pas ngeluarin [color=#7C00C8]Kertas[/color], [color=#7C00C8]kelima jari[/color] terbuka dari Jempol sampai Kelingking. Semua cincinmu nyala barengan, dan kamu bisa [color=#7C00C8]geser urutan cincin[/color] di sini buat ngatur efeknya.",
		},
		{
			"rect": Rect2(548.0, 440.0, 300.0, 142.0),
			"pad": 8.0,
			"anchor": "top_left",
			"mood": "mystery",
			"text": "Yang di bawahnya ini [color=#7C00C8]pil[/color]. Fungsinya buat naikin [color=#7C00C8]damage permanen[/color] gestur, mulihin [color=#7C00C8]HP[/color], atau nambah [color=#7C00C8]nyawa cadangan[/color] kalau hampir habis.",
		},
		{
			"nodes": [_sell_zone],
			"pad": 10.0,
			"anchor": "bottom_left",
			"mood": "mystery",
			"text": "Kalau slot jarimu udah penuh semua, seret cincin lama ke [color=#7C00C8]kotak jual[/color] ini. Lumayan buat balikin [color=#7C00C8]setengah harganya[/color] jadi koin.",
		},
		{
			"nodes": [_player_stats_dock],
			"pad": 10.0,
			"anchor": "top_left",
			"mood": "mystery",
			"text": "Di pojok kiri bawah ini statusmu: [color=#7C00C8]HP, nyawa, sarung aktif[/color], sama [color=#7C00C8]damage dasar[/color] Batu, Gunting, Kertas.",
		},
		{
			"nodes": [_bell_btn],
			"pad": 10.0,
			"anchor": "bottom_mid",
			"mood": "mystery",
			"text": "Kurang cocok sama isi raknya? Bunyiin aja [color=#7C00C8]bel[/color] di kanan bawah ini buat ngacak stok baru seharga [color=#7C00C8]$3[/color].",
		},
		{
			"nodes": [_next_layer_btn],
			"pad": 10.0,
			"anchor": "top_left",
			"mood": "smug",
			"text": "Kalau udah selesai belanja, tekan [color=#7C00C8]Lanjut Laga[/color] buat lanjut ketemu lawan berikutnya.",
		},
	]
	_tutorial_overlay.start_steps_only(steps)
	_sync_shop_interactivity()


func _is_shop_input_blocked() -> bool:
	var tut_open := _tutorial_overlay != null and _tutorial_overlay.is_open()
	var upg_open := _upgrade_popup != null and _upgrade_popup.visible
	return tut_open or upg_open or _pause_popup.visible or _is_leaving_or_transitioning()


func _open_pause_popup() -> void:
	if _is_leaving_or_transitioning():
		return
	if is_inside_tree():
		var vp := get_viewport()
		var cur_focus := vp.gui_get_focus_owner() if vp != null else null
		_pause_return_focus = cur_focus if (cur_focus != null and is_instance_valid(cur_focus)) else null
	else:
		_pause_return_focus = null
	_clear_kb_selection()
	_hide_tooltip()
	_pause_popup.visible = true
	_bell_btn.scale = Vector2.ONE
	_sync_shop_interactivity()
	if is_inside_tree():
		_resume_btn.grab_focus()


func _close_pause_popup() -> void:
	_pause_popup.visible = false
	_sync_shop_interactivity()
	if not is_inside_tree():
		_pause_return_focus = null
		return
	var target := _pause_return_focus
	_pause_return_focus = null
	if (
		target != null
		and is_instance_valid(target)
		and target.is_visible_in_tree()
		and target.focus_mode != Control.FOCUS_NONE
	):
		target.grab_focus()
	else:
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()


func _sync_shop_interactivity() -> void:
	if _is_shop_input_blocked() and is_inside_tree():
		var vp := get_viewport()
		if vp != null and vp.gui_is_dragging():
			vp.gui_cancel_drag()
	var modal_or_leaving := _is_shop_input_blocked()
	for slot in _shop_slots:
		if slot != null:
			slot.set_interaction_locked(modal_or_leaving)
	for rw in _ring_widgets:
		if rw != null:
			rw.set_interaction_locked(modal_or_leaving)
	if _sell_zone != null:
		_sell_zone.set_interaction_locked(modal_or_leaving)
	if _bell_btn != null:
		_bell_btn.focus_mode = Control.FOCUS_NONE if modal_or_leaving else Control.FOCUS_ALL
	if _next_layer_btn != null:
		_next_layer_btn.focus_mode = Control.FOCUS_NONE if modal_or_leaving else Control.FOCUS_ALL
	if _pending_upgrade_btn != null:
		_pending_upgrade_btn.focus_mode = Control.FOCUS_NONE if modal_or_leaving else Control.FOCUS_ALL
	_sync_shop_focus_navigation()


func _begin_scene_exit() -> void:
	_leaving = true
	_pause_return_focus = null
	_clear_kb_selection()
	_hide_tooltip()
	if _tutorial_overlay != null:
		_tutorial_overlay.close_immediate()
	_pause_popup.visible = false
	_bell_btn.scale = Vector2.ONE
	_sync_shop_interactivity()
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()


func _goto_scene(path: String) -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(path)
	else:
		get_tree().change_scene_to_file(path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_hide_tooltip()


func _refresh_all() -> void:
	_last_displayed_coins = UiTheme.update_coin_display(_coins_lbl, run_state.coins, _last_displayed_coins)
	_bell_btn.modulate = Color.WHITE if run_state.coins >= 3 else Color(0.68, 0.65, 0.70)
	if _next_layer_btn != null:
		_next_layer_btn.label_text = "Endless #%d >>" % (run_state.current_endless_battle() + 1) if run_state.endless_mode else "Lanjut Laga >>"

	var hp_ratio := clampf(float(run_state.current_life_hp) / float(GameTypes.LIFE_MAX_HP), 0.0, 1.0)
	_hp_bar_fill.size.x = 96.0 * hp_ratio
	_hp_lbl.text = "%d/%d" % [run_state.current_life_hp, GameTypes.LIFE_MAX_HP]
	for h in range(_heart_icons.size()):
		_heart_icons[h].texture = TEX_HEART_FULL if h < run_state.lives else TEX_HEART_BROKEN

	var atk_r := int(run_state.gesture_base_damage.get(GameTypes.Gesture.ROCK, GameTypes.BASE_GESTURE_DAMAGE))
	var atk_s := int(run_state.gesture_base_damage.get(GameTypes.Gesture.SCISSORS, GameTypes.BASE_GESTURE_DAMAGE))
	var atk_p := int(run_state.gesture_base_damage.get(GameTypes.Gesture.PAPER, GameTypes.BASE_GESTURE_DAMAGE))
	_atk_rock_lbl.text = "%d" % atk_r
	_atk_scissors_lbl.text = "%d" % atk_s
	_atk_paper_lbl.text = "%d" % atk_p
	_atk_rock_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if atk_r > GameTypes.BASE_GESTURE_DAMAGE else Color.WHITE)
	_atk_scissors_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if atk_s > GameTypes.BASE_GESTURE_DAMAGE else Color.WHITE)
	_atk_paper_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if atk_p > GameTypes.BASE_GESTURE_DAMAGE else Color.WHITE)

	_glove_badge_btn.texture_normal = SHOP_GLOVE_TEX.get(run_state.glove_id, ShopTooltipUtil.stat_icon("glove"))

	for i in range(mini(_shop_slots.size(), shop_offers.size())):
		var offer := shop_offers[i]
		var slot := _shop_slots[i]
		if offer["type"] == "bandage":
			offer["can_buy"] = run_state.current_life_hp < GameTypes.LIFE_MAX_HP
		elif offer["type"] == "glove":
			offer["can_buy"] = run_state.glove_id != offer["id"]

		var tex: Texture2D = null
		var tint := Color.WHITE
		match offer["type"]:
			"ring":
				tex = TEX_SHOP_RING
				tint = RING_COLORS.get(offer["id"], Color("ffd24a"))
			"glove":
				tex = SHOP_GLOVE_TEX.get(offer["id"], null)
			"bandage", "upgrade", "extra_life":
				tex = TEX_SHOP_PILL
				tint = PILL_COLORS[clampi(i - 3, 0, PILL_COLORS.size() - 1)]

		slot.refresh(offer, run_state.coins, run_state.glove_id, tex, tint, "")

	for i in range(GameTypes.FINGER_COUNT):
		_ring_widgets[i].refresh(run_state.ring_slots[i], false, false, true)
	if _pending_upgrade_btn != null:
		var has_pending := run_state != null and run_state.has_pending_endless_upgrade() and (_upgrade_popup == null or not _upgrade_popup.visible)
		_pending_upgrade_btn.visible = has_pending
		if has_pending:
			_pending_upgrade_btn.label_text = "Klaim Upgrade L%d!" % run_state.layer
	_sync_kb_selection_visuals()
	_sync_shop_focus_navigation()


func _hide_tooltip() -> void:
	if _shop_tooltip != null:
		_shop_tooltip.hide_tooltip()


func _on_shop_slot_hover_changed(shop_idx: int, hovered: bool) -> void:
	if not hovered or _is_shop_input_blocked() or shop_idx < 0 or shop_idx >= shop_offers.size() or shop_idx >= _shop_slots.size():
		_hide_tooltip()
		return
	var slot := _shop_slots[shop_idx]
	if slot == null or not slot.visible:
		_hide_tooltip()
		return
	var payload := _build_offer_tooltip(shop_idx)
	if not payload.is_empty():
		_shop_tooltip.show_item(payload, slot.get_global_rect())


func _on_ring_slot_hover_changed(slot_idx: int, hovered: bool) -> void:
	if not hovered or _is_shop_input_blocked() or slot_idx < 0 or slot_idx >= _ring_widgets.size():
		_hide_tooltip()
		return
	var slot_data = run_state.ring_slots[slot_idx]
	if slot_data == null:
		_hide_tooltip()
		return
	var def := GameCatalog.get_ring(slot_data["id"])
	var ember := int(slot_data.get("ember_bonus", 0))
	var refine := run_state.get_ring_refinement(slot_idx)
	var refund := int(floor(float(def.shop_cost) * 0.5))
	var stats := _ring_stats_rows(def)
	if refine > 0:
		stats.insert(0, {"icon": "atk_up", "text": "Refinement Lv.%d (+%d%% efek)" % [refine, refine * 10], "color": UiTheme.COL_GOLD})
	if ember > 0:
		stats.insert(0, {"icon": "atk_up", "text": "+%d Bonus Bara Api terkumpul" % ember, "color": Color("ff9e5e")})
	if def.id == "mirror":
		var mirror_target := _resolve_mirror_preview_target(slot_idx)
		if mirror_target.is_empty():
			stats.append({"icon": "ring", "text": "Target saat ini: Kosong (tidak ada di sebelah kanan / arah Jempol).", "color": UiTheme.COL_TEXT_MUTED})
		else:
			var t_ref := run_state.get_ring_refinement(int(mirror_target["finger"]))
			var ref_note := " [Ref Lv.%d]" % t_ref if t_ref > 0 else ""
			stats.append({"icon": "magic", "text": "Saat ini meniru %s (%s)%s." % [mirror_target["ring_name"], GameTypes.finger_name(int(mirror_target["finger"])), ref_note], "color": Color("92f0b5")})
	stats.append({"icon": "ring", "text": "Terpasang di jari %s" % GameTypes.finger_name(slot_idx), "color": UiTheme.COL_TEXT_MUTED})
	_shop_tooltip.show_item({
		"category": "CINCIN TERPASANG",
		"title": def.display_name,
		"thumb": TEX_SHOP_RING,
		"thumb_tint": RING_COLORS.get(def.id, UiTheme.COL_GOLD),
		"accent": RING_COLORS.get(def.id, UiTheme.COL_GOLD),
		"badge": "JUAL $%d" % refund,
		"badge_col": UiTheme.COL_GOLD,
		"badge_bg": Color(0.18, 0.12, 0.04, 1.0),
		"stats": stats,
	}, _ring_widgets[slot_idx].get_global_rect())


func _resolve_mirror_preview_target(slot_idx: int) -> Dictionary:
	var cur := slot_idx - 1
	while cur >= 0:
		var candidate = run_state.ring_slots[cur]
		if candidate == null:
			return {}
		var cid := str(candidate.get("id", ""))
		if cid != "mirror":
			var cdef := GameCatalog.get_ring(cid)
			return {
				"finger": cur,
				"ring_name": cdef.display_name if cdef != null else cid,
			}
		cur -= 1
	return {}


func _show_equipped_glove_tooltip() -> void:
	if _is_shop_input_blocked():
		return
	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var g_stats := ShopTooltipUtil.glove_stats_rows(g_def)
	var mastery := run_state.get_glove_mastery(g_def.id)
	if mastery > 0:
		g_stats.insert(0, {"icon": "atk_up", "text": "Endless Mastery Lv.%d (+%d%% efek utama)" % [mastery, mastery * 10], "color": UiTheme.COL_GOLD})
	_shop_tooltip.show_item({
		"category": "SARUNG AKTIF",
		"title": g_def.display_name,
		"thumb": SHOP_GLOVE_TEX.get(g_def.id, ShopTooltipUtil.stat_icon("glove")),
		"thumb_tint": Color.WHITE,
		"accent": UiTheme.COL_GOLD,
		"badge": "DIPAKAI" if mastery == 0 else "LV.%d" % mastery,
		"badge_col": UiTheme.COL_GREEN,
		"badge_bg": Color(0.08, 0.24, 0.14, 1.0),
		"stats": g_stats,
	}, _glove_badge_btn.get_global_rect())


func _show_bell_tooltip() -> void:
	if _is_shop_input_blocked():
		return
	var affordable := run_state.coins >= 3
	_shop_tooltip.show_item({
		"compact": true,
		"title": "Reroll Stok $3 [R]",
		"accent": UiTheme.COL_GOLD if affordable else UiTheme.COL_CRIMSON,
	}, _bell_btn.get_global_rect())


func _build_offer_tooltip(shop_idx: int) -> Dictionary:
	var offer := shop_offers[shop_idx]
	var cost := int(offer.get("cost", 0))
	var affordable := run_state.coins >= cost
	var price_col := UiTheme.COL_GOLD if affordable else Color("ff6b7a")
	var price_bg := Color(0.18, 0.12, 0.04, 1.0) if affordable else Color(0.22, 0.05, 0.08, 1.0)

	match String(offer.get("type", "")):
		"glove":
			var g_def := GameCatalog.get_glove(str(offer.get("id", "")))
			var equipped := run_state.glove_id == g_def.id
			return {
				"category": "SARUNG TANGAN",
				"title": g_def.display_name,
				"thumb": SHOP_GLOVE_TEX.get(g_def.id, null),
				"thumb_tint": Color.WHITE,
				"accent": UiTheme.COL_GREEN if equipped else UiTheme.COL_GOLD,
				"badge": "DIPAKAI" if equipped else "$ %d" % cost,
				"badge_col": UiTheme.COL_GREEN if equipped else price_col,
				"badge_bg": Color(0.08, 0.24, 0.14, 1.0) if equipped else price_bg,
				"stats": ShopTooltipUtil.glove_stats_rows(g_def),
			}
		"ring":
			var r_def := GameCatalog.get_ring(str(offer.get("id", "")))
			var col: Color = RING_COLORS.get(r_def.id, UiTheme.COL_GOLD)
			return {
				"category": "CINCIN",
				"title": r_def.display_name,
				"thumb": TEX_SHOP_RING,
				"thumb_tint": col,
				"accent": col,
				"badge": "$ %d" % cost,
				"badge_col": price_col,
				"badge_bg": price_bg,
				"stats": _ring_stats_rows(r_def),
			}
		"bandage":
			var full := run_state.current_life_hp >= GameTypes.LIFE_MAX_HP
			return {
				"category": "PIL PEMULIH",
				"title": offer["title"],
				"thumb": TEX_SHOP_PILL,
				"thumb_tint": PILL_COLORS[0],
				"accent": UiTheme.COL_GREEN,
				"badge": "PENUH" if full else "$ %d" % cost,
				"badge_col": UiTheme.COL_TEXT_MUTED if full else price_col,
				"badge_bg": Color(0.14, 0.14, 0.18, 1.0) if full else price_bg,
				"stats": [
					{"icon": "hp", "text": "+30 HP untuk nyawa aktif."},
				],
			}
		"upgrade":
			var g_up: GameTypes.Gesture = offer["gesture"]
			var g_icon := "rock" if g_up == GameTypes.Gesture.ROCK else ("scissors" if g_up == GameTypes.Gesture.SCISSORS else "paper")
			var tint_c: Color = PILL_COLORS[clampi(shop_idx - 3, 0, PILL_COLORS.size() - 1)]
			return {
				"category": "PIL UPGRADE",
				"title": offer["title"],
				"thumb": TEX_SHOP_PILL,
				"thumb_tint": tint_c,
				"accent": Color("ff5c77"),
				"badge": "$ %d" % cost,
				"badge_col": price_col,
				"badge_bg": price_bg,
				"stats": [
					{"icon": g_icon, "text": "Target: Gestur %s" % GameTypes.gesture_name(g_up)},
					{"icon": "atk_up", "text": "+10 Base ATK permanen"},
				],
			}
		"extra_life":
			return {
				"category": "PIL NYAWA",
				"title": offer["title"],
				"thumb": TEX_SHOP_PILL,
				"thumb_tint": PILL_COLORS[3],
				"accent": UiTheme.COL_CRIMSON,
				"badge": "$ %d" % cost,
				"badge_col": price_col,
				"badge_bg": price_bg,
				"stats": [
					{"icon": "heart", "text": "+1 Nyawa ekstra (maks. 3)."},
					{"icon": "hp", "text": "Mulai dengan 60 HP baru saat bangkit."},
				],
			}
	return {}


func _ring_stats_rows(r_def: GameCatalog.RingDef) -> Array:
	var icon_key := "magic"
	match r_def.category:
		GameTypes.RingCategory.FLAT, GameTypes.RingCategory.SCALING:
			icon_key = "atk"
		GameTypes.RingCategory.ECONOMY:
			icon_key = "coin"
		GameTypes.RingCategory.ADD_MULT, GameTypes.RingCategory.MUL_MULT:
			icon_key = "mult"
		GameTypes.RingCategory.TRIGGER, GameTypes.RingCategory.TACTICAL:
			icon_key = "ring" if r_def.id == "mirror" else "magic"
	var rows := [{"icon": icon_key, "text": r_def.desc}]
	if r_def.id == "tense":
		rows.append({"icon": "hp", "text": "Aktif otomatis pada HP kritis."})
	elif r_def.id == "glass":
		rows.append({"icon": "def", "text": "Risiko pecah bila kalah (termasuk tiruan Cermin)."})
	elif r_def.id == "needle":
		rows.append({"icon": "ring", "text": "Optimal jika sumber di Telunjuk / Tengah."})
	return rows


func _wire_pause_focus_navigation() -> void:
	var pause_ring: Array[Control] = [_resume_btn, _restart_btn, _menu_btn]
	for i in range(pause_ring.size()):
		var cur := pause_ring[i]
		var prev := pause_ring[(i - 1 + pause_ring.size()) % pause_ring.size()]
		var nxt := pause_ring[(i + 1) % pause_ring.size()]
		cur.focus_neighbor_top = prev.get_path()
		cur.focus_neighbor_bottom = nxt.get_path()
		cur.focus_previous = prev.get_path()
		cur.focus_next = nxt.get_path()


func _collect_shop_focus_chain() -> Array[Control]:
	var ordered: Array[Control] = []
	for idx in [7, 8, 9, 10]:
		if idx < _shop_slots.size() and _can_control_focus(_shop_slots[idx]):
			ordered.append(_shop_slots[idx])
	if _can_control_focus(_sell_zone):
		ordered.append(_sell_zone)
	for idx in [0, 1, 2, 3, 4, 5, 6]:
		if idx < _shop_slots.size() and _can_control_focus(_shop_slots[idx]):
			ordered.append(_shop_slots[idx])
	if _rings_row != null:
		for ch in _rings_row.get_children():
			var rw := ch as RingSlotWidget
			if rw != null and _can_control_focus(rw):
				ordered.append(rw)
	if _can_control_focus(_pending_upgrade_btn):
		ordered.append(_pending_upgrade_btn)
	if _can_control_focus(_next_layer_btn):
		ordered.append(_next_layer_btn)
	if _can_control_focus(_bell_btn):
		ordered.append(_bell_btn)
	return ordered


func _can_control_focus(ctrl: Control) -> bool:
	return ctrl != null and is_instance_valid(ctrl) and ctrl.visible and ctrl.focus_mode != Control.FOCUS_NONE


func _sync_shop_focus_navigation() -> void:
	var chain := _collect_shop_focus_chain()
	var count := chain.size()
	if count == 0:
		return
	for i in range(count):
		var cur := chain[i]
		var prev := chain[(i - 1 + count) % count]
		var nxt := chain[(i + 1) % count]
		cur.focus_previous = prev.get_path()
		cur.focus_next = nxt.get_path()


func _focus_fallback_after_slot_sold(sold_idx: int) -> void:
	for k in range(sold_idx + 1, _shop_slots.size()):
		if _can_control_focus(_shop_slots[k]):
			_shop_slots[k].grab_focus()
			return
	for k in range(sold_idx - 1, -1, -1):
		if _can_control_focus(_shop_slots[k]):
			_shop_slots[k].grab_focus()
			return
	for rw in _ring_widgets:
		if _can_control_focus(rw):
			rw.grab_focus()
			return
	if _can_control_focus(_next_layer_btn):
		_next_layer_btn.grab_focus()


func _build_endless_upgrade_ui() -> void:
	_pending_upgrade_btn = DialogButtonScene.instantiate() as DialogButton
	_pending_upgrade_btn.name = "PendingEndlessUpgradeBtn"
	_pending_upgrade_btn.label_text = "Klaim Upgrade!"
	_pending_upgrade_btn.position = Vector2(676.0, 586.0)
	_pending_upgrade_btn.size = Vector2(267.0, 42.0)
	_pending_upgrade_btn.visible = false
	_pending_upgrade_btn.pressed.connect(_open_endless_upgrade_popup)
	add_child(_pending_upgrade_btn)

	_upgrade_popup = ColorRect.new()
	_upgrade_popup.name = "EndlessUpgradePopup"
	_upgrade_popup.visible = false
	_upgrade_popup.z_index = 28
	_upgrade_popup.color = Color(0.03, 0.02, 0.06, 0.80)
	_upgrade_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_upgrade_popup)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_upgrade_popup.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(920.0, 470.0)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.11, 0.07, 0.16, 1.0)
	card_sb.border_color = Color.BLACK
	card_sb.set_border_width_all(3)
	card_sb.set_corner_radius_all(4)
	card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.94)
	card_sb.shadow_offset = Vector2(7, 7)
	card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 0)
	card.add_child(root_vb)

	var hdr := PanelContainer.new()
	hdr.custom_minimum_size = Vector2(0.0, 52.0)
	var hdr_sb := StyleBoxFlat.new()
	hdr_sb.bg_color = Color("5e00a3")
	hdr_sb.border_color = Color.BLACK
	hdr_sb.border_width_bottom = 3
	hdr_sb.content_margin_left = 18.0
	hdr_sb.content_margin_right = 18.0
	hdr.add_theme_stylebox_override("panel", hdr_sb)
	root_vb.add_child(hdr)

	_upgrade_title_lbl = Label.new()
	_upgrade_title_lbl.add_theme_font_override("font", FONT_TITLE)
	_upgrade_title_lbl.add_theme_font_size_override("font_size", 18)
	_upgrade_title_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	_upgrade_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.add_child(_upgrade_title_lbl)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	root_vb.add_child(margin)

	var body_vb := VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 12)
	margin.add_child(body_vb)

	var sub_lbl := Label.new()
	sub_lbl.text = "Hadiah Milestone Endless (Gratis — Pilih 1 dari 3 Jalur Upgrade):"
	sub_lbl.add_theme_font_override("font", FONT_BODY)
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color("e8dff5"))
	body_vb.add_child(sub_lbl)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	body_vb.add_child(cols)

	# Card A: Glove Mastery
	var glove_card := _make_upgrade_option_card("A. GLOVE MASTERY", Color("ffd24a"))
	cols.add_child(glove_card)
	var glove_vb: VBoxContainer = glove_card.get_child(0)
	_upgrade_glove_desc_lbl = _make_upgrade_desc_label()
	glove_vb.add_child(_upgrade_glove_desc_lbl)
	var g_sp := Control.new()
	g_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	glove_vb.add_child(g_sp)
	_upgrade_glove_btn = DialogButtonScene.instantiate() as DialogButton
	_upgrade_glove_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_upgrade_glove_btn.label_text = "Pilih Mastery"
	_upgrade_glove_btn.pressed.connect(func() -> void: _on_upgrade_glove_chosen())
	glove_vb.add_child(_upgrade_glove_btn)

	# Card B: Ring Refinement
	var ring_card := _make_upgrade_option_card("B. RING REFINEMENT", Color("7af5ff"))
	cols.add_child(ring_card)
	var ring_vb: VBoxContainer = ring_card.get_child(0)
	_upgrade_ring_desc_lbl = _make_upgrade_desc_label()
	ring_vb.add_child(_upgrade_ring_desc_lbl)
	_upgrade_ring_choices_box = VBoxContainer.new()
	_upgrade_ring_choices_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upgrade_ring_choices_box.add_theme_constant_override("separation", 4)
	ring_vb.add_child(_upgrade_ring_choices_box)
	_upgrade_ring_btn = DialogButtonScene.instantiate() as DialogButton
	_upgrade_ring_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_upgrade_ring_btn.label_text = "Pilih Refinement"
	_upgrade_ring_btn.pressed.connect(func() -> void: _on_upgrade_ring_chosen())
	ring_vb.add_child(_upgrade_ring_btn)

	# Card C: Gesture Training
	var gesture_card := _make_upgrade_option_card("C. GESTURE TRAINING", Color("ff6b8b"))
	cols.add_child(gesture_card)
	var gesture_vb: VBoxContainer = gesture_card.get_child(0)
	_upgrade_gesture_desc_lbl = _make_upgrade_desc_label()
	_upgrade_gesture_desc_lbl.text = "Latih permanen Base ATK satu gestur (+8 Batu, +5 Gunting/Kertas)."
	gesture_vb.add_child(_upgrade_gesture_desc_lbl)
	var g_btns_vb := VBoxContainer.new()
	g_btns_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g_btns_vb.add_theme_constant_override("separation", 5)
	gesture_vb.add_child(g_btns_vb)
	for g_opt in [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.Gesture.PAPER]:
		var btn := _make_choice_pill_btn()
		btn.pressed.connect(func() -> void:
			_selected_training_gesture = g_opt
			_refresh_endless_upgrade_popup()
		)
		g_btns_vb.add_child(btn)
		_upgrade_gesture_choice_btns.append(btn)
	_upgrade_gesture_btn = DialogButtonScene.instantiate() as DialogButton
	_upgrade_gesture_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_upgrade_gesture_btn.label_text = "Pilih Training"
	_upgrade_gesture_btn.pressed.connect(func() -> void: _on_upgrade_gesture_chosen())
	gesture_vb.add_child(_upgrade_gesture_btn)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	body_vb.add_child(footer)
	_upgrade_defer_btn = DialogButtonScene.instantiate() as DialogButton
	_upgrade_defer_btn.custom_minimum_size = Vector2(230.0, 38.0)
	_upgrade_defer_btn.label_text = "Belanja Dulu"
	_upgrade_defer_btn.pressed.connect(_close_endless_upgrade_popup)
	footer.add_child(_upgrade_defer_btn)


func _make_upgrade_option_card(title_txt: String, accent_col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.22, 1.0)
	sb.border_color = accent_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)

	var hdr := Label.new()
	hdr.text = title_txt
	hdr.add_theme_font_override("font", FONT_TITLE)
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", accent_col)
	vb.add_child(hdr)
	return pc


func _make_upgrade_desc_label() -> Label:
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", FONT_BODY)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("d8d0e8"))
	return lbl


func _make_choice_pill_btn() -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 28.0)
	btn.focus_mode = Control.FOCUS_ALL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_override("font", FONT_BODY)
	btn.add_theme_font_size_override("font_size", 11)
	UiTheme.attach_focus_ring(btn, 2.0, UiTheme.COL_GOLD, 2.0)
	return btn


func _style_choice_pill_btn(btn: Button, selected: bool, disabled_opt: bool = false) -> void:
	btn.disabled = disabled_opt
	var sb := StyleBoxFlat.new()
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	if disabled_opt:
		sb.bg_color = Color(0.12, 0.10, 0.14, 0.7)
		sb.border_color = Color(0.28, 0.25, 0.32, 1.0)
		btn.add_theme_color_override("font_color", Color("7a7288"))
	elif selected:
		sb.bg_color = Color(0.38, 0.06, 0.62, 1.0)
		sb.border_color = UiTheme.COL_GOLD
		btn.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	else:
		sb.bg_color = Color(0.22, 0.16, 0.28, 1.0)
		sb.border_color = Color.BLACK
		btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)


func _maybe_open_endless_upgrade_intermission() -> void:
	if run_state != null and run_state.has_pending_endless_upgrade():
		_open_endless_upgrade_popup()


func _open_endless_upgrade_popup() -> void:
	if _upgrade_popup == null or run_state == null or not run_state.has_pending_endless_upgrade():
		return
	_clear_kb_selection()
	_hide_tooltip()
	_selected_refine_slot = -1
	for i in range(GameTypes.FINGER_COUNT):
		if run_state.is_ring_refinable(i):
			_selected_refine_slot = i
			break
	_refresh_endless_upgrade_popup()
	_upgrade_popup.visible = true
	_sync_shop_interactivity()
	_refresh_all()
	if is_inside_tree():
		if _upgrade_glove_btn != null and not _upgrade_glove_btn.disabled:
			_upgrade_glove_btn.grab_focus()
		elif _upgrade_ring_btn != null and not _upgrade_ring_btn.disabled:
			_upgrade_ring_btn.grab_focus()
		elif _upgrade_gesture_btn != null:
			_upgrade_gesture_btn.grab_focus()


func _close_endless_upgrade_popup() -> void:
	if _upgrade_popup != null:
		_upgrade_popup.visible = false
	_sync_shop_interactivity()
	_refresh_all()
	if is_inside_tree() and _can_control_focus(_pending_upgrade_btn):
		_pending_upgrade_btn.grab_focus()


func _refresh_endless_upgrade_popup() -> void:
	if _upgrade_popup == null or run_state == null:
		return
	_upgrade_title_lbl.text = "INTERMISI ENDLESS — LAYER %d SELESAI!" % run_state.layer

	# Option A: Glove Mastery
	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var cur_m := run_state.get_glove_mastery(run_state.glove_id)
	if cur_m >= 5:
		_upgrade_glove_desc_lbl.text = "%s\nMastery Lv.V (MAKSIMAL +50%%)." % g_def.display_name
		_upgrade_glove_btn.label_text = "Maksimal (Lv.V)"
		_upgrade_glove_btn.disabled = true
	else:
		_upgrade_glove_desc_lbl.text = "%s\nLv.%d (+%d%%) -> Lv.%d (+%d%%) efek numerik utama." % [g_def.display_name, cur_m, cur_m * 10, cur_m + 1, (cur_m + 1) * 10]
		_upgrade_glove_btn.label_text = "Pilih Mastery Lv.%d" % (cur_m + 1)
		_upgrade_glove_btn.disabled = false

	# Option B: Ring Refinement
	for ch in _upgrade_ring_choices_box.get_children():
		ch.queue_free()
	_upgrade_ring_choice_btns.clear()
	if _selected_refine_slot != -1 and not run_state.is_ring_refinable(_selected_refine_slot):
		_selected_refine_slot = -1
		for i in range(GameTypes.FINGER_COUNT):
			if run_state.is_ring_refinable(i):
				_selected_refine_slot = i
				break

	var any_ring := false
	for i in range(GameTypes.FINGER_COUNT):
		var sd = run_state.ring_slots[i]
		if sd == null:
			continue
		any_ring = true
		var rdef := GameCatalog.get_ring(str(sd.get("id", "")))
		var ref_lvl := run_state.get_ring_refinement(i)
		var btn := _make_choice_pill_btn()
		var refinable := run_state.is_ring_refinable(i)
		if str(sd.get("id", "")) == "mirror":
			btn.text = "%s: %s (Tiru target)" % [GameTypes.finger_name(i), rdef.display_name]
		elif ref_lvl >= 5:
			btn.text = "%s: %s (Lv.V MAKS)" % [GameTypes.finger_name(i), rdef.display_name]
		else:
			btn.text = "%s: %s Lv.%d -> Lv.%d (+%d%%)" % [GameTypes.finger_name(i), rdef.display_name, ref_lvl, ref_lvl + 1, (ref_lvl + 1) * 10]
		_style_choice_pill_btn(btn, _selected_refine_slot == i, not refinable)
		if refinable:
			var slot_idx := i
			btn.pressed.connect(func() -> void:
				_selected_refine_slot = slot_idx
				_refresh_endless_upgrade_popup()
			)
		_upgrade_ring_choices_box.add_child(btn)
		_upgrade_ring_choice_btns.append(btn)

	if not any_ring:
		_upgrade_ring_desc_lbl.text = "Belum ada cincin terpasang (pilih 'Belanja Dulu' untuk beli cincin)."
		_upgrade_ring_btn.label_text = "Tak Ada Cincin"
		_upgrade_ring_btn.disabled = true
	elif _selected_refine_slot == -1:
		_upgrade_ring_desc_lbl.text = "Tidak ada cincin terpasang yang dapat di-Refine (Cermin meniru targetnya)."
		_upgrade_ring_btn.label_text = "Tidak Tersedia"
		_upgrade_ring_btn.disabled = true
	else:
		_upgrade_ring_desc_lbl.text = "Pilih 1 cincin terpasang untuk +10%% Refinement (hingga Lv.V):"
		_upgrade_ring_btn.label_text = "Pilih Refinement"
		_upgrade_ring_btn.disabled = false

	# Option C: Gesture Training
	var g_list := [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.Gesture.PAPER]
	for idx in range(mini(g_list.size(), _upgrade_gesture_choice_btns.size())):
		var g_item: GameTypes.Gesture = g_list[idx]
		var cur_atk := int(run_state.gesture_base_damage.get(g_item, GameTypes.BASE_GESTURE_DAMAGE))
		var add_amt := 8 if g_item == GameTypes.Gesture.ROCK else 5
		var cbtn := _upgrade_gesture_choice_btns[idx]
		cbtn.text = "%s: %d -> %d Base ATK (+%d)" % [GameTypes.gesture_name(g_item), cur_atk, cur_atk + add_amt, add_amt]
		_style_choice_pill_btn(cbtn, _selected_training_gesture == g_item, false)
	_upgrade_gesture_btn.label_text = "Latih %s" % GameTypes.gesture_name(_selected_training_gesture)


func _on_upgrade_glove_chosen() -> void:
	if run_state != null and run_state.claim_endless_upgrade_glove():
		_finish_endless_upgrade_claim("Mastery %s Lv.%d!" % [GameCatalog.get_glove(run_state.glove_id).display_name, run_state.get_glove_mastery()])


func _on_upgrade_ring_chosen() -> void:
	if run_state != null and _selected_refine_slot != -1 and run_state.claim_endless_upgrade_ring(_selected_refine_slot):
		var sd = run_state.ring_slots[_selected_refine_slot]
		var rname := GameCatalog.get_ring(str(sd["id"])).display_name
		_finish_endless_upgrade_claim("%s Lv.%d!" % [rname, run_state.get_ring_refinement(_selected_refine_slot)])


func _on_upgrade_gesture_chosen() -> void:
	if run_state != null and run_state.claim_endless_upgrade_gesture(_selected_training_gesture):
		var amt := 8 if _selected_training_gesture == GameTypes.Gesture.ROCK else 5
		_finish_endless_upgrade_claim("%s +%d ATK!" % [GameTypes.gesture_name(_selected_training_gesture), amt])


func _finish_endless_upgrade_claim(label_txt: String) -> void:
	if _upgrade_popup != null:
		_upgrade_popup.visible = false
	run_state.save_to_disk(true)
	var audio := _get_audio()
	if audio != null:
		audio.play_shop_confirm(1.25)
	_say_shopkeeper("Mantap! Upgrade %s" % label_txt, "smug")
	_sync_shop_interactivity()
	_refresh_all()
	if is_inside_tree() and _can_control_focus(_next_layer_btn):
		_next_layer_btn.grab_focus()
