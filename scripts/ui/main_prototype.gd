extends Control

## Playable 720p greybox controller for BARE HANDS (UI nodes live in scenes/main.tscn).

const SHOP_ITEM_SCENE := preload("res://scenes/ui/shop_item.tscn")
const START_MENU_SCENE_PATH := "res://scenes/start_menu.tscn"

var run_state: RunState = RunState.new()
var combat: CombatEngine = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var selected_gesture: GameTypes.Gesture = GameTypes.Gesture.ROCK
var in_shop: bool = false
var shop_offers: Array[Dictionary] = []
var _last_enemy_id: String = ""

@onready var _bg_rect: ColorRect = %BgRect
@onready var _header_panel: PanelContainer = %HeaderPanel
@onready var _header_lbl: Label = %HeaderLabel
@onready var _coins_lbl: Label = %CoinsLabel
@onready var _triangle_badge: Label = %TriangleBadge
@onready var _restart_btn: Button = %RestartBtn
@onready var _menu_btn: Button = %MenuBtn

@onready var _battle_panel: VBoxContainer = %BattlePanel
@onready var _enemy_portrait_btn: Button = %EnemyPortraitBtn
@onready var _enemy_quip_lbl: Label = %EnemyQuipLabel
@onready var _enemy_name_lbl: Label = %EnemyNameLabel
@onready var _enemy_curse_row: HBoxContainer = %EnemyCurseRow
@onready var _enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var _enemy_hp_lbl: Label = %EnemyHpLabel
@onready var _enemy_atk_lbl: Label = %EnemyAtkLabel
@onready var _bag_container: HFlowContainer = %BagContainer

@onready var _law_card: PanelContainer = %LawCard
@onready var _law_title_lbl: Label = %LawTitleLabel
@onready var _law_diagram_lbl: Label = %LawDiagramLabel
@onready var _draw_bet_lbl: Label = %DrawBetLabel
@onready var _passive_status_lbl: Label = %PassiveStatusLabel

@onready var _clash_enemy_lbl: Label = %ClashEnemyLabel
@onready var _clash_vs_lbl: Label = %ClashVsLabel
@onready var _clash_player_lbl: Label = %ClashPlayerLabel
@onready var _combat_log_lbl: Label = %CombatLogLabel
@onready var _bell_btn: Button = %BellBtn
@onready var _magician_btn: Button = %MagicianBtn

@onready var _shop_panel: VBoxContainer = %ShopPanel
@onready var _shop_offers_row: HFlowContainer = %ShopOffersRow
@onready var _reroll_btn: Button = %RerollBtn
@onready var _next_layer_btn: Button = %NextLayerBtn
@onready var _buy_zone: DropZoneWidget = %BuyZone
@onready var _sell_zone: DropZoneWidget = %SellZone
@onready var _shop_log_lbl: Label = %ShopLogLabel

@onready var _lives_lbl: Label = %LivesLabel
@onready var _hp_bar: ProgressBar = %PlayerHpBar
@onready var _hp_val_lbl: Label = %PlayerHpLabel
@onready var _glove_lbl: Label = %GloveLabel
@onready var _base_dmg_lbl: Label = %BaseDmgLabel
@onready var _gesture_row: VBoxContainer = %GestureRow
@onready var _ring_widgets: Array[RingSlotWidget] = [
	%RingSlot0, %RingSlot1, %RingSlot2, %RingSlot3, %RingSlot4
]
@onready var _gesture_btns: Array[Button] = [
	%GestureBtn0, %GestureBtn1, %GestureBtn2
]

@onready var _end_overlay: ColorRect = %EndOverlay
@onready var _end_card: PanelContainer = %EndCard
@onready var _end_title_lbl: Label = %EndTitleLabel
@onready var _end_desc_lbl: Label = %EndDescLabel
@onready var _endless_btn: Button = %EndlessBtn
@onready var _retry_btn: Button = %RetryBtn
@onready var _cursor_dot: Polygon2D = %CursorDot


