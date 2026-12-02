extends SceneTree

## Headless verification suite for GameTypes, GameCatalog, RunState, and CombatEngine.
## Run with: godot --headless --path . -s res://tests/test_combat_engine.gd

var _failures: int = 0


func _initialize() -> void:
	_run_tests()


func _run_tests() -> void:
	_test_scaling_table()
	_test_triangle_and_boxing_rule()
	_test_health_gate()
	_test_scissors_double_and_mirror_chain()
	_test_paper_loss_locks_and_glass_shatter()
	_test_iron_glove_draw_and_enrage_venom()
	_test_gambler_and_mimic_and_stamper()
	await _test_prototype_scene_and_shop()
	await _test_start_menu_and_save()

	if _failures > 0:
		push_error("FAILED %d assertions!" % _failures)
		quit(1)
	else:
		print("ALL BARE HANDS COMBAT ENGINE TESTS PASSED!")
		quit(0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _make_rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


func _force_enemy_gesture(engine: CombatEngine, g: GameTypes.Gesture) -> void:
	for i in range(engine.bag.size()):
		if not engine.bag[i]["used"] and engine.bag[i]["gesture"] == g:
			engine.pending_enemy_slot = i
			return
	# Fallback: overwrite pending slot for deterministic test control.
	engine.bag[engine.pending_enemy_slot]["gesture"] = g


func _test_scaling_table() -> void:
	_check(GameCatalog.enemy_max_hp(1, GameTypes.EncounterType.NORMAL) == 60, "L1 Normal HP == 60")
	_check(GameCatalog.enemy_max_hp(1, GameTypes.EncounterType.ELITE) == 90, "L1 Elite HP == 90")
	_check(GameCatalog.enemy_max_hp(1, GameTypes.EncounterType.BOSS) == 132, "L1 Boss HP == 132")
	_check(GameCatalog.enemy_max_hp(5, GameTypes.EncounterType.NORMAL) == 703, "L5 Normal HP == 703")
	_check(GameCatalog.enemy_max_hp(5, GameTypes.EncounterType.ELITE) == 1054, "L5 Elite HP == 1054")
	_check(GameCatalog.enemy_max_hp(5, GameTypes.EncounterType.BOSS) == 1546, "L5 Boss HP == 1546")
	_check(GameCatalog.enemy_base_attack(3) == 25, "L3 ATK == 25")
	_check(GameCatalog.enemy_base_attack(4) == 30, "L4 ATK == 30")
	_check(GameCatalog.enemy_base_attack(6) == 35, "L6 ATK == 35")


func _test_triangle_and_boxing_rule() -> void:
	_check(GameTypes.resolve_clash(GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.TriangleMode.NORMAL) == GameTypes.Outcome.WIN, "Rock beats Scissors")
	_check(GameTypes.resolve_clash(GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.TriangleMode.INVERTED) == GameTypes.Outcome.LOSE, "Inverted: Scissors beats Rock")
	_check(GameTypes.resolve_clash(GameTypes.Gesture.ROCK, GameTypes.Gesture.ROCK, GameTypes.TriangleMode.NORMAL, [], true) == GameTypes.Outcome.WIN, "Boxing glove: Rock vs Rock wins")
	_check(GameTypes.resolve_clash(GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.TriangleMode.NORMAL, [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS]) == GameTypes.Outcome.DRAW, "Broken edge forces Draw")


func _test_health_gate() -> void:
	var rs := RunState.new()
	var res := rs.apply_damage(999)
	_check(res["life_broken"] == true and res["game_over"] == false, "Health gate breaks 1 life, excess discarded")
	_check(rs.lives == 2 and rs.current_life_hp == 60, "New life starts at 60 HP")
	rs.apply_damage(60)
	var final_res := rs.apply_damage(60)
	_check(final_res["game_over"] == true and rs.lives == 0, "0 lives triggers game over")


func _test_scissors_double_and_mirror_chain() -> void:
	var rs := RunState.new()
	rs.glove_id = "boxing" # +5 base dmg all gestures
	rs.equip_ring(GameTypes.Finger.INDEX, "coal") # +15 flat (triggers 2x -> +30)
	rs.equip_ring(GameTypes.Finger.MIDDLE, "mirror") # mimics coal (+15 flat, 2x -> +30)
	var eng := CombatEngine.new(rs, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(42))
	_force_enemy_gesture(eng, GameTypes.Gesture.PAPER)
	var rep := eng.resolve_turn(GameTypes.Gesture.SCISSORS)
	# (15 + 5 + 30 + 30) * 1 = 80
	_check(rep["outcome"] == GameTypes.Outcome.WIN, "Scissors beats Paper")
	_check(rep["damage_to_enemy"] == 80, "Scissors 2x Index+Middle with Coal+Mirror deals 80, got %d" % rep["damage_to_enemy"])


func _test_paper_loss_locks_and_glass_shatter() -> void:
	var rs := RunState.new()
	rs.equip_ring(GameTypes.Finger.RING, "glass")
	var eng := CombatEngine.new(rs, "bruiser", 1, GameTypes.EncounterType.NORMAL, [], _make_rng(7))
	_force_enemy_gesture(eng, GameTypes.Gesture.SCISSORS)
	var rep := eng.resolve_turn(GameTypes.Gesture.PAPER)
	_check(rep["outcome"] == GameTypes.Outcome.LOSE, "Paper loses to Scissors")
	_check(rep["shattered_rings"].has(GameTypes.Finger.RING), "Glass ring shatters on loss")
	_check(rs.ring_slots[GameTypes.Finger.RING] == null, "Glass ring removed from RunState")
	_check(rep["locked_finger"] != -1 and eng.is_finger_locked(rep["locked_finger"]), "Paper loss locks 1 finger for next turn")

	# Next turn with Rock (safe): lock expires at end of that turn.
	var locked_idx: int = rep["locked_finger"]
	_force_enemy_gesture(eng, GameTypes.Gesture.SCISSORS)
	eng.resolve_turn(GameTypes.Gesture.ROCK)
	_check(not eng.is_finger_locked(locked_idx), "1-turn finger lock clears after next turn")


func _test_iron_glove_draw_and_enrage_venom() -> void:
	var rs := RunState.new()
	rs.glove_id = "iron"
	var eng := CombatEngine.new(rs, "bruiser", 1, GameTypes.EncounterType.ELITE, ["venomous"], _make_rng(11))
	# Drain all 6 bag gestures with draws/wins until refill triggers Enrage + Venomous.
	for _i in range(6):
		if eng.battle_over:
			break
		_force_enemy_gesture(eng, GameTypes.Gesture.ROCK)
		eng.resolve_turn(GameTypes.Gesture.ROCK)
	_check(eng.enrage_stacks == 1 and eng.enemy_attack == 40, "Refill triggers Enrage (+15 ATK -> 40)")
	_check(rs.current_life_hp == 45, "Venomous deals 15 poison damage on refill (60 -> 45)")
	_check(eng.iron_stored_damage == 120, "6 Draws with Iron glove stored 120 dmg")


func _test_gambler_and_mimic_and_stamper() -> void:
	var rs := RunState.new()
	var gambler := CombatEngine.new(rs, "gambler", 1, GameTypes.EncounterType.NORMAL, [], _make_rng(99))
	_force_enemy_gesture(gambler, GameTypes.Gesture.ROCK)
	var draw_rep := gambler.resolve_turn(GameTypes.Gesture.ROCK)
	_check(draw_rep["draw_multiplier"] == 2, "Gambler draw doubles multiplier (1 -> 2)")
	_force_enemy_gesture(gambler, GameTypes.Gesture.PAPER)
	var lose_rep := gambler.resolve_turn(GameTypes.Gesture.ROCK)
	_check(lose_rep["damage_to_player"] == 38, "Gambler draw penalty 25 * 1.5 = 38 rounded, got %d" % lose_rep["damage_to_player"])

	var rs2 := RunState.new()
	var stamper := CombatEngine.new(rs2, "stamper", 1, GameTypes.EncounterType.BOSS, [], _make_rng(5)) # HP = 132, 25% = 33
	_force_enemy_gesture(stamper, GameTypes.Gesture.SCISSORS)
	var s_rep := stamper.resolve_turn(GameTypes.Gesture.ROCK) # 15 + 10 (bare_hands rock) = 25 < 33 -> halved to 13
	_check(s_rep["damage_to_enemy"] == 13, "Stamper halves hits under 25%% max HP (25 -> 13), got %d" % s_rep["damage_to_enemy"])


func _test_prototype_scene_and_shop() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "main.tscn loads as PackedScene")
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	_check(scene.combat != null and not scene.in_shop, "Prototype starts in battle")
	scene._on_bell_pressed()

	scene.run_state.coins = 30
	scene._open_shop()
	_check(scene.in_shop and scene.shop_offers.size() >= 5, "Shop opens with offers")
	scene._buy_shop_offer(0, 0) # first offer is always a ring
	_check(scene.run_state.ring_slots[0] != null, "Buying shop ring equips into slot 0")
	scene._on_ring_moved(0, 2)
	_check(scene.run_state.ring_slots[0] == null and scene.run_state.ring_slots[2] != null, "Moving ring from slot 0 to 2 works")
	var coins_before_sell: int = scene.run_state.coins
	scene._on_sell_ring_dropped({"slot_index": 2})
	var coins_after_sell: int = scene.run_state.coins
	_check(scene.run_state.ring_slots[2] == null and coins_after_sell > coins_before_sell, "Selling ring refunds coins")
	scene._on_reroll_pressed()
	_check(scene.run_state.coins == coins_after_sell - 3, "Reroll deducts 3 coins")
	scene.free()


