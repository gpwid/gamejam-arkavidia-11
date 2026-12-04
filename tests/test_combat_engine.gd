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
	var g_vis := {GameTypes.Gesture.ROCK: 0, GameTypes.Gesture.SCISSORS: 0, GameTypes.Gesture.PAPER: 0}
	var g_hid := 0
	for item in gambler.bag:
		if item["hidden"]:
			g_hid += 1
		else:
			g_vis[item["gesture"]] = int(g_vis[item["gesture"]]) + 1
	_check(gambler.bag.size() == 6 and g_hid == 2 and g_vis[GameTypes.Gesture.ROCK] >= 1 and g_vis[GameTypes.Gesture.SCISSORS] >= 1 and g_vis[GameTypes.Gesture.PAPER] >= 1, "Gambler has 6 total slots, 2 hidden, and >=1 visible of each gesture")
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
	RunState.active_run = null
	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "main.tscn loads as PackedScene")
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	_check(scene.combat != null and scene._tabletop_area.visible and scene._bell_hint_lbl.text == "[SPASI]", "Prototype starts cleanly in battle")
	scene._on_bell_pressed()

	var rs: RunState = scene.run_state
	rs.coins = 30
	RunState.active_run = rs
	scene.free()

	var shop_packed := load("res://scenes/shop.tscn") as PackedScene
	_check(shop_packed != null, "shop.tscn loads as PackedScene")
	var shop = shop_packed.instantiate()
	root.add_child(shop)
	await process_frame
	_check(shop.run_state == rs and RunState.active_run == null, "Shop receives RunState via active_run handoff")
	_check(shop.shop_offers.size() == 11 and shop._shop_slots.size() == 11, "Shop opens with 11 shelf offers and slots")
	_check(shop._bell_hint_lbl.text == "REROLL $3", "Shop bell hint displays REROLL $3")
	shop._buy_shop_offer(0, 0) # first offer is always a ring
	_check(shop.run_state.ring_slots[0] != null, "Buying shop ring equips into slot 0")
	shop._on_ring_moved(0, 2)
	_check(shop.run_state.ring_slots[0] == null and shop.run_state.ring_slots[2] != null, "Moving ring from slot 0 to 2 works")
	var coins_before_sell: int = shop.run_state.coins
	shop._on_sell_ring_dropped({"slot_index": 2})
	var coins_after_sell: int = shop.run_state.coins
	_check(shop.run_state.ring_slots[2] == null and coins_after_sell > coins_before_sell, "Selling ring refunds coins")
	shop._buy_shop_offer(7, -1) # slot 7 is always Sarung Tinju
	_check(shop.run_state.glove_id == "boxing", "Buying shop glove equips boxing glove")
	var coins_before_bell_reroll: int = shop.run_state.coins
	shop._on_reroll_pressed()
	_check(shop.run_state.coins == coins_before_bell_reroll - 3, "Reroll bell deducts 3 coins")
	shop.free()