func _ready() -> void:
	rng.randomize()
	_connect_signals()
	_apply_initial_styles()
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


func _connect_signals() -> void:
	_restart_btn.pressed.connect(_start_new_run)
	_menu_btn.pressed.connect(_on_menu_pressed)
	_enemy_portrait_btn.pressed.connect(_on_poke_enemy)
	_bell_btn.pressed.connect(_on_bell_pressed)
	_magician_btn.pressed.connect(_on_magician_flip_pressed)
	_reroll_btn.pressed.connect(_on_reroll_pressed)
	_next_layer_btn.pressed.connect(_on_leave_shop_pressed)
	_buy_zone.payload_dropped.connect(_on_shop_buy_dropped)
	_sell_zone.payload_dropped.connect(_on_sell_ring_dropped)
	_endless_btn.pressed.connect(_on_enter_endless)
	_retry_btn.pressed.connect(_start_new_run)

	for rw in _ring_widgets:
		rw.ring_moved.connect(_on_ring_moved)
		rw.shop_ring_dropped_on_slot.connect(_on_shop_ring_dropped_on_slot)

	for g in range(3):
		_gesture_btns[g].pressed.connect(_select_gesture.bind(g as GameTypes.Gesture))


func _apply_initial_styles() -> void:
	UiTheme.apply_button_style(_restart_btn, UiTheme.COL_SURFACE_ALT, Color("5a516b"))
	UiTheme.apply_button_style(_menu_btn, UiTheme.COL_SURFACE_ALT, Color("5a516b"))
	UiTheme.apply_button_style(_enemy_portrait_btn, UiTheme.COL_SURFACE_ALT, UiTheme.COL_CRIMSON)
	UiTheme.apply_button_style(_bell_btn, Color("5c202a"), UiTheme.COL_GOLD)
	UiTheme.apply_button_style(_magician_btn, Color("2e2048"), UiTheme.COL_PURPLE)
	UiTheme.apply_button_style(_reroll_btn, Color("3c2d18"), UiTheme.COL_GOLD)
	UiTheme.apply_button_style(_next_layer_btn, Color("1a3528"), UiTheme.COL_GREEN)
	UiTheme.apply_button_style(_endless_btn, Color("203052"), UiTheme.COL_BLUE)
	UiTheme.apply_button_style(_retry_btn, Color("4d1b24"), UiTheme.COL_GOLD)
	UiTheme.apply_bar_style(_enemy_hp_bar, UiTheme.COL_CRIMSON)
	_buy_zone.apply_colors(Color("15261d"), UiTheme.COL_GREEN)
	_sell_zone.apply_colors(Color("281519"), UiTheme.COL_CRIMSON)


func _process(_delta: float) -> void:
	if _cursor_dot != null:
		_cursor_dot.position = get_viewport().get_mouse_position()
		var grabbing := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		_cursor_dot.color = UiTheme.COL_GOLD if grabbing else Color(0.95, 0.95, 1.0, 0.85)
		_cursor_dot.scale = Vector2(1.25, 1.25) if grabbing else Vector2.ONE


func _unhandled_input(event: InputEvent) -> void:
	if _end_overlay.visible or in_shop:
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


func _start_new_run() -> void:
	run_state.reset_run()
	_last_enemy_id = ""
	_end_overlay.visible = false
	_start_next_battle()


func _start_next_battle() -> void:
	in_shop = false
	_battle_panel.visible = true
	_shop_panel.visible = false
	_gesture_row.visible = true

	var enc := run_state.current_encounter_type()
	var enemy_id := _pick_enemy_id(enc)
	var curses := _roll_curses(run_state.layer, enc)

	combat = CombatEngine.new(run_state, enemy_id, run_state.layer, enc, curses, rng)
	selected_gesture = GameTypes.Gesture.ROCK
	_clash_enemy_lbl.text = "Tangan Musuh: Menunggu..."
	_clash_vs_lbl.text = "— VS —"
	_clash_vs_lbl.modulate = UiTheme.COL_TEXT_MUTED
	_combat_log_lbl.text = "Setel pose (1/2/3 atau Scroll), lalu Gebrak Bel!"
	_enemy_quip_lbl.text = "\"%s\"" % combat.enemy_def.quips.get("intro", "...")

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

	var all_c: Array = GameCatalog.all_curses()
	var ids: Array[String] = []
	for c in all_c:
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
	var poke_quip: String = combat.enemy_def.quips.get("poke", "Hei! Jangan mencolek!")
	_enemy_quip_lbl.text = "\"%s\"" % poke_quip