func _test_start_menu_and_save() -> void:
	RunState.clear_save()
	var packed := load("res://scenes/start_menu.tscn") as PackedScene
	_check(packed != null, "start_menu.tscn loads as PackedScene")
	var menu = packed.instantiate()
	root.add_child(menu)
	await process_frame

	_check(menu._btn_continue.disabled == true, "Continue disabled when no save exists")
	_check(menu._btn_new_game.texture_click_mask != null, "New Game button has alpha BitMap click mask")
	_check(menu._btn_credit.texture_click_mask != null, "Credit button has alpha BitMap click mask")
	_check(menu._btn_quit.texture_click_mask != null, "Quit button has alpha BitMap click mask")
	_check(menu._btn_settings.texture_click_mask != null, "Settings button has alpha BitMap click mask")
	_check(menu._quit_dialog.visible == false, "QuitDialog starts hidden")
	_check(menu._bgm_player is AudioStreamPlayer, "StartMenu uses AudioStreamPlayer for global BGM")
	_check(menu._bgm_player.stream != null, "BGM stream is assigned on BgmPlayer")
	_check(menu._bgm_player.stream is AudioStreamOggVorbis and menu._bgm_player.stream.loop == true, "BGM OGG stream has loop enabled")
	_check(menu._bgm_player.volume_db <= -5.0, "BGM volume_db adjusted below 0 dB (%s)" % str(menu._bgm_player.volume_db))
	_check(menu._bgm_player.playing == true, "BGM automatically plays when Main Menu is shown")
	menu._btn_settings.pressed.emit()
	menu._close_settings_btn.pressed.emit()
	menu._start_menu_bgm()
	_check(menu._bgm_player.playing == true, "BGM continues cleanly across UI popups and repeated _start_menu_bgm calls")
	menu._stop_menu_bgm()
	_check(menu._bgm_player.playing == false, "BGM stops when leaving Main Menu")
	_check(menu._quit_yes_btn.label_text == "Yes" and menu._quit_yes_btn.texture_click_mask != null, "Quit Yes DialogButton ready with click mask")
	_check(menu._quit_no_btn.label_text == "No" and menu._quit_no_btn.texture_click_mask != null, "Quit No DialogButton ready with click mask")
	menu._btn_quit.pressed.emit()
	_check(menu._quit_dialog.visible == true, "Pressing Quit opens QuitDialog")
	menu._quit_no_btn.pressed.emit()
	_check(menu._quit_dialog.visible == false, "Pressing No closes QuitDialog")
	menu.free()

	var rs := RunState.new()
	rs.layer = 3
	rs.coins = 22
	rs.equip_ring(0, "coal")
	rs.save_to_disk(true)
	_check(RunState.has_save(), "Save file created on disk")

	var menu2 = packed.instantiate()
	root.add_child(menu2)
	await process_frame
	_check(menu2._btn_continue.disabled == false, "Continue enabled when save exists")
	_check(menu2._bgm_player.playing == true, "BGM plays again when returning to Main Menu")
	menu2.free()

	var rs_loaded := RunState.new()
	var load_res := rs_loaded.load_from_disk()
	_check(load_res["ok"] and load_res["in_shop"], "Save loads shop state")
	_check(rs_loaded.layer == 3 and rs_loaded.coins == 22, "Save restores layer and coins")
	_check(rs_loaded.ring_slots[0] != null and rs_loaded.ring_slots[0]["id"] == "coal", "Save restores equipped ring")
	RunState.clear_save()

	# Verify full scene transition lifecycle: StartMenu -> Main -> StartMenu
	change_scene_to_file("res://scenes/start_menu.tscn")
	await process_frame
	await process_frame
	var s1 := current_scene
	_check(s1 != null and s1.name == "StartMenu", "SceneTree loaded StartMenu")
	_check(s1._bgm_player.playing == true, "BGM playing after scene load of StartMenu")
	_check(s1._hover_sfx_player is AudioStreamPlayer and s1._hover_sfx_player.stream == null, "HoverSFXPlayer exists with empty default stream")
	_check(s1._click_sfx_player is AudioStreamPlayer and s1._click_sfx_player.stream == null, "ClickSFXPlayer exists with empty default stream")
	_check(s1._hover_sfx_player.volume_db < s1._click_sfx_player.volume_db, "Hover SFX volume is quieter than Click SFX volume")
	# Empty streams must work without error on hover/click
	s1._btn_settings.mouse_entered.emit()
	s1._btn_settings.pressed.emit()
	s1._close_settings_btn.pressed.emit()
	await process_frame

	# In-memory AudioStreamGenerator verifies hover/disabled/exit/click without temp audio files
	var gen_hover := AudioStreamGenerator.new()
	var gen_click := AudioStreamGenerator.new()
	s1._hover_sfx_player.stream = gen_hover
	s1._click_sfx_player.stream = gen_click
	s1._btn_continue.mouse_entered.emit()
	_check(s1._hover_sfx_player.playing == false, "Disabled Continue button does not play Hover SFX")
	s1._btn_settings.mouse_entered.emit()
	_check(s1._hover_sfx_player.playing == true and s1._bgm_player.playing == true, "Hovering enabled button plays Hover SFX alongside BGM")
	s1._hover_sfx_player.stop()
	s1._btn_settings.mouse_exited.emit()
	_check(s1._hover_sfx_player.playing == false, "Exiting button does not play Hover SFX")
	s1._btn_settings.pressed.emit()
	_check(s1._click_sfx_player.playing == true and s1._bgm_player.playing == true, "Pressing button plays Click SFX alongside BGM")
	s1._click_sfx_player.stop()
	await process_frame
	s1._close_settings_btn.pressed.emit()
	_check(s1._click_sfx_player.playing == true, "Closing popup Back/Close button plays Click SFX")
	s1._hover_sfx_player.stop()
	s1._click_sfx_player.stop()
	s1._hover_sfx_player.stream = null
	s1._click_sfx_player.stream = null
	await process_frame

	s1._btn_new_game.pressed.emit()
	await process_frame
	await process_frame
	var s_main := current_scene
	_check(s_main != null and s_main.name == "MainPrototype", "Transitioned to MainPrototype gameplay scene")
	_check(s_main.find_child("BgmPlayer", true, false) == null, "No menu BgmPlayer active in gameplay scene")
	s_main._menu_btn.pressed.emit()
	await process_frame
	await process_frame
	var s2 := current_scene
	_check(s2 != null and s2.name == "StartMenu", "Returned to StartMenu from gameplay")
	_check(s2._bgm_player.playing == true, "BGM plays again after returning to StartMenu")
	s2._stop_menu_bgm()
	s2.queue_free()
	await process_frame
	await process_frame
	RunState.clear_save()