func _test_start_menu_and_save() -> void:
	RunState.clear_save()
	var gs := root.get_node_or_null("GameSettings")
	_check(gs != null, "GameSettings autoload exists")
	gs.config_path = "user://test_settings.cfg"
	if FileAccess.file_exists(gs.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.config_path))
	gs.load_and_apply()

	var m_idx := AudioServer.get_bus_index("Master")
	var mu_idx := AudioServer.get_bus_index("Music")
	var sf_idx := AudioServer.get_bus_index("SFX")
	_check(m_idx == 0 and mu_idx > 0 and sf_idx > 0, "Audio buses Master, Music, and SFX exist")
	_check(AudioServer.get_bus_send(mu_idx) == &"Master", "Music bus routes to Master")
	_check(AudioServer.get_bus_send(sf_idx) == &"Master", "SFX bus routes to Master")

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
	_check(menu._bgm_player is AudioStreamPlayer and menu._bgm_player.bus == &"Music", "BgmPlayer routes to Music bus")
	_check(menu._bgm_player.stream != null, "BGM stream is assigned on BgmPlayer")
	_check(menu._bgm_player.stream is AudioStreamOggVorbis and menu._bgm_player.stream.loop == true, "BGM OGG stream has loop enabled")
	_check(menu._bgm_player.volume_db <= -5.0, "BGM volume_db adjusted below 0 dB (%s)" % str(menu._bgm_player.volume_db))
	_check(menu._bgm_player.playing == true, "BGM automatically plays when Main Menu is shown")
	menu._btn_settings.pressed.emit()
	_check(menu._settings_popup.visible == true, "Settings button opens SettingsPopup")
	menu._close_settings_btn.pressed.emit()
	_check(menu._settings_popup.visible == false, "Save & Close closes SettingsPopup")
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

	# Verify full scene transition lifecycle, Audio Bus routing, Settings UI, and Persistence
	_check(gs._transition_layer != null and gs._transition_mat != null, "Checkerboard transition layer and ShaderMaterial initialized")
	change_scene_to_file("res://scenes/start_menu.tscn")
	await process_frame
	await process_frame
	var s1 := current_scene
	_check(s1 != null and s1.name == "StartMenu", "SceneTree loaded StartMenu")
	_check(s1._bgm_player.playing == true, "BGM playing after scene load of StartMenu")
	_check(s1._hover_sfx_player is AudioStreamPlayer and s1._hover_sfx_player.bus == &"SFX", "HoverSFXPlayer routes to SFX bus")
	_check(s1._click_sfx_player is AudioStreamPlayer and s1._click_sfx_player.bus == &"SFX", "ClickSFXPlayer routes to SFX bus")
	_check(s1._hover_sfx_player.volume_db < s1._click_sfx_player.volume_db, "Hover SFX volume is quieter than Click SFX volume")

	# Empty streams must work without error on hover/click
	var orig_hover_stream: AudioStream = s1._hover_sfx_player.stream
	var orig_click_stream: AudioStream = s1._click_sfx_player.stream
	s1._hover_sfx_player.stream = null
	s1._click_sfx_player.stream = null
	s1._btn_settings.mouse_entered.emit()
	s1._btn_settings.pressed.emit()
	s1._close_settings_btn.pressed.emit()
	await process_frame
	s1._hover_sfx_player.stream = orig_hover_stream
	s1._click_sfx_player.stream = orig_click_stream

	# Verify real-time sliders, 0% mute, 100% == 0 dB, linear-to-dB conversion, and persistence
	s1._btn_settings.pressed.emit()
	_check(is_equal_approx(s1._master_volume_slider.value, 100.0) and s1._master_vol_value.text == "100%", "Master slider defaults to 100%")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(m_idx), 0.0), "100% Master volume equals 0 dB")

	s1._music_volume_slider.value = 0.0
	_check(AudioServer.is_bus_mute(mu_idx) == true, "Music 0% mutes Music bus")
	_check(AudioServer.is_bus_mute(sf_idx) == false and AudioServer.is_bus_mute(m_idx) == false, "Music 0% does not mute SFX or Master")

	s1._sfx_volume_slider.value = 0.0
	_check(AudioServer.is_bus_mute(sf_idx) == true, "SFX 0% mutes SFX bus")

	s1._master_volume_slider.value = 0.0
	_check(AudioServer.is_bus_mute(m_idx) == true, "Master 0% mutes Master bus")

	s1._master_volume_slider.value = 80.0
	s1._music_volume_slider.value = 50.0
	s1._sfx_volume_slider.value = 60.0
	s1._fullscreen_check.button_pressed = true
	_check(AudioServer.is_bus_mute(m_idx) == false and absf(AudioServer.get_bus_volume_db(mu_idx) - linear_to_db(0.5)) < 0.05, "50% Music uses linear_to_db(0.5)")
	_check(s1._music_vol_value.text == "50%" and s1._sfx_vol_value.text == "60%" and s1._master_vol_value.text == "80%", "Percentage labels update live")
	s1._close_settings_btn.pressed.emit()
	await process_frame

	# Reopen SettingsPopup and verify sliders do not reset to default
	s1._btn_settings.pressed.emit()
	_check(is_equal_approx(s1._master_volume_slider.value, 80.0) and is_equal_approx(s1._music_volume_slider.value, 50.0) and is_equal_approx(s1._sfx_volume_slider.value, 60.0), "Reopening Settings preserves slider values")
	_check(s1._fullscreen_check.button_pressed == true, "Reopening Settings preserves Fullscreen toggle")
	s1._close_settings_btn.pressed.emit()
	await process_frame

	# Simulate cold restart reload from ConfigFile
	gs.volumes = {"master_volume": 100.0, "music_volume": 100.0, "sfx_volume": 100.0}
	gs.fullscreen_mode = false
	gs.load_and_apply()
	_check(is_equal_approx(gs.get_bus_volume_percent("master_volume"), 80.0), "Saved Master volume reloads from ConfigFile")
	_check(is_equal_approx(gs.get_bus_volume_percent("music_volume"), 50.0), "Saved Music volume reloads from ConfigFile")
	_check(is_equal_approx(gs.get_bus_volume_percent("sfx_volume"), 60.0), "Saved SFX volume reloads from ConfigFile")
	_check(gs.fullscreen_mode == true, "Saved Fullscreen mode reloads from ConfigFile")

	# Verify hover/disabled/exit/click SFX behavior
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
	_check(s1._click_sfx_player.playing == true, "Closing popup Save & Close button plays Click SFX")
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
	_check(absf(AudioServer.get_bus_volume_db(mu_idx) - linear_to_db(0.5)) < 0.05, "Audio Bus settings persist across scene change")
	s_main._update_law_triangle(false, [])
	_check(s_main._broken_edge_icon.visible == false, "LawDial hides BrokenEdgeIcon when triangle is intact")
	s_main._update_law_triangle(false, [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS])
	_check(s_main._broken_edge_icon.visible and is_equal_approx(s_main._broken_edge_icon.rotation, 2.0944), "LawDial aligns BrokenEdgeIcon horizontally for Rock-Scissors")
	_check(s_main._arrow_rs.material.get_shader_parameter("hide_arrow_leg") == true and s_main._arrow_sp.material.get_shader_parameter("hide_flat_leg") == true, "LawDial masks broken bottom arrow legs in normal mode")
	s_main._update_law_triangle(true, [GameTypes.Gesture.PAPER, GameTypes.Gesture.ROCK])
	_check(is_equal_approx(s_main._broken_edge_icon.rotation, 0.0) and s_main._arrow_sp.material.get_shader_parameter("hide_arrow_leg") == true and s_main._arrow_pr.material.get_shader_parameter("hide_flat_leg") == true, "LawDial masks flipped right edge legs when inverted")
	for eid in ["bruiser", "tailor", "stamper", "mimic", "gambler", "judge"]:
		var p_map: Dictionary = s_main.ENEMY_PORTRAITS.get(eid, {})
		_check(p_map.get("neutral") != null and p_map.get("smug") != null and p_map.get("hurt") != null, "All 3 expressions loaded for enemy: %s" % eid)
	s_main._set_player_portrait_state("shock")
	_check(s_main._player_portrait.texture == s_main.MC_PORTRAITS["shock"], "PlayerPortrait switches expression to shock")
	s_main._hp_bar.value = 30.0
	_check(is_equal_approx(s_main._player_hp_graphic.material.get_shader_parameter("fill_ratio"), 0.5), "Player special HP bar updates shader fill_ratio")
	s_main._enemy_hp_bar.max_value = 100.0
	s_main._enemy_hp_bar.value = 25.0
	_check(is_equal_approx(s_main._enemy_hp_graphic.material.get_shader_parameter("fill_ratio"), 0.25), "Enemy special HP bar updates shader fill_ratio")
	s_main._apply_turn_visuals({"damage_to_enemy": 25, "damage_to_player": 0, "boss_event": "", "poisoned": false}, GameTypes.Outcome.WIN, "-25", "MENANG!", Color.YELLOW, 0, false)
	var e_fx: Dictionary = s_main._last_avatar_fx.get(s_main._enemy_portrait_btn, {})
	var p_fx: Dictionary = s_main._last_avatar_fx.get(s_main._player_portrait, {})
	_check(e_fx.get("color") == s_main.AVATAR_RED_FLASH and e_fx.get("shake") == true, "Enemy avatar flashes red with shake on damage")
	_check(p_fx.get("color") == s_main.AVATAR_GREEN_FLASH and p_fx.get("shake") == false, "Player avatar flashes green without shake when smug")
	s_main._apply_turn_visuals({"damage_to_enemy": 0, "damage_to_player": 20, "boss_event": "", "poisoned": false}, GameTypes.Outcome.LOSE, "-20", "KALAH!", Color.RED, 0, true)
	e_fx = s_main._last_avatar_fx.get(s_main._enemy_portrait_btn, {})
	p_fx = s_main._last_avatar_fx.get(s_main._player_portrait, {})
	_check(p_fx.get("color") == s_main.AVATAR_RED_FLASH and p_fx.get("shake") == true, "Player avatar flashes red with shake on damage")
	_check(e_fx.get("color") == s_main.AVATAR_GREEN_FLASH and e_fx.get("shake") == false, "Enemy avatar flashes green without shake when smug")
	for eid in ["bruiser", "tailor", "stamper", "mimic", "gambler", "judge"]:
		var edef := GameCatalog.get_enemy(eid)
		for qk in ["intro", "poke", "win", "hurt", "draw"]:
			var qv = edef.quips.get(qk, [])
			_check(qv is Array and qv.size() >= 3, "Enemy %s has 3+ quips for %s" % [eid, qk])
	_check(s_main._pick_quip("hurt", "") != "", "_pick_quip returns non-empty hurt quip")
	_check(gs._cursor_point != null and gs._cursor_pinch != null and gs._cursor_grab != null, "GameSettings loaded all 3 hand cursor textures")
	_check(gs._cursor_point.get_size() == Vector2(48, 48) and gs._cursor_pinch.get_size() == Vector2(48, 48) and gs._cursor_grab.get_size() == Vector2(48, 48), "Cursor textures resized to 48x48")
	_check(s_main._bell_btn is TextureButton and s_main._bell_btn.texture_normal == s_main.TEX_BELL_IDLE, "BellBtn renders bell.png TextureButton")
	_check(s_main._bell_btn.texture_click_mask != null and s_main._bell_btn.texture_click_mask.get_bitv(Vector2i(640, 640)) and not s_main._bell_btn.texture_click_mask.get_bitv(Vector2i(10, 10)), "BellBtn alpha click mask hits bell body and ignores empty corner")
	s_main._ring_bell_visual()
	_check(s_main._bell_btn.texture_normal == s_main.TEX_BELL_RANG, "BellBtn swaps to bell_rang.png when rung")
	_check(s_main._enemy_portrait_btn.tooltip_text.find("Efek:") != -1, "Enemy portrait displays enemy gimmick tooltip")
	_check(s_main.find_child("MetaStatsLabel", true, false) == null, "MetaStatsLabel removed from sidebar footer")
	var game_theme := load("res://assets/ui/game_theme.tres") as Theme
	_check(game_theme != null and game_theme.has_stylebox("panel", "TooltipPanel"), "Custom comic tooltip theme loads cleanly")
	s_main._add_mystery_bag_counter(2)
	var m_pill: Node = s_main._bag_container.find_child("MysteryBagPill", false, false)
	_check(m_pill != null and (m_pill.get_child(0) as Label).text == "? 2x", "MysteryBagPill groups ? and count inside unified purple badge")
	s_main._menu_btn.pressed.emit()
	await process_frame
	await process_frame
	var s2 := current_scene
	_check(s2 != null and s2.name == "StartMenu", "Returned to StartMenu from gameplay")
	_check(s2._bgm_player.playing == true, "BGM plays again after returning to StartMenu")
	_check(is_equal_approx(s2._music_volume_slider.value, 50.0), "StartMenu sliders retain saved settings after returning from gameplay")
	s2._stop_menu_bgm()

	RunState.active_run = rs
	gs.transition_to_scene("res://scenes/shop.tscn")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "ShopScreen", "Transition switches to standalone ShopScreen")
	current_scene.run_state.advance_after_shop()
	RunState.active_run = current_scene.run_state
	gs.transition_to_scene("res://scenes/main.tscn")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "MainPrototype" and current_scene.run_state.layer == 4, "Transition returns to MainPrototype on next layer")
	RunState.active_run = null
	if current_scene != null:
		current_scene.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(gs.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.config_path))
	gs.config_path = gs.DEFAULT_SETTINGS_PATH
	gs.load_and_apply()
	RunState.clear_save()