func _on_magician_flip_pressed() -> void:
	if combat != null and combat.try_magician_flip():
		_combat_log_lbl.text = "Sarung Pesulap memutar Segitiga Hukum!"
		_refresh_all()


func _on_bell_pressed() -> void:
	if combat == null or combat.battle_over:
		return
	if not combat.can_player_pick_gesture(selected_gesture):
		_cycle_gesture(1)
		return

	var tw := create_tween()
	tw.tween_property(_bell_btn, "scale", Vector2(0.92, 0.92), 0.05)
	tw.tween_property(_bell_btn, "scale", Vector2.ONE, 0.08)

	var rep := combat.resolve_turn(selected_gesture)
	_clash_enemy_lbl.text = "Tangan Musuh: %s" % GameTypes.gesture_name(rep["enemy_gesture"]).to_upper()

	var parts: Array[String] = []
	match rep["outcome"]:
		GameTypes.Outcome.WIN:
			_clash_vs_lbl.text = "MENANG!  -%d HP" % rep["damage_to_enemy"]
			_clash_vs_lbl.modulate = UiTheme.COL_GOLD
			parts.append("-%d HP musuh" % rep["damage_to_enemy"])
			if rep["coins_gained"] > 0:
				parts.append("+%d Koin" % rep["coins_gained"])
			if rep["healed"] > 0:
				parts.append("+%d HP" % rep["healed"])
			if not rep["ring_triggers"].is_empty():
				parts.append("%d× cincin aktif" % rep["ring_triggers"].size())
			if rep["magnet_discarded"]:
				parts.append("Magnet buang 1 stok!")
		GameTypes.Outcome.DRAW:
			_clash_vs_lbl.text = "SERI!  TARUHAN %d×" % rep["draw_multiplier"]
			_clash_vs_lbl.modulate = UiTheme.COL_BLUE
			parts.append("Seri! Taruhan naik ke %d×" % rep["draw_multiplier"])
			var draw_quip: String = combat.enemy_def.quips.get("draw", "")
			if draw_quip != "":
				_enemy_quip_lbl.text = "\"%s\"" % draw_quip
		GameTypes.Outcome.LOSE:
			_clash_vs_lbl.text = "KALAH!  -%d HP" % rep["damage_to_player"]
			_clash_vs_lbl.modulate = UiTheme.COL_CRIMSON
			parts.append("Pemain -%d HP" % rep["damage_to_player"])
			if rep["life_broken"]:
				parts.append("HEALTH GATE PECAH!")
			if not rep["shattered_rings"].is_empty():
				parts.append("Cincin Kaca HANCUR!")
			if rep["locked_finger"] != -1:
				parts.append("%s TERKUNCI!" % GameTypes.finger_name(rep["locked_finger"]))

	if rep["boss_event"] == "invert":
		parts.append("Bos memutar Segitiga!")
		_enemy_quip_lbl.text = "\"%s\"" % combat.enemy_def.quips.get("invert", "Aturan berubah.")
	elif rep["boss_event"] == "break_edge":
		parts.append("Bos memutus 1 jalur!")

	if rep.get("bag_refilled", false):
		parts.append("Musuh MARAH (+15 ATK)!")

	_combat_log_lbl.text = "  |  ".join(parts)

	if not combat.can_player_pick_gesture(selected_gesture):
		_cycle_gesture(1)

	if combat.battle_over:
		if combat.player_won_battle:
			_handle_battle_victory()
		else:
			_show_game_over()
		return

	_refresh_all()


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
	_battle_panel.visible = false
	_shop_panel.visible = true
	_gesture_row.visible = false
	_shop_log_lbl.text = "Menang Bos! Seret barang ke Keranjang atau atur ulang posisi cincin di jarimu."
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
		"desc": "Naikkan Base Damage gestur %s permanen +10." % GameTypes.gesture_name(upg_g),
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
				_shop_log_lbl.text = "Slot jari penuh! Jual cincin lama dulu atau seret ke slot kosong."
				return
		"glove":
			run_state.glove_id = offer["id"]
		"upgrade":
			run_state.upgrade_gesture(offer["gesture"])
		"bandage":
			if run_state.current_life_hp >= GameTypes.LIFE_MAX_HP:
				_shop_log_lbl.text = "HP nyawa aktif sudah penuh (60/60)."
				return
			run_state.heal_active_life(30)
		"extra_life":
			if not run_state.add_extra_life():
				_shop_log_lbl.text = "Nyawa sudah maksimal (3)."
				return

	run_state.coins -= cost
	offer["sold"] = true
	_shop_log_lbl.text = "Membeli %s!" % offer["title"]
	_refresh_all()


func _on_ring_moved(from_idx: int, to_idx: int) -> void:
	if run_state.swap_or_move_ring(from_idx, to_idx):
		_shop_log_lbl.text = "Cincin dipindah dari %s ke %s." % [GameTypes.finger_name(from_idx), GameTypes.finger_name(to_idx)]
		_refresh_all()


func _on_sell_ring_dropped(data: Dictionary) -> void:
	var idx := int(data.get("slot_index", -1))
	var refund := run_state.sell_ring(idx)
	if refund > 0:
		_shop_log_lbl.text = "Cincin dijual seharga +%d Koin." % refund
		_refresh_all()


func _on_leave_shop_pressed() -> void:
	run_state.advance_after_shop()
	_start_next_battle()


func _show_victory_screen() -> void:
	_end_card.add_theme_stylebox_override("panel", UiTheme.make_card(UiTheme.COL_SURFACE, UiTheme.COL_GOLD, 3, 8))
	_end_title_lbl.text = "DIMENSI DITAKLUKKAN!"
	_end_title_lbl.modulate = UiTheme.COL_GOLD
	_end_desc_lbl.text = "Kamu mengalahkan Hakim Dimensi di Lapisan 5 dengan sisa %d Nyawa dan %d Koin." % [run_state.lives, run_state.coins]
	_endless_btn.visible = true
	_retry_btn.text = "Main Lagi (Lapisan 1)"
	_end_overlay.visible = true
	_refresh_all()


func _show_game_over() -> void:
	RunState.clear_save()
	var enemy_name := combat.enemy_def.display_name if combat != null else "Musuh"
	_end_card.add_theme_stylebox_override("panel", UiTheme.make_card(UiTheme.COL_SURFACE, UiTheme.COL_CRIMSON, 3, 8))
	_end_title_lbl.text = "GAME OVER"
	_end_title_lbl.modulate = UiTheme.COL_CRIMSON
	_end_desc_lbl.text = "%s mengakhiri run kamu di Lapisan %d.\nPermadeath: semua sarung tangan dan cincin rontok!" % [enemy_name, run_state.layer]
	_endless_btn.visible = false
	_retry_btn.text = "COBA LAGI"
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
	var enc_names: Array[String] = ["Biasa", "Elit", "Bos"]
	var enc_label: String = "Toko" if in_shop else enc_names[int(run_state.current_encounter_type())]
	_header_lbl.text = "LAPISAN %d // %d-3  [%s]" % [run_state.layer, run_state.encounter_index + 1, enc_label.to_upper()]
	_coins_lbl.text = "KOIN: %d" % run_state.coins

	var inverted := combat != null and combat.triangle_mode == GameTypes.TriangleMode.INVERTED
	var accent_col := UiTheme.accent(inverted)
	_bg_rect.color = Color("0a111f") if inverted else UiTheme.COL_BG_DARK
	_header_panel.add_theme_stylebox_override("panel", UiTheme.make_card(UiTheme.COL_SURFACE, accent_col, 2, 3))

	if combat != null:
		_triangle_badge.text = "HUKUM: TERBALIK" if inverted else "HUKUM: NORMAL"
		_triangle_badge.modulate = accent_col
		_refresh_battle(inverted, accent_col)
	else:
		_triangle_badge.text = "TOKO ANTAR LAPISAN"
		_triangle_badge.modulate = UiTheme.COL_GOLD
		_refresh_shop()

	_refresh_player_bar()


func _refresh_battle(inverted: bool, accent_col: Color) -> void:
	_enemy_name_lbl.text = combat.enemy_def.display_name
	_enemy_portrait_btn.text = "%s\n(Colek!)" % combat.enemy_def.display_name.to_upper()
	_enemy_hp_bar.max_value = combat.enemy_max_hp
	_enemy_hp_bar.value = combat.enemy_hp
	_enemy_hp_lbl.text = "%d / %d HP" % [combat.enemy_hp, combat.enemy_max_hp]
	_enemy_atk_lbl.text = "ATK %d%s" % [combat.enemy_attack, " (Marah ×%d)" % combat.enrage_stacks if combat.enrage_stacks > 0 else ""]

	for c in _enemy_curse_row.get_children():
		c.queue_free()
	for cid in combat.curses:
		var cdef := GameCatalog.get_curse(cid)
		if cdef == null:
			continue
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UiTheme.make_card(Color("271938"), UiTheme.COL_PURPLE, 1, 0, 2))
		pill.tooltip_text = cdef.desc
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		var tag := Label.new()
		tag.text = cdef.display_name.to_upper()
		tag.add_theme_font_size_override("font_size", 11)
		tag.modulate = Color(0.90, 0.72, 1.0)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(tag)
		_enemy_curse_row.add_child(pill)

	for c in _bag_container.get_children():
		c.queue_free()
	for item in combat.bag:
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(34, 34)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		if item["used"]:
			lbl.text = "×"
			lbl.modulate = Color(0.42, 0.40, 0.48)
			chip.add_theme_stylebox_override("panel", UiTheme.make_card(Color("16141a"), Color("2a2633"), 1, 0, 2))
		elif item["hidden"]:
			lbl.text = "?"
			lbl.modulate = Color(0.86, 0.72, 1.0)
			chip.add_theme_stylebox_override("panel", UiTheme.make_card(Color("281a3a"), UiTheme.COL_PURPLE, 1, 0, 2))
		else:
			match item["gesture"]:
				GameTypes.Gesture.ROCK:
					lbl.text = "B"
					chip.add_theme_stylebox_override("panel", UiTheme.make_card(Color("342e38"), Color("7e7588"), 1, 0, 2))
				GameTypes.Gesture.SCISSORS:
					lbl.text = "G"
					chip.add_theme_stylebox_override("panel", UiTheme.make_card(Color("3b1a23"), UiTheme.COL_CRIMSON, 1, 0, 2))
				GameTypes.Gesture.PAPER:
					lbl.text = "K"
					chip.add_theme_stylebox_override("panel", UiTheme.make_card(Color("1a2a42"), UiTheme.COL_BLUE, 1, 0, 2))
		chip.add_child(lbl)
		_bag_container.add_child(chip)

	_law_card.add_theme_stylebox_override("panel", UiTheme.make_card(UiTheme.COL_SURFACE, accent_col, 2, 4))
	_law_title_lbl.text = "SEGITIGA HUKUM (%s)" % ("TERBALIK" if inverted else "NORMAL")
	_law_title_lbl.modulate = accent_col
	var arrow := "<" if inverted else ">"
	var law_txt := "BATU %s GUNTING\nGUNTING %s KERTAS\nKERTAS %s BATU" % [arrow, arrow, arrow]
	if combat.broken_pair.size() == 2:
		law_txt += "\n[PUTUS: %s-%s = SERI]" % [GameTypes.gesture_name(combat.broken_pair[0]), GameTypes.gesture_name(combat.broken_pair[1])]
	_law_diagram_lbl.text = law_txt

	_draw_bet_lbl.text = "TARUHAN SERI: %d×" % combat.draw_multiplier

	var passives: Array[String] = []
	if combat.revealed_not_coming_gesture != -1:
		passives.append("Medis: Pasti BUKAN %s" % GameTypes.gesture_name(combat.revealed_not_coming_gesture as GameTypes.Gesture))
	if combat.iron_stored_damage > 0:
		passives.append("Sarung Besi: +%d Base Dmg" % combat.iron_stored_damage)
	_passive_status_lbl.text = "\n".join(passives)

	var finger_desc := "0 Jari" if selected_gesture == GameTypes.Gesture.ROCK else ("2 Jari (2×)" if selected_gesture == GameTypes.Gesture.SCISSORS else "5 Jari Berantai")
	_clash_player_lbl.text = "Tangan Kiri: %s  (%s)" % [GameTypes.gesture_name(selected_gesture).to_upper(), finger_desc]

	_magician_btn.visible = run_state.glove_id == "magician" and combat.glove_effects_enabled()
	_magician_btn.disabled = combat.magician_flip_used

	for g in range(3):
		var g_enum := g as GameTypes.Gesture
		var btn := _gesture_btns[g]
		btn.disabled = not combat.can_player_pick_gesture(g_enum)
		if selected_gesture == g_enum:
			UiTheme.apply_button_style(btn, Color("473114"), UiTheme.COL_GOLD)
		else:
			UiTheme.apply_button_style(btn, UiTheme.COL_SURFACE_ALT, Color("3c364a"))


func _refresh_shop() -> void:
	_reroll_btn.disabled = run_state.coins < 3
	var cards := _shop_offers_row.get_children()
	for i in range(mini(cards.size(), shop_offers.size())):
		var card := cards[i] as ShopItemWidget
		if card != null:
			card.refresh(shop_offers[i], run_state.coins)


func _refresh_player_bar() -> void:
	var hearts := ""
	for i in range(GameTypes.MAX_LIVES):
		hearts += "♥ " if i < run_state.lives else "♡ "
	_lives_lbl.text = "NYAWA: %s" % hearts.strip_edges()
	_hp_bar.value = run_state.current_life_hp
	_hp_val_lbl.text = "%d / %d HP" % [run_state.current_life_hp, GameTypes.LIFE_MAX_HP]
	var hp_col := UiTheme.COL_GOLD if run_state.current_life_hp <= 25 else UiTheme.COL_GREEN
	UiTheme.apply_bar_style(_hp_bar, hp_col)

	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var disabled_suffix := " [NONAKTIF]" if (combat != null and not combat.glove_effects_enabled()) else ""
	_glove_lbl.text = "Sarung: %s%s" % [g_def.display_name, disabled_suffix]
	_glove_lbl.tooltip_text = "%s\nUmum: %s\nBatu: %s" % [g_def.display_name, g_def.general_desc, g_def.rock_desc]

	_base_dmg_lbl.text = "Base — B:%d  G:%d  K:%d" % [
		run_state.gesture_base_damage[GameTypes.Gesture.ROCK],
		run_state.gesture_base_damage[GameTypes.Gesture.SCISSORS],
		run_state.gesture_base_damage[GameTypes.Gesture.PAPER],
	]

	var active_fingers: Array[int] = []
	if not in_shop:
		active_fingers = GameTypes.active_fingers_for_gesture(selected_gesture)
	for i in range(GameTypes.FINGER_COUNT):
		var locked := combat != null and combat.is_finger_locked(i)
		var highlighted := (not in_shop) and active_fingers.has(i) and not locked
		_ring_widgets[i].refresh(run_state.ring_slots[i], locked, highlighted, in_shop)
