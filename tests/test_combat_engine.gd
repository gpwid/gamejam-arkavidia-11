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
	await _test_stabilization_and_endless_upgrades()
	await _test_prototype_scene_and_shop()
	await _test_start_menu_and_save()
	await _test_bgm_crossfade()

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
	_check(eng.iron_stored_damage == 150, "6 Draws with Iron glove stored 150 dmg (+25/draw)")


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
	if FileAccess.file_exists(RunState.HIGH_SCORE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunState.HIGH_SCORE_PATH))
	var gs := root.get_node_or_null("GameSettings")
	_check(gs != null, "GameSettings autoload exists")
	gs.config_path = "user://test_settings.cfg"
	if FileAccess.file_exists(gs.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.config_path))
	gs.load_and_apply()

	var am := root.get_node_or_null("AudioManager")
	_check(am != null, "AudioManager autoload exists")
	_check(am.config != null and am.config is AudioConfig, "AudioManager loads AudioConfig resource")
	_check(am.config.rock_audio != null and am.config.scissors_audio != null and am.config.paper_audio != null, "AudioConfig holds separate GestureAudioSet resources")
	_check(am.config.character_bgm_list.size() == 8 and am.config.get_character_entry("magician") != null and am.config.get_character_entry("magician").bgm != null and am.config.get_character_entry("magician_final_act") != null, "AudioConfig defines entries for all 7 enemies plus magician_final_act template")

	var m_idx := AudioServer.get_bus_index("Master")
	var mu_idx := AudioServer.get_bus_index("Music")
	var sf_idx := AudioServer.get_bus_index("SFX")
	_check(m_idx == 0 and mu_idx > 0 and sf_idx > 0, "Audio buses Master, Music, and SFX exist")
	_check(AudioServer.get_bus_send(mu_idx) == &"Master", "Music bus routes to Master")
	_check(AudioServer.get_bus_send(sf_idx) == &"Master", "SFX bus routes to Master")
	_check(am.get_active_bgm_player().bus == &"Music", "AudioManager BGM routes to Music bus")
	_check(am._sfx_pool.size() >= 4 and am._sfx_pool[0].bus == &"SFX", "AudioManager SFX pool routes to SFX bus")

	_check(String(ProjectSettings.get_setting("application/run/main_scene", "")) == "res://scenes/splash_screen.tscn", "Main scene starts on studio SplashScreen")
	_check(String(ProjectSettings.get_setting("application/boot_splash/image", "")) == "res://assets/ui/menu/logo_bare_hands.png", "Godot boot splash uses BARE HANDS game logo")
	var boot_bg: Color = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.BLACK)
	var clear_col: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color", Color.GRAY)
	_check(boot_bg.is_equal_approx(clear_col), "Default viewport clear color matches boot_splash bg_color for seamless transition")
	change_scene_to_file("res://scenes/splash_screen.tscn")
	await process_frame
	await process_frame
	var s_splash := current_scene
	_check(s_splash != null and s_splash.name == "SplashScreen", "SplashScreen loads cleanly as entry scene")
	var splash_mat := s_splash._logo_rect.material as ShaderMaterial
	_check(splash_mat != null and is_equal_approx(float(splash_mat.get_shader_parameter("color_shift")), 0.0), "SplashScreen logo starts in original blue state")
	var any_key := InputEventKey.new()
	any_key.pressed = true
	any_key.keycode = KEY_K
	root.push_input(any_key)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "StartMenu", "Any keyboard key skips SplashScreen straight to StartMenu")
	change_scene_to_file("res://scenes/splash_screen.tscn")
	await process_frame
	await process_frame
	var any_click := InputEventMouseButton.new()
	any_click.pressed = true
	any_click.button_index = MOUSE_BUTTON_RIGHT
	root.push_input(any_click)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "StartMenu", "Any mouse click skips SplashScreen straight to StartMenu")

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
	_check(menu.find_child("BgmPlayer", true, false) == null, "StartMenu delegates BGM to persistent AudioManager")
	_check(am.get_active_bgm_player().playing == true and am.get_current_bgm_stream() == am.config.menu_bgm, "Menu BGM plays via AudioManager")
	_check(am.config.menu_bgm is AudioStreamOggVorbis and am.config.menu_bgm.loop == true, "Menu BGM OGG stream has loop enabled")
	menu._btn_settings.pressed.emit()
	_check(menu._settings_popup.visible == true, "Settings button opens SettingsPopup")
	menu._close_settings_btn.pressed.emit()
	_check(menu._settings_popup.visible == false, "Save & Close closes SettingsPopup")
	_check(am.get_active_bgm_player().playing == true, "Menu BGM continues across UI popups")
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
	_check(am.get_active_bgm_player().playing == true, "Menu BGM active when StartMenu loads")
	menu2.free()

	var rs_loaded := RunState.new()
	var load_res := rs_loaded.load_from_disk()
	_check(load_res["ok"] and load_res["in_shop"], "Save loads shop state")
	_check(rs_loaded.layer == 3 and rs_loaded.coins == 22, "Save restores layer and coins")
	_check(rs_loaded.ring_slots[0] != null and rs_loaded.ring_slots[0]["id"] == "coal", "Save restores equipped ring")
	RunState.clear_save()
	if FileAccess.file_exists(RunState.HIGH_SCORE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunState.HIGH_SCORE_PATH))

	# Verify full scene transition lifecycle, Audio Bus routing, Settings UI, and Persistence
	_check(gs._transition_layer != null and gs._transition_mat != null, "Checkerboard transition layer and ShaderMaterial initialized")
	change_scene_to_file("res://scenes/start_menu.tscn")
	await process_frame
	await process_frame
	var s1 := current_scene
	_check(s1 != null and s1.name == "StartMenu", "SceneTree loaded StartMenu")
	_check(am.get_active_bgm_player().playing == true, "BGM playing after scene load of StartMenu")

	# Empty SFX streams must work without error on hover/click
	var orig_hover_stream: AudioStream = am.config.ui_hover_sfx
	var orig_click_stream: AudioStream = am.config.ui_click_sfx
	am.config.ui_hover_sfx = null
	am.config.ui_click_sfx = null
	am.stop_all_sfx()
	s1._btn_settings.mouse_entered.emit()
	s1._btn_settings.pressed.emit()
	s1._close_settings_btn.pressed.emit()
	await process_frame
	am.config.ui_hover_sfx = orig_hover_stream
	am.config.ui_click_sfx = orig_click_stream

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

	# Verify hover/disabled/exit/click SFX behavior with in-memory AudioStreamGenerator
	var gen_hover := AudioStreamGenerator.new()
	var gen_click := AudioStreamGenerator.new()
	am.config.ui_hover_sfx = gen_hover
	am.config.ui_click_sfx = gen_click
	am.stop_all_sfx()
	s1._btn_continue.mouse_entered.emit()
	_check(_count_playing_sfx(am, gen_hover) == 0, "Disabled Continue button does not play Hover SFX")
	s1._btn_settings.mouse_entered.emit()
	_check(_count_playing_sfx(am, gen_hover) == 1 and am.get_active_bgm_player().playing == true, "Hovering enabled button plays Hover SFX alongside BGM")
	am.stop_all_sfx()
	s1._btn_settings.mouse_exited.emit()
	_check(_count_playing_sfx(am, gen_hover) == 0, "Exiting button does not play Hover SFX")
	s1._btn_settings.pressed.emit()
	_check(_count_playing_sfx(am, gen_click) == 1 and am.get_active_bgm_player().playing == true, "Pressing button plays Click SFX alongside BGM")
	am.stop_all_sfx()
	await process_frame
	s1._close_settings_btn.pressed.emit()
	_check(_count_playing_sfx(am, gen_click) == 1, "Closing popup Save & Close button plays Click SFX")
	am.stop_all_sfx()
	am.config.ui_hover_sfx = orig_hover_stream
	am.config.ui_click_sfx = orig_click_stream
	await process_frame

	# Verify full-screen Credit Scrolling modal with btn_close and Sound Design credit
	s1._btn_credit.pressed.emit()
	await process_frame
	var credit_y_start: float = s1._credits_track.position.y
	await process_frame
	_check(s1._credit_popup.visible and s1._close_credit_btn is TextureButton and s1._credits_track.position.y < credit_y_start, "CreditPopup opens full-screen, auto-scrolls upward, and uses TextureButton btn_close")
	var has_sound_credit := false
	var has_asset_credit := false
	var has_ai_claim := false
	for child in s1._credits_track.get_children():
		if child is Label and child.text.to_lower().contains("generative ai"):
			has_ai_claim = true
		for sub in child.get_children():
			if sub is Label:
				if sub.text.find("Zhidan Iannov Saaba") != -1 and sub.text.find("Sound Design & Music") != -1:
					has_sound_credit = true
				if sub.text.find("PixyMoon") != -1:
					has_asset_credit = true
	_check(has_sound_credit and has_asset_credit and not has_ai_claim, "Credits list includes Sound Design & Asset Credits without Generative AI claim")
	s1._close_credit_btn.pressed.emit()
	await process_frame
	_check(not s1._credit_popup.visible, "CloseCreditBtn closes CreditPopup cleanly")

	s1._btn_new_game.pressed.emit()
	await process_frame
	await process_frame
	var s_cut := current_scene
	_check(s_cut != null and s_cut.name == "IntroCutscene", "New Game transitions to IntroCutscene scene")
	_check(s_cut.find_child("ChapterBanner", true, false) == null, "Cutscene has no ADEGAN banner")
	_check(s_cut.get_mode() == "intro" and s_cut.get_step_count() == 19 and s_cut.get_current_scene_id() == 1, "Intro cutscene loads 19 Bahasa Indonesia steps across Scenes 1-6")
	var click_ev := InputEventMouseButton.new()
	click_ev.button_index = MOUSE_BUTTON_LEFT
	click_ev.pressed = true
	click_ev.position = Vector2(640.0, 360.0)
	root.push_input(click_ev) # finish transition
	await process_frame
	click_ev.position = Vector2(640.0, 600.0) # click right over DialogCard
	root.push_input(click_ev) # finish typewriter
	await process_frame
	root.push_input(click_ev) # advance to step 1 (Magician)
	await process_frame
	_check(s_cut.get_current_step_index() == 1, "Mouse left click anywhere on screen advances cutscene dialogue")
	# Walk all remaining Intro steps (Scenes 1-6) to verify completion transition
	var safety := 0
	while current_scene == s_cut and safety < 80:
		s_cut.advance()
		await process_frame
		safety += 1
	await process_frame
	var s_main := current_scene
	_check(s_main != null and s_main.name == "MainPrototype" and safety < 80, "Completing Intro Scenes 1-6 transitions cleanly to MainPrototype")
	_check(s_main._tutorial_overlay.is_open() and s_main._tutorial_overlay._phase == "prompt" and s_main._tutorial_overlay._choice_row.visible, "Pesulap prompts tutorial choice after intro cutscene")
	s_main._tutorial_overlay._decline_btn.pressed.emit()
	_check(not s_main.run_state.tutorial_active and s_main._tutorial_overlay._phase == "decline_quip" and s_main._tutorial_overlay._dialogue_lbl.text != "", "Declining tutorial plays single Magician dismissal line")
	s_main._tutorial_overlay._handle_advance_input()
	_check(not s_main._tutorial_overlay.is_open(), "Dismissal line closes tutorial overlay cleanly")
	RunState.tutorial_prompt_pending = true
	s_main._maybe_start_battle_tutorial()
	s_main._tutorial_overlay._accept_btn.pressed.emit()
	_check(s_main.run_state.tutorial_active and s_main._tutorial_overlay.is_open() and s_main._tutorial_overlay._phase == "steps", "Accepting tutorial enters Battle tutorial steps")
	for step_i in range(5):
		var box_r: Rect2 = s_main._tutorial_overlay.get_box_rect()
		var hole_r: Rect2 = s_main._tutorial_overlay.get_hole_rect()
		_check(hole_r.size.x > 40.0 and hole_r.size.y > 40.0 and not box_r.intersects(hole_r), "Battle tutorial step %d spotlight has zero overlap with dialog box" % (step_i + 1))
		_check(not s_main._tutorial_overlay._dialogue_lbl.get_parsed_text().contains("[color="), "Battle tutorial step %d BBCode highlights parse cleanly" % (step_i + 1))
		s_main._tutorial_overlay._handle_advance_input()
	_check(not s_main._tutorial_overlay.is_open() and s_main.run_state.tutorial_active, "Battle tutorial finishes cleanly while keeping Shop tutorial armed")
	_check(s_main.find_child("BgmPlayer", true, false) == null and s_main.find_child("BattleBgmPlayer", true, false) == null, "No per-scene audio players created in gameplay scene")
	s_main._show_enemy_tooltip(s_main._enemy_portrait_btn)
	_check(s_main._battle_tooltip.visible and s_main._battle_tooltip._title_lbl.text == s_main.combat.enemy_def.display_name and s_main._battle_tooltip._rows_vbox.get_child_count() >= 2, "MainPrototype uses ShopTooltip style panel with iconified rows on enemy hover")
	s_main._hide_tooltip()
	_check(not s_main._battle_tooltip.visible, "MainPrototype BattleTooltip hides cleanly")
	_check(absf(AudioServer.get_bus_volume_db(mu_idx) - linear_to_db(0.5)) < 0.05, "Audio Bus settings persist across scene change")

	# --- Validate Bell, Gesture Selection, Gesture Winning, and Character BGM ---
	var gen_bell := AudioStreamGenerator.new()
	var gen_sel_r := AudioStreamGenerator.new()
	var gen_sel_s := AudioStreamGenerator.new()
	var gen_sel_p := AudioStreamGenerator.new()
	var gen_win_r := AudioStreamGenerator.new()
	var gen_win_s := AudioStreamGenerator.new()
	var gen_win_p := AudioStreamGenerator.new()
	var orig_bell: AudioStream = am.config.bell_sfx
	var orig_rock_sel: AudioStream = am.config.rock_audio.select_sfx
	var orig_scis_sel: AudioStream = am.config.scissors_audio.select_sfx
	var orig_pap_sel: AudioStream = am.config.paper_audio.select_sfx
	var orig_rock_win: AudioStream = am.config.rock_audio.win_sfx
	var orig_scis_win: AudioStream = am.config.scissors_audio.win_sfx
	var orig_pap_win: AudioStream = am.config.paper_audio.win_sfx

	am.config.bell_sfx = gen_bell
	am.config.rock_audio.select_sfx = gen_sel_r
	am.config.scissors_audio.select_sfx = gen_sel_s
	am.config.paper_audio.select_sfx = gen_sel_p
	am.config.rock_audio.win_sfx = gen_win_r
	am.config.scissors_audio.win_sfx = gen_win_s
	am.config.paper_audio.win_sfx = gen_win_p
	am.config.ui_click_sfx = gen_click

	# Gesture selection SFX: only when gesture actually changes, not on same gesture or refresh
	am.stop_all_sfx()
	s_main._select_gesture(GameTypes.Gesture.ROCK) # already ROCK
	_check(_count_playing_sfx(am, gen_sel_r) == 0, "Selecting already-active Rock does not replay Selection SFX")
	s_main._select_gesture(GameTypes.Gesture.SCISSORS)
	_check(_count_playing_sfx(am, gen_sel_s) == 1, "Switching to Scissors plays Scissors Selection SFX")
	am.stop_all_sfx()
	await process_frame
	s_main._select_gesture(GameTypes.Gesture.PAPER)
	_check(_count_playing_sfx(am, gen_sel_p) == 1, "Switching to Paper plays Paper Selection SFX")
	am.stop_all_sfx()
	await process_frame
	s_main._select_gesture(GameTypes.Gesture.ROCK)
	_check(_count_playing_sfx(am, gen_sel_r) == 1, "Switching to Rock plays Rock Selection SFX")
	am.stop_all_sfx()
	s_main._refresh_all()
	_check(_count_playing_sfx(am, gen_sel_r) == 0, "_refresh_all does not trigger Gesture Selection SFX")

	# Bell SFX: Space key & Bell button produce 1 sound each, zero click overlap, blocked when paused/invalid
	_check(s_main._bell_btn.focus_mode == Control.FOCUS_NONE, "BellBtn has FOCUS_NONE so Space cannot double-trigger")
	var space_ev := InputEventKey.new()
	space_ev.keycode = KEY_SPACE
	space_ev.pressed = true
	s_main._unhandled_input(space_ev)
	_check(_count_playing_sfx(am, gen_bell) == 1 and _count_playing_sfx(am, gen_click) == 0, "Space triggers exactly 1 Bell SFX without UI click overlap")
	am.stop_all_sfx()
	await process_frame
	if not s_main.combat.battle_over:
		s_main._bell_btn.pressed.emit()
		_check(_count_playing_sfx(am, gen_bell) == 1 and _count_playing_sfx(am, gen_click) == 0, "Bell button click triggers exactly 1 Bell SFX without UI click overlap")
	am.stop_all_sfx()
	s_main._pause_popup.visible = true
	s_main._unhandled_input(space_ev)
	_check(_count_playing_sfx(am, gen_bell) == 0, "Space does not ring Bell while PausePopup is open")
	s_main._pause_popup.visible = false
	s_main.combat.battle_over = true
	s_main._bell_btn.pressed.emit()
	_check(_count_playing_sfx(am, gen_bell) == 0, "Bell button does not ring when battle_over is true")
	s_main.combat.battle_over = false
	s_main._bell_btn.texture_normal = s_main.TEX_BELL_IDLE

	# Gesture Winning SFX: synchronized with outcome, same for player & enemy, silent on Draw
	am.stop_all_sfx()
	s_main._apply_turn_visuals({"damage_to_enemy": 25, "damage_to_player": 0, "boss_event": "", "poisoned": false, "player_gesture": GameTypes.Gesture.ROCK, "enemy_gesture": GameTypes.Gesture.SCISSORS}, GameTypes.Outcome.WIN, "-25", "MENANG!", Color.YELLOW, 0, false)
	_check(_count_playing_sfx(am, gen_win_r) == 1, "Player winning with Rock plays Rock Winning SFX")
	am.stop_all_sfx()
	s_main._apply_turn_visuals({"damage_to_enemy": 0, "damage_to_player": 20, "boss_event": "", "poisoned": false, "player_gesture": GameTypes.Gesture.SCISSORS, "enemy_gesture": GameTypes.Gesture.ROCK}, GameTypes.Outcome.LOSE, "-20", "KALAH!", Color.RED, 0, true)
	_check(_count_playing_sfx(am, gen_win_r) == 1, "Enemy winning with Rock plays the same Rock Winning SFX")
	am.stop_all_sfx()
	s_main._apply_turn_visuals({"damage_to_enemy": 0, "damage_to_player": 20, "boss_event": "", "poisoned": false, "player_gesture": GameTypes.Gesture.PAPER, "enemy_gesture": GameTypes.Gesture.SCISSORS}, GameTypes.Outcome.LOSE, "-20", "KALAH!", Color.RED, 0, true)
	_check(_count_playing_sfx(am, gen_win_s) == 1, "Enemy winning with Scissors plays Scissors Winning SFX")
	am.stop_all_sfx()
	s_main._apply_turn_visuals({"damage_to_enemy": 25, "damage_to_player": 0, "boss_event": "", "poisoned": false, "player_gesture": GameTypes.Gesture.PAPER, "enemy_gesture": GameTypes.Gesture.ROCK}, GameTypes.Outcome.WIN, "-25", "MENANG!", Color.YELLOW, 0, false)
	_check(_count_playing_sfx(am, gen_win_p) == 1, "Player winning with Paper plays Paper Winning SFX")
	am.stop_all_sfx()
	s_main._apply_turn_visuals({"damage_to_enemy": 0, "damage_to_player": 0, "boss_event": "", "poisoned": false, "player_gesture": GameTypes.Gesture.ROCK, "enemy_gesture": GameTypes.Gesture.ROCK}, GameTypes.Outcome.DRAW, "2x", "SERI!", Color.BLUE, 0, false)
	_check(_count_playing_sfx(am, gen_win_r) == 0 and _count_playing_sfx(am, gen_win_s) == 0 and _count_playing_sfx(am, gen_win_p) == 0, "Draw plays no Gesture Winning SFX")

	# Character-specific BGM switching & fallback & Battle <-> Shop continuity
	var gen_bgm_bruiser := AudioStreamGenerator.new()
	var gen_bgm_judge := AudioStreamGenerator.new()
	var bruiser_entry: CharacterAudioEntry = am.config.get_character_entry("bruiser")
	var judge_entry: CharacterAudioEntry = am.config.get_character_entry("judge")
	var orig_bruiser_bgm: AudioStream = bruiser_entry.bgm
	var orig_judge_bgm: AudioStream = judge_entry.bgm
	bruiser_entry.bgm = gen_bgm_bruiser
	judge_entry.bgm = gen_bgm_judge

	am.play_character_bgm("bruiser", 0.0)
	_check(am.get_current_bgm_stream() == gen_bgm_bruiser and am.get_active_bgm_player().playing, "Bruiser plays dedicated Bruiser BGM")
	var active_before_shop: AudioStreamPlayer = am.get_active_bgm_player()
	am.play_shop_bgm(0.0)
	_check(am.get_current_bgm_stream() == gen_bgm_bruiser and am.get_active_bgm_player() == active_before_shop and active_before_shop.playing, "Battle -> Shop keeps active BGM playing without restart when shop_bgm is null")
	am.play_character_bgm("judge", 0.0)
	_check(am.get_current_bgm_stream() == gen_bgm_judge and am.get_active_bgm_player().playing, "Switching character switches to Judge BGM")
	var mag_final_entry: CharacterAudioEntry = am.config.get_character_entry("magician_final_act")
	_check(mag_final_entry != null and mag_final_entry.enemy_id == "magician_final_act" and mag_final_entry.bgm == null, "magician_final_act BGM template starts empty for user assignment")
	var mag_entry: CharacterAudioEntry = am.config.get_character_entry("magician")
	var gen_bgm_mag_p1 := AudioStreamGenerator.new()
	var gen_bgm_mag_p2 := AudioStreamGenerator.new()
	var orig_mag_bgm: AudioStream = mag_entry.bgm
	var orig_mag_final_bgm: AudioStream = mag_final_entry.bgm
	mag_entry.bgm = gen_bgm_mag_p1
	am.play_character_bgm("magician", 0.0)
	_check(am.get_current_bgm_stream() == gen_bgm_mag_p1, "Magician Phase 1 plays magician BGM")
	var mock_phase2_rep := {"damage_to_enemy": 25, "damage_to_player": 0, "boss_event": "", "poisoned": false, "magician_phase2_triggered": true}
	s_main._apply_turn_visuals(mock_phase2_rep, GameTypes.Outcome.WIN, "-25", "Grand Illusion!", Color.PURPLE, 0, false)
	_check(am.get_current_bgm_stream() == gen_bgm_mag_p1, "Magician Phase 2 keeps Phase 1 BGM when magician_final_act.bgm is unassigned")
	mag_final_entry.bgm = gen_bgm_mag_p2
	s_main._apply_turn_visuals(mock_phase2_rep, GameTypes.Outcome.WIN, "-25", "Grand Illusion!", Color.PURPLE, 0, false)
	_check(am.get_current_bgm_stream() == gen_bgm_mag_p2, "Magician Phase 2 switches to magician_final_act BGM once assigned")
	mag_entry.bgm = orig_mag_bgm
	mag_final_entry.bgm = orig_mag_final_bgm

	am.play_character_bgm("nonexistent_fallback_id", 0.0)
	_check(am.get_current_bgm_stream() == am.config.fallback_battle_bgm and am.get_active_bgm_player().playing, "Character without dedicated BGM uses fallback_battle_bgm")

	bruiser_entry.bgm = orig_bruiser_bgm
	judge_entry.bgm = orig_judge_bgm
	am.config.bell_sfx = orig_bell
	am.config.rock_audio.select_sfx = orig_rock_sel
	am.config.scissors_audio.select_sfx = orig_scis_sel
	am.config.paper_audio.select_sfx = orig_pap_sel
	am.config.rock_audio.win_sfx = orig_rock_win
	am.config.scissors_audio.win_sfx = orig_scis_win
	am.config.paper_audio.win_sfx = orig_pap_win
	am.config.ui_click_sfx = orig_click_stream
	am.stop_all_sfx()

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
	var cv := preload("res://scripts/audio/character_voice.gd")
	for eid in ["bruiser", "tailor", "stamper", "mimic", "gambler", "judge"]:
		var edef := GameCatalog.get_enemy(eid)
		for qk in ["intro", "poke", "win", "hurt", "draw"]:
			var qv = edef.quips.get(qk, [])
			_check(qv is Array and qv.size() >= 3, "Enemy %s has 3+ quips for %s" % [eid, qk])
		_check(cv.get_syllable_stream(eid) is AudioStreamWAV, "CharacterVoice generates WAV syllable for %s" % eid)
		_check(float(cv.get_profile(eid)["vol_db"]) >= -4.0, "CharacterVoice volume boosted for %s" % eid)
	_check(float(cv.get_profile("nora")["vol_db"]) >= -3.0 and float(cv.get_profile("magician")["vol_db"]) >= -3.0 and float(cv.get_profile("shopkeeper")["vol_db"]) >= -4.0, "Cutscene and shopkeeper voices boosted above BGM")
	_check(cv.resolve_mood("bruiser", "poke", "Apaan!") == "angry", "Poke resolves to angry mood")
	_check(cv.get_char_delay("bruiser", "angry", "a") > cv.get_char_delay("bruiser", "smug", "a"), "Angry/kesal typing is slower than smug typing")
	_check(cv.get_char_delay("judge", "solemn", "a") > cv.get_char_delay("gambler", "neutral", "a"), "Judge solemn pacing is slower than Gambler fast delivery")
	_check(cv.get_profile("nora")["hz"] > cv.get_profile("magician")["hz"], "Nora voice pitch is higher than Magician voice pitch")
	_check(cv.get_profile("tailor")["hz"] > cv.get_profile("bruiser")["hz"], "Tailor voice pitch is higher than Bruiser voice pitch")
	_check(cv.intonation_pitch("Kenapa?", 0.95) > cv.intonation_pitch("Kenapa?", 0.1), "Question intonation rises toward end of sentence")
	_check(cv.intonation_pitch("Capek...", 0.95) < cv.intonation_pitch("Capek...", 0.1), "Trailing intonation drops toward end of sentence")
	_check(cv.get_profile("judge")["hz"] >= 130.0 and float(cv.get_profile("judge")["vol_db"]) >= 0.0 and cv.get_profile("judge")["shape"] == "judge", "Judge voice uses audible 138Hz resonant harmonics at 0dB")
	cv.finish_bubble(s_main._quip_state, s_main._enemy_quip_lbl)
	_check(not bool(s_main._quip_state.get("active", false)) and s_main._enemy_quip_lbl.visible_characters == -1, "finish_bubble immediately completes active enemy dialog")
	cv.clear_cache()
	_check(s_main._pick_quip("hurt", "") != "", "_pick_quip returns non-empty hurt quip")
	s_main._apply_turn_visuals({"damage_to_enemy": 0, "damage_to_player": 0, "boss_event": "invert", "poisoned": false}, GameTypes.Outcome.DRAW, "2x", "SERI!", Color.BLUE, 0, false)
	_check(s_main._last_boss_law_fx == "invert" and s_main._law_sfx_player.stream == s_main.SFX_LAW_FLIP and s_main._law_sfx_chime.stream == s_main.SFX_LAW_BONG, "Judge invert plays audio cue and triggers law flip FX")
	s_main._apply_turn_visuals({"damage_to_enemy": 0, "damage_to_player": 0, "boss_event": "break_edge", "poisoned": false}, GameTypes.Outcome.DRAW, "2x", "SERI!", Color.BLUE, 0, false)
	s_main._update_law_triangle(false, [GameTypes.Gesture.PAPER, GameTypes.Gesture.SCISSORS])
	_check(s_main._last_boss_law_fx == "break_edge" and s_main._law_sfx_player.stream == s_main.SFX_LAW_BREAK and s_main._broken_edge_icon.visible and s_main._broken_edge_icon.pivot_offset == Vector2(9.0, 64.0) and is_equal_approx(s_main._broken_edge_icon.rotation, 4.18879), "Judge break_edge keeps dial-center pivot_offset and aligns BrokenEdgeIcon to broken edge")
	_check(gs._cursor_point != null and gs._cursor_pinch != null and gs._cursor_grab != null, "GameSettings loaded all 3 hand cursor textures")
	_check(gs._cursor_point.get_size() == Vector2(48, 48) and gs._cursor_pinch.get_size() == Vector2(48, 48) and gs._cursor_grab.get_size() == Vector2(48, 48), "Cursor textures resized to 48x48")
	_check(s_main._bell_btn is TextureButton and s_main._bell_btn.texture_normal == s_main.TEX_BELL_IDLE, "BellBtn renders bell.png TextureButton")
	_check(s_main._bell_btn.texture_click_mask != null and s_main._bell_btn.texture_click_mask.get_bitv(Vector2i(640, 640)) and not s_main._bell_btn.texture_click_mask.get_bitv(Vector2i(10, 10)), "BellBtn alpha click mask hits bell body and ignores empty corner")
	s_main._ring_bell_visual()
	_check(s_main._bell_btn.texture_normal == s_main.TEX_BELL_RANG, "BellBtn swaps to bell_rang.png when rung")
	s_main._enemy_portrait_btn.mouse_entered.emit()
	_check(s_main._battle_tooltip.visible and s_main._battle_tooltip._title_lbl.text == s_main.combat.enemy_def.display_name and s_main._battle_tooltip._rows_vbox.get_child_count() >= 2, "Enemy portrait displays ShopTooltip enemy gimmick card on hover")
	s_main._enemy_portrait_btn.mouse_exited.emit()
	_check(not s_main._battle_tooltip.visible, "Enemy portrait hides ShopTooltip on hover exit")
	_check(s_main.find_child("MetaStatsLabel", true, false) == null, "MetaStatsLabel removed from sidebar footer")
	var game_theme := load("res://assets/ui/game_theme.tres") as Theme
	_check(game_theme != null and game_theme.has_stylebox("panel", "TooltipPanel"), "Custom comic tooltip theme loads cleanly")
	for c in s_main._bag_container.get_children():
		s_main._bag_container.remove_child(c)
		c.free()
	s_main._add_mystery_bag_counter(2)
	var m_pill: Node = s_main._bag_container.find_child("MysteryBagPill", false, false)
	_check(m_pill != null and (m_pill.get_child(0) as Label).text == "? 2x", "MysteryBagPill groups ? and count inside unified purple badge")
	gs.set_keyboard_focus_visible(false)
	s_main._open_pause_popup()
	_check(s_main._resume_btn.find_child("FocusOverlay", false, false) == null and s_main._resume_btn.self_modulate == Color.WHITE and s_main._resume_btn.texture_focused == null, "Pause DialogButton has no rectangular FocusOverlay or yellow tint by default")
	gs.set_keyboard_focus_visible(true)
	_check(s_main._resume_btn.texture_focused == s_main._resume_btn.texture_hover and s_main._resume_btn._label.get_theme_color("font_color") == Color.WHITE, "Keyboard-focused DialogButton uses slanted purple hover texture and white text")
	gs.set_keyboard_focus_visible(false)
	s_main._close_pause_popup()
	s_main._menu_btn.pressed.emit()
	await process_frame
	await process_frame
	var s2 := current_scene
	_check(s2 != null and s2.name == "StartMenu", "Returned to StartMenu from gameplay")
	_check(am.get_active_bgm_player().playing == true, "BGM plays after returning to StartMenu")
	_check(is_equal_approx(s2._music_volume_slider.value, 50.0), "StartMenu sliders retain saved settings after returning from gameplay")

	rs.tutorial_active = true
	rs.tutorial_shop_done = false
	RunState.active_run = rs
	gs.transition_to_scene("res://scenes/shop.tscn")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "ShopScreen", "Transition switches to standalone ShopScreen")
	_check(current_scene._tutorial_overlay.is_open() and current_scene._tutorial_overlay._phase == "steps", "First Shop entry triggers Shop tutorial when enabled")
	for s_i in range(10):
		var s_box: Rect2 = current_scene._tutorial_overlay.get_box_rect()
		var s_hole: Rect2 = current_scene._tutorial_overlay.get_hole_rect()
		_check(s_hole.size.x > 40.0 and s_hole.size.y > 40.0 and not s_box.intersects(s_hole), "Shop tutorial step %d spotlight has zero overlap with dialog box" % (s_i + 1))
		_check(not current_scene._tutorial_overlay._dialogue_lbl.get_parsed_text().contains("[color="), "Shop tutorial step %d BBCode highlights parse cleanly" % (s_i + 1))
		current_scene._tutorial_overlay._handle_advance_input()
	_check(not current_scene._tutorial_overlay.is_open() and current_scene.run_state.tutorial_shop_done, "Shop tutorial completes and marks tutorial_shop_done")
	_check(current_scene.find_child("ShopStatusLabel", true, false) == null and current_scene.find_child("PlayerStatsDock", true, false) != null, "ShopScreen uses icon PlayerStatsDock instead of top status text bar")
	current_scene._on_shop_slot_hover_changed(0, true)
	_check(current_scene._shop_tooltip.visible and current_scene._shop_tooltip._rows_vbox.get_child_count() > 0, "ShopTooltip shows immediately with iconified stat rows on hover")
	current_scene._on_shop_slot_hover_changed(0, false)
	_check(current_scene.find_child("BgmPlayer", true, false) == null and current_scene.find_child("SfxPlayer", true, false) == null, "No per-scene audio players created in ShopScreen")
	var shop_coin_box: TextureRect = current_scene._coins_lbl.get_parent() as TextureRect
	_check(shop_coin_box.texture == UiTheme.TEX_COIN_BOX_NORMAL, "ShopScreen CardCoinBox starts with normal white card")
	current_scene.run_state.coins += 5
	current_scene._refresh_all()
	_check(shop_coin_box.texture == UiTheme.TEX_COIN_BOX_PURPLE and current_scene._coins_lbl.get_theme_color("font_color") == Color.WHITE, "ShopScreen CardCoinBox turns purple with white text on coin gain")
	await create_timer(0.60).timeout
	_check(shop_coin_box.texture == UiTheme.TEX_COIN_BOX_NORMAL and current_scene._coins_lbl.get_theme_color("font_color") == Color.BLACK, "ShopScreen CardCoinBox animates back to normal after coin gain flash")
	current_scene.run_state.advance_after_shop()
	RunState.active_run = current_scene.run_state
	gs.transition_to_scene("res://scenes/main.tscn")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "MainPrototype" and current_scene.run_state.layer == 4, "Transition returns to MainPrototype on next layer")
	# Debug features: Skip Battle through encounters to Shop, and direct Debug jump from StartMenu to Shop
	var dbg_coins_before: int = current_scene.run_state.coins
	var battle_coin_box: TextureRect = current_scene._coins_lbl.get_parent() as TextureRect
	_check(battle_coin_box.texture == UiTheme.TEX_COIN_BOX_NORMAL, "MainPrototype CardCoinBox starts with normal white card")
	gs.debug_skip_battle() # Normal -> Elite (+4 coins)
	_check(current_scene.run_state.encounter_index == 1 and current_scene.run_state.coins == dbg_coins_before + 4 and battle_coin_box.texture == UiTheme.TEX_COIN_BOX_PURPLE, "Debug skip battle awards coins and triggers purple CardCoinBox animation")
	gs.debug_skip_battle() # Elite -> Boss (+6 coins)
	gs.debug_skip_battle() # Boss -> Shop (+10 coins)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "ShopScreen" and current_scene.run_state.coins == dbg_coins_before + 20, "Debug skipping Boss enters ShopScreen with rewards")
	# Test Layer 5 Boss clear -> Ending Cutscene (Scene 7) -> Victory Overlay
	current_scene.run_state.layer = 5
	current_scene.run_state.encounter_index = 2
	RunState.active_run = current_scene.run_state
	gs.transition_to_scene("res://scenes/main.tscn")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "MainPrototype" and current_scene.run_state.layer == 5, "Loaded Layer 5 Boss encounter")
	gs.debug_skip_battle()
	await process_frame
	await process_frame
	var s_end_cut := current_scene
	_check(s_end_cut != null and s_end_cut.name == "IntroCutscene" and s_end_cut.get_mode() == "ending" and s_end_cut.get_current_scene_id() == 7 and s_end_cut.get_step_count() == 3, "Clearing Layer 5 Boss triggers Ending Cutscene (cs_win, 3 lines)")
	var expected_pink := Color("e83e9e")
	var end_safety := 0
	while current_scene == s_end_cut and end_safety < 20:
		s_end_cut.advance()
		await process_frame
		end_safety += 1
	await process_frame
	_check(gs._last_transition_color.is_equal_approx(expected_pink), "Ending Cutscene uses solid pink checkerboard transition into EndScreen")
	_check(current_scene != null and current_scene.name == "EndScreen" and current_scene.get_mode() == "victory" and current_scene._bg_rect.color.is_equal_approx(expected_pink) and current_scene._title_lbl.text == "KAMU MENANG!" and not current_scene._subtitle_lbl.visible and current_scene._magician_box.visible and not current_scene._magician_lbl.text.to_lower().contains("sayang sekali") and current_scene._stats_grid.get_child_count() == 4 and current_scene._endless_btn != null and current_scene._endless_btn.visible and not current_scene._endless_btn.disabled, "Ending Cutscene opens standalone solid-pink Victory EndScreen with clickable Mode Endless button and distinct Magician trivia")
	current_scene._menu_btn.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "StartMenu", "Returned to StartMenu via Victory MenuBtn")
	_check(not current_scene._btn_endless.disabled and RunState.is_endless_unlocked(), "StartMenu BtnEndless lights up and is clickable after normal Victory")
	if FileAccess.file_exists(RunState.HIGH_SCORE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunState.HIGH_SCORE_PATH))
	RunState.endless_just_unlocked = false
	gs.debug_preview_victory()
	await process_frame
	await process_frame
	var dbg_cut := current_scene
	_check(dbg_cut != null and dbg_cut.name == "IntroCutscene" and dbg_cut.get_mode() == "ending" and RunState.is_endless_unlocked(), "Debug Preview Victory launches win cutscene and unlocks Endless")
	var dbg_safety := 0
	while current_scene == dbg_cut and dbg_safety < 20:
		dbg_cut.advance()
		await process_frame
		dbg_safety += 1
	await process_frame
	_check(current_scene != null and current_scene.name == "EndScreen" and current_scene.get_mode() == "victory" and current_scene._unlock_banner.visible and current_scene._endless_btn.visible, "Debug Preview Victory shows Endless unlock banner and Mode Endless button on Victory EndScreen")
	current_scene._endless_btn.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "MainPrototype" and current_scene.run_state.endless_mode and current_scene.run_state.current_endless_battle() == 1, "Clicking Victory EndScreen EndlessBtn launches Endless Mode Battle #1")
	current_scene._menu_btn.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "StartMenu" and not current_scene._btn_endless.disabled, "StartMenu BtnEndless stays enabled and clickable after Debug Preview Victory")
	current_scene._btn_endless.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "MainPrototype" and current_scene.run_state.endless_mode and current_scene.run_state.current_endless_battle() == 1, "Clicking StartMenu BtnEndless launches Endless Mode Battle #1")
	gs.debug_preview_game_over()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "EndScreen" and current_scene.get_mode() == "gameover" and current_scene._bg_rect.color.is_equal_approx(Color("07050a")) and current_scene._title_lbl.text == "GAME OVER" and not current_scene._subtitle_lbl.visible and current_scene._magician_box.visible and current_scene._magician_lbl.text.to_lower().contains("sayang sekali") and current_scene._stats_grid.get_child_count() == 4 and not current_scene._endless_btn.visible, "Debug Preview Game Over opens standalone solid-black EndScreen with clean cards, hidden EndlessBtn, and Game Over Magician trivia")
	current_scene._menu_btn.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "StartMenu", "Returned to StartMenu before direct Debug Shop test")
	gs.debug_go_to_shop()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "ShopScreen" and current_scene.run_state.coins == 30, "Debug Go to Shop from StartMenu opens ShopScreen with $30 test coins")
	_check(current_scene._ring_widgets[0]._header_lbl.text == "JEMPOL" and current_scene._ring_widgets[4]._header_lbl.text == "KELINGKING", "Shop finger slot headers show finger names without numeric prefixes")
	current_scene._show_bell_tooltip()
	_check(current_scene._shop_tooltip.visible and not current_scene._shop_tooltip._thumb_bg.visible and not current_scene._shop_tooltip._rows_vbox.visible, "Shop Bell tooltip uses compact card layout")
	current_scene._hide_tooltip()
	RunState.active_run = null
	if current_scene != null:
		current_scene.queue_free()
	am.stop_bgm(0.0)
	am.stop_all_sfx()
	await process_frame
	await process_frame
	if FileAccess.file_exists(gs.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.config_path))
	gs.config_path = gs.DEFAULT_SETTINGS_PATH
	gs.load_and_apply()
	RunState.clear_save()
	if FileAccess.file_exists(RunState.HIGH_SCORE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunState.HIGH_SCORE_PATH))


func _test_bgm_crossfade() -> void:
	var am: Node = root.get_node_or_null("AudioManager")
	var gs: Node = root.get_node_or_null("GameSettings")
	_check(am != null and am.config != null, "AudioManager and AudioConfig available for crossfade tests")
	if am == null or am.config == null:
		return

	# 1. Verify default Inspector transition parameters on AudioConfig
	_check(is_equal_approx(am.config.default_fade_in_duration, 1.5), "AudioConfig default_fade_in_duration defaults to 1.5s")
	_check(is_equal_approx(am.config.default_fade_out_duration, 1.5), "AudioConfig default_fade_out_duration defaults to 1.5s")
	_check(is_equal_approx(am.config.character_transition_duration, 2.0), "AudioConfig character_transition_duration defaults to 2.0s")
	_check(is_equal_approx(am.config.shop_transition_duration, 1.5), "AudioConfig shop_transition_duration defaults to 1.5s")
	_check(is_equal_approx(am.config.menu_transition_duration, 1.5), "AudioConfig menu_transition_duration defaults to 1.5s")
	_check(am.config.equal_power_crossfade == true, "AudioConfig equal_power_crossfade defaults to true")

	# Snapshot config and volume so user-assigned Inspector settings remain untouched
	var orig_fade_in: float = am.config.default_fade_in_duration
	var orig_fade_out: float = am.config.default_fade_out_duration
	var orig_char_dur: float = am.config.character_transition_duration
	var orig_shop_dur: float = am.config.shop_transition_duration
	var orig_menu_dur: float = am.config.menu_transition_duration
	var orig_eq_power: bool = am.config.equal_power_crossfade
	var orig_shop_bgm: AudioStream = am.config.shop_bgm
	var orig_music_vol: float = gs.get_bus_volume_percent(gs.KEY_MUSIC) if gs != null else 100.0

	var bruiser_entry: CharacterAudioEntry = am.config.get_character_entry("bruiser")
	var judge_entry: CharacterAudioEntry = am.config.get_character_entry("judge")
	var orig_bruiser_bgm: AudioStream = bruiser_entry.bgm if bruiser_entry != null else null
	var orig_judge_bgm: AudioStream = judge_entry.bgm if judge_entry != null else null
	var orig_menu_bgm: AudioStream = am.config.menu_bgm

	# Use real assigned tracks when distinct; synthesize distinct tracks only if unassigned
	var track_menu: AudioStream = orig_menu_bgm if orig_menu_bgm != null else AudioStreamGenerator.new()
	var track_bruiser: AudioStream = orig_bruiser_bgm if (orig_bruiser_bgm != null and orig_bruiser_bgm != track_menu) else AudioStreamGenerator.new()
	var track_judge: AudioStream = orig_judge_bgm if (orig_judge_bgm != null and orig_judge_bgm != track_menu and orig_judge_bgm != track_bruiser) else AudioStreamGenerator.new()
	var track_shop := AudioStreamGenerator.new()

	am.config.menu_bgm = track_menu
	if bruiser_entry != null:
		bruiser_entry.bgm = track_bruiser
	if judge_entry != null:
		judge_entry.bgm = track_judge
	am.config.default_fade_in_duration = 0.36
	am.config.default_fade_out_duration = 0.36
	am.config.character_transition_duration = 0.36
	am.config.shop_transition_duration = 0.36
	am.config.menu_transition_duration = 0.36
	am.config.equal_power_crossfade = true

	am.stop_bgm(0.0)
	await process_frame

	# 2. Initial Main Menu BGM playback & no-restart guard
	am.play_menu_bgm(0.0)
	var p_menu: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_menu.playing and am.get_current_bgm_stream() == track_menu, "Menu BGM starts playing cleanly")
	_check(not am.is_crossfading(), "Direct initial start is not stuck in crossfading state")
	am.play_menu_bgm()
	_check(am.get_active_bgm_player() == p_menu and p_menu.playing and not am.is_crossfading(), "Re-requesting same Menu BGM does not restart or duplicate player")

	# 3. Main Menu -> Battle crossfade overlap & completion (equal-power curve)
	am.play_character_bgm("bruiser")
	var p_bruiser: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_bruiser != p_menu, "Menu -> Battle uses secondary AudioStreamPlayer for crossfade")
	_check(am.is_crossfading(), "Menu -> Battle activates crossfade state")
	_check(p_menu.playing and p_bruiser.playing, "Both outgoing Menu BGM and incoming Bruiser BGM play simultaneously during crossfade")

	await create_timer(0.18).timeout
	_check(am.is_crossfading() and p_menu.playing and p_bruiser.playing, "Mid-crossfade still overlaps both players smoothly")
	var in_lin: float = db_to_linear(p_bruiser.volume_db)
	var out_lin: float = db_to_linear(p_menu.volume_db)
	var target_lin: float = db_to_linear(bruiser_entry.bgm_volume_db if bruiser_entry != null else -8.0)
	_check(in_lin > 0.05 and out_lin > 0.05 and in_lin <= target_lin * 1.05 and out_lin <= target_lin * 1.05, "Mid-crossfade volumes overlap smoothly without sudden jumps")

	await create_timer(0.42).timeout
	_check(not am.is_crossfading(), "Crossfade finishes cleanly after transition duration")
	var expected_bruiser_db: float = bruiser_entry.bgm_volume_db if bruiser_entry != null else -8.0
	_check(p_bruiser.playing and is_equal_approx(p_bruiser.volume_db, expected_bruiser_db), "Incoming Battle BGM settles accurately at target volume")
	_check(not p_menu.playing, "Outgoing Menu BGM stops cleanly after fade-out completes")

	# 4. Battle -> Shop continuity (when shop_bgm is null) & crossfade (when shop_bgm is set)
	am.config.shop_bgm = null
	am.play_shop_bgm()
	_check(am.get_active_bgm_player() == p_bruiser and p_bruiser.playing and not am.is_crossfading(), "Battle -> Shop continues current battle BGM seamlessly when shop_bgm is null")

	am.config.shop_bgm = track_shop
	am.play_shop_bgm()
	var p_shop: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_shop != p_bruiser and am.is_crossfading() and p_shop.playing and p_bruiser.playing, "Battle -> Shop crossfades when shop_bgm is assigned")
	await create_timer(0.50).timeout
	_check(not am.is_crossfading() and p_shop.playing and not p_bruiser.playing, "Battle -> Shop crossfade completes cleanly")

	# Shop -> Battle crossfade back to character BGM
	am.play_character_bgm("bruiser")
	var p_bruiser_2: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_bruiser_2 != p_shop and am.is_crossfading() and p_bruiser_2.playing and p_shop.playing, "Shop -> Battle crossfades back to character BGM smoothly")
	await create_timer(0.45).timeout
	_check(not am.is_crossfading() and p_bruiser_2.playing and not p_shop.playing, "Shop -> Battle crossfade completes cleanly")

	# 5. Opponent switching (Bruiser -> Judge -> returning to Bruiser)
	am.play_character_bgm("judge")
	var p_judge: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_judge != p_bruiser_2 and am.is_crossfading() and p_judge.playing and p_bruiser_2.playing, "Switching Bruiser -> Judge overlaps both character BGMs smoothly")
	await create_timer(0.45).timeout
	_check(not am.is_crossfading() and p_judge.playing and not p_bruiser_2.playing, "Bruiser -> Judge crossfade completes cleanly")

	am.play_character_bgm("bruiser")
	var p_return_bruiser: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_return_bruiser != p_judge and am.is_crossfading() and p_return_bruiser.playing and p_judge.playing, "Returning to previously selected character crossfades smoothly")
	await create_timer(0.45).timeout

	# 6. Rapid switching stress tests: A -> B -> C mid-transition & A -> B -> A resume
	am.play_character_bgm("judge")
	await create_timer(0.10).timeout
	_check(am.is_crossfading(), "Mid-transition confirmed before rapid A -> B -> C switch")
	am.play_menu_bgm()
	var p_rapid_c: AudioStreamPlayer = am.get_active_bgm_player()
	_check(am.get_current_bgm_stream() == track_menu and p_rapid_c.playing, "Rapid A -> B -> C immediately targets C without error")
	await create_timer(0.45).timeout
	_check(not am.is_crossfading() and am.get_active_bgm_player() == p_rapid_c and p_rapid_c.playing, "Rapid A -> B -> C settles with exactly one active BGM player")
	var p_other: AudioStreamPlayer = am._bgm_b if p_rapid_c == am._bgm_a else am._bgm_a
	_check(not p_other.playing, "Inactive BGM player is fully stopped after rapid switch")

	# Rapid A -> B -> A mid-crossfade resumes outgoing still-playing player smoothly
	am.play_character_bgm("bruiser")
	await create_timer(0.12).timeout
	var p_before_reverse: AudioStreamPlayer = am.get_active_bgm_player()
	_check(p_rapid_c.playing and p_before_reverse.playing, "Both players active before reversing A -> B -> A mid-crossfade")
	am.play_menu_bgm()
	_check(am.get_active_bgm_player() == p_rapid_c and p_rapid_c.playing and p_before_reverse.playing, "Rapid A -> B -> A resumes outgoing player A seamlessly while B fades out")
	await create_timer(0.45).timeout
	_check(not am.is_crossfading() and p_rapid_c.playing and not p_before_reverse.playing and is_equal_approx(p_rapid_c.volume_db, am.config.menu_bgm_volume_db), "Rapid A -> B -> A completes with A at full target volume and B stopped")

	# 7. Linear crossfade option check + Music bus volume compatibility during crossfade
	am.config.equal_power_crossfade = false
	if gs != null:
		gs.set_bus_volume_percent(gs.KEY_MUSIC, 50.0)
	am.play_character_bgm("bruiser")
	await create_timer(0.12).timeout
	_check(am.is_crossfading(), "Linear crossfade mode works cleanly")
	if gs != null:
		gs.set_bus_volume_percent(gs.KEY_MUSIC, 0.0)
	await create_timer(0.08).timeout
	_check(am.get_active_bgm_player().playing, "Music bus mute (0%) does not disrupt or freeze active crossfade")
	if gs != null:
		gs.set_bus_volume_percent(gs.KEY_MUSIC, 100.0)
	await create_timer(0.32).timeout
	_check(not am.is_crossfading() and am.get_current_bgm_stream() == track_bruiser, "Linear crossfade completes normally with Music volume changes")

	# 8. Graceful handling of null stream / stop_bgm fade-out
	am.play_bgm(null, -8.0, 0.25, 0.25)
	await create_timer(0.35).timeout
	_check(not am.is_crossfading() and am.get_current_bgm_stream() == null and not am._bgm_a.playing and not am._bgm_b.playing, "play_bgm(null) fades out active BGM cleanly without errors")

	# Restore original AudioConfig & GameSettings values
	am.stop_bgm(0.0)
	am.config.menu_bgm = orig_menu_bgm
	if bruiser_entry != null:
		bruiser_entry.bgm = orig_bruiser_bgm
	if judge_entry != null:
		judge_entry.bgm = orig_judge_bgm
	am.config.shop_bgm = orig_shop_bgm
	am.config.default_fade_in_duration = orig_fade_in
	am.config.default_fade_out_duration = orig_fade_out
	am.config.character_transition_duration = orig_char_dur
	am.config.shop_transition_duration = orig_shop_dur
	am.config.menu_transition_duration = orig_menu_dur
	am.config.equal_power_crossfade = orig_eq_power
	if gs != null:
		gs.set_bus_volume_percent(gs.KEY_MUSIC, orig_music_vol)
	await process_frame


func _count_playing_sfx(am: Node, stream: AudioStream) -> int:
	var count := 0
	for p in am._sfx_pool:
		if p != null and p.playing and p.stream == stream:
			count += 1
	return count


func _test_stabilization_and_endless_upgrades() -> void:
	# 1. Rock activates Index & Middle Knuckle rings once each at 75% effectiveness, ignoring Thumb/Ring/Pinky
	var rs_rock := RunState.new()
	rs_rock.glove_id = "medic" # +5 Rock base + 10 HP heal
	rs_rock.current_life_hp = 40
	rs_rock.equip_ring(GameTypes.Finger.THUMB, "coal") # ignored by Rock
	rs_rock.equip_ring(GameTypes.Finger.INDEX, "coal") # +15 * 0.75 = +11.25
	rs_rock.equip_ring(GameTypes.Finger.MIDDLE, "nail") # +2 * 0.75 = +1.5 add_mult (-> 2.5x)
	rs_rock.equip_ring(GameTypes.Finger.RING, "nail") # ignored by Rock
	var eng_rock := CombatEngine.new(rs_rock, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(1))
	_force_enemy_gesture(eng_rock, GameTypes.Gesture.SCISSORS)
	var rep_rock := eng_rock.resolve_turn(GameTypes.Gesture.ROCK)
	# (15 + 5 + 11.25) * 2.5 = 78.125 -> 78
	_check(rep_rock["ring_triggers"].size() == 2 and rep_rock["damage_to_enemy"] == 78 and rs_rock.current_life_hp == 50, "Rock activates Index+Middle Knuckle slots at 75%% + Medic +5 ATK/+10 HP (dmg=%d)" % rep_rock["damage_to_enemy"])

	# 2. Paper retains 5 triggers (flat/add 1x, mul/econ/scaling 1x)
	var rs_pap := RunState.new()
	rs_pap.glove_id = "bare_hands"
	for f in range(5):
		rs_pap.equip_ring(f, "coal")
	var eng_pap := CombatEngine.new(rs_pap, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(2))
	_force_enemy_gesture(eng_pap, GameTypes.Gesture.ROCK)
	var rep_pap := eng_pap.resolve_turn(GameTypes.Gesture.PAPER)
	# (15 + 5*15) = 90
	_check(rep_pap["ring_triggers"].size() == 5 and rep_pap["damage_to_enemy"] == 90, "Paper retains 5 ring triggers (dmg=%d)" % rep_pap["damage_to_enemy"])

	# 3. Scissors retains 4 triggers for flat/add, but max 2 triggers (1x/slot) for mul/econ/scaling
	var rs_sc := RunState.new()
	rs_sc.equip_ring(GameTypes.Finger.INDEX, "coal") # FLAT -> 2x
	rs_sc.equip_ring(GameTypes.Finger.MIDDLE, "glass") # MUL -> 1x (x1.5)
	var eng_sc := CombatEngine.new(rs_sc, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(3))
	_force_enemy_gesture(eng_sc, GameTypes.Gesture.PAPER)
	var rep_sc := eng_sc.resolve_turn(GameTypes.Gesture.SCISSORS)
	# (15 + 30) * 1.5 = 67.5 -> 68, total triggers = 2 + 1 = 3
	_check(rep_sc["ring_triggers"].size() == 3 and rep_sc["damage_to_enemy"] == 68, "Scissors triggers Flat 2x + Mul 1x per slot (triggers=%d, dmg=%d)" % [rep_sc["ring_triggers"].size(), rep_sc["damage_to_enemy"]])

	# 4. Soft cap diminishing returns (Rock cap 3.0, Paper/Scissors cap 6.0) + untouched Draw/Glove mults
	_check(is_equal_approx(GameTypes.apply_ring_multiplier_soft_cap(2.8, GameTypes.Gesture.ROCK), 2.8), "Rock below x3 soft cap retains full value")
	var rock_capped := GameTypes.apply_ring_multiplier_soft_cap(6.0, GameTypes.Gesture.ROCK)
	_check(rock_capped > 3.0 and rock_capped < 6.0 and is_equal_approx(rock_capped, 4.5), "Rock above x3 soft cap uses diminishing returns (6.0 -> %.2f)" % rock_capped)
	_check(is_equal_approx(GameTypes.apply_ring_multiplier_soft_cap(6.0, GameTypes.Gesture.PAPER), 6.0), "Paper at x6 soft cap retains full value")
	var sc_capped := GameTypes.apply_ring_multiplier_soft_cap(14.0, GameTypes.Gesture.SCISSORS)
	_check(sc_capped > 6.0 and sc_capped < 14.0 and is_equal_approx(sc_capped, 9.0), "Scissors above x6 soft cap uses diminishing returns (14.0 -> %.2f)" % sc_capped)

	# 5. Gold coin gain limited to once per clash (+3 coins max), +1 dmg/coin
	var rs_gold := RunState.new()
	rs_gold.coins = 10
	rs_gold.equip_ring(GameTypes.Finger.THUMB, "gold")
	rs_gold.equip_ring(GameTypes.Finger.INDEX, "mirror")
	rs_gold.equip_ring(GameTypes.Finger.MIDDLE, "gold")
	var eng_gold := CombatEngine.new(rs_gold, "bruiser", 3, GameTypes.EncounterType.NORMAL, [], _make_rng(4))
	_force_enemy_gesture(eng_gold, GameTypes.Gesture.ROCK)
	var rep_gold := eng_gold.resolve_turn(GameTypes.Gesture.PAPER)
	# bare_hands grants +2 coins (10->12); Gold grants +3 ONCE (->15); 3 triggers add +15 each = 45 -> 15 + 45 = 60
	_check(rep_gold["coins_gained"] == 5 and rs_gold.coins == 15 and rep_gold["damage_to_enemy"] == 60, "Gold grants +3 coins max once per clash (+2 bare_hands) and +1 dmg/coin (coins=%d, dmg=%d)" % [rep_gold["coins_gained"], rep_gold["damage_to_enemy"]])

	# 6. Ember source-slot growth limited to once per clash (even with Mirror)
	var rs_emb := RunState.new()
	rs_emb.equip_ring(GameTypes.Finger.INDEX, "ember")
	rs_emb.equip_ring(GameTypes.Finger.MIDDLE, "mirror")
	var eng_emb := CombatEngine.new(rs_emb, "bruiser", 3, GameTypes.EncounterType.NORMAL, [], _make_rng(5))
	_force_enemy_gesture(eng_emb, GameTypes.Gesture.PAPER)
	var rep_emb := eng_emb.resolve_turn(GameTypes.Gesture.SCISSORS)
	# INDEX increments ember 0->5 ONCE, MIDDLE Mirror reads same slot (stays 5): flat = 5+5=10, 15+10=25
	_check(rs_emb.ring_slots[GameTypes.Finger.INDEX]["ember_bonus"] == 5 and rep_emb["damage_to_enemy"] == 25, "Ember increments source slot +5 once per clash with Mirror (ember=%d, dmg=%d)" % [rs_emb.ring_slots[GameTypes.Finger.INDEX]["ember_bonus"], rep_emb["damage_to_enemy"]])

	# 7. Mirror + Glass destruction behavior (copied Glass shatters too; Thumb closed stays intact on Scissors!)
	var rs_glass := RunState.new()
	rs_glass.equip_ring(GameTypes.Finger.THUMB, "glass")
	rs_glass.equip_ring(GameTypes.Finger.INDEX, "mirror")
	rs_glass.equip_ring(GameTypes.Finger.MIDDLE, "mirror")
	var eng_glass := CombatEngine.new(rs_glass, "bruiser", 1, GameTypes.EncounterType.NORMAL, [], _make_rng(6))
	_force_enemy_gesture(eng_glass, GameTypes.Gesture.ROCK)
	var rep_gl := eng_glass.resolve_turn(GameTypes.Gesture.SCISSORS)
	_check(rep_gl["shattered_rings"].has(GameTypes.Finger.INDEX) and rep_gl["shattered_rings"].has(GameTypes.Finger.MIDDLE) and rs_glass.ring_slots[GameTypes.Finger.INDEX] == null and rs_glass.ring_slots[GameTypes.Finger.MIDDLE] == null and rs_glass.ring_slots[GameTypes.Finger.THUMB] != null, "Mirror copies acting as Glass shatter on active slot loss while inactive Thumb Glass stays intact")

	# 8. Needle + Mirror source-finger eligibility
	var rs_nd := RunState.new()
	rs_nd.equip_ring(GameTypes.Finger.THUMB, "needle") # ineligible source!
	rs_nd.equip_ring(GameTypes.Finger.INDEX, "mirror") # copies Thumb -> ineligible -> +0
	var eng_nd1 := CombatEngine.new(rs_nd, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(7))
	_force_enemy_gesture(eng_nd1, GameTypes.Gesture.PAPER)
	var rep_nd1 := eng_nd1.resolve_turn(GameTypes.Gesture.SCISSORS)
	_check(rep_nd1["damage_to_enemy"] == 15, "Mirror on Index copying ineligible Thumb Needle gives +0 (%d)" % rep_nd1["damage_to_enemy"])

	var rs_nd2 := RunState.new()
	rs_nd2.equip_ring(GameTypes.Finger.MIDDLE, "needle") # eligible source!
	rs_nd2.equip_ring(GameTypes.Finger.RING, "mirror") # copies Middle -> eligible on Paper -> +20
	var eng_nd2 := CombatEngine.new(rs_nd2, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(8))
	_force_enemy_gesture(eng_nd2, GameTypes.Gesture.ROCK)
	var rep_nd2 := eng_nd2.resolve_turn(GameTypes.Gesture.PAPER)
	_check(rep_nd2["damage_to_enemy"] == 55, "Mirror on Ring copying eligible Middle Needle gives +20 (15+20+20=%d)" % rep_nd2["damage_to_enemy"])

	# 9. Magnet: 20% chance, max 1 discard per clash even with 5 Magnets on Paper (verified across multiple seeds)
	var rs_mag := RunState.new()
	for f in range(5):
		rs_mag.equip_ring(f, "magnet")
	var saw_discard := false
	for seed_v in range(1, 20):
		var eng_mag := CombatEngine.new(rs_mag, "bruiser", 1, GameTypes.EncounterType.NORMAL, [], _make_rng(seed_v))
		_force_enemy_gesture(eng_mag, GameTypes.Gesture.ROCK)
		var r_m := eng_mag.resolve_turn(GameTypes.Gesture.PAPER)
		var used_cnt := 0
		for card in eng_mag.bag:
			if card["used"]:
				used_cnt += 1
		if r_m["magnet_discarded"]:
			saw_discard = true
			# Note: prepare_next_turn has not used a second card, so used_cnt must be 2 (1 played + 1 discarded)
			_check(used_cnt == 2, "Magnet discards at most 1 card per clash even with 5 Magnets (used=%d)" % used_cnt)
			break
	_check(saw_discard, "Magnet triggered discard verification across RNG seeds")

	# 10. All Glove adjustments + Medic Law Dial reveal UI
	var rs_gloves := RunState.new()
	rs_gloves.glove_id = "boxing" # x2.5 Rock + 5 all base
	var eng_box := CombatEngine.new(rs_gloves, "bruiser", 2, GameTypes.EncounterType.NORMAL, [], _make_rng(10))
	_force_enemy_gesture(eng_box, GameTypes.Gesture.SCISSORS)
	var r_box := eng_box.resolve_turn(GameTypes.Gesture.ROCK)
	_check(r_box["damage_to_enemy"] == 50, "Sarung Tinju Rock = (15+5)*2.5 = 50 (%d)" % r_box["damage_to_enemy"])

	rs_gloves.glove_id = "iron" # +25 Draw store, Rock lose = 50% DR + 10 counter store
	var eng_ir := CombatEngine.new(rs_gloves, "bruiser", 1, GameTypes.EncounterType.NORMAL, [], _make_rng(11))
	_force_enemy_gesture(eng_ir, GameTypes.Gesture.PAPER)
	var r_ir_lose := eng_ir.resolve_turn(GameTypes.Gesture.ROCK)
	_check(r_ir_lose["damage_to_player"] == 13 and r_ir_lose["iron_counter_stored"] == 10 and eng_ir.iron_stored_damage == 10, "Sarung Besi Rock loss deals 50%% damage (13) and stores +10 counter")
	_force_enemy_gesture(eng_ir, GameTypes.Gesture.ROCK)
	eng_ir.resolve_turn(GameTypes.Gesture.ROCK) # Draw adds +25 -> 35 stored
	_check(eng_ir.iron_stored_damage == 35, "Sarung Besi Draw adds +25 -> 35 total stored")

	# 11. Endless Upgrade Intermission (Layers 5, 10, 15, save/load, Normal isolation) & Medic UI check
	var rs_norm := RunState.new()
	rs_norm.endless_mode = false
	rs_norm.layer = 5
	_check(not rs_norm.has_pending_endless_upgrade() and not rs_norm.claim_endless_upgrade_gesture(GameTypes.Gesture.ROCK), "Normal Mode at Layer 5 receives NO Endless upgrade rewards")

	var rs_end := RunState.new()
	rs_end.reset_endless_run()
	rs_end.glove_id = "iron"
	rs_end.equip_ring(GameTypes.Finger.INDEX, "coal")
	rs_end.equip_ring(GameTypes.Finger.MIDDLE, "mirror")
	rs_end.layer = 5
	rs_end.encounter_index = 2
	_check(rs_end.has_pending_endless_upgrade(), "Endless Layer 5 opens pending Upgrade Intermission")
	RunState.active_run = rs_end
	var shop_res := load("res://scenes/shop.tscn") as PackedScene
	var shop_inst = shop_res.instantiate()
	root.add_child(shop_inst)
	await process_frame
	_check(shop_inst._upgrade_popup.visible, "ShopScreen opens Endless Upgrade Intermission automatically at Layer 5")
	_check(not shop_inst._upgrade_glove_btn.disabled and not shop_inst._upgrade_ring_btn.disabled and not shop_inst._upgrade_gesture_btn.disabled, "All 3 Upgrade choices are available")
	# Select Ring Refinement on Coal (Index) and claim
	shop_inst._upgrade_ring_btn.pressed.emit()
	await process_frame
	_check(not shop_inst._upgrade_popup.visible and rs_end.get_ring_refinement(GameTypes.Finger.INDEX) == 1 and not rs_end.has_pending_endless_upgrade(), "Claiming Ring Refinement Lv.1 updates ring and marks Layer 5 claimed")

	# Verify save/load prevents duplicate claim and preserves refinement + mastery + gesture training
	var rs_reloaded := RunState.new()
	var ld := rs_reloaded.load_from_disk()
	_check(ld["ok"] and rs_reloaded.get_ring_refinement(GameTypes.Finger.INDEX) == 1 and not rs_reloaded.has_pending_endless_upgrade(), "Save/load persists Ring Refinement and prevents duplicate Layer 5 claim")
	shop_inst.free()

	# Verify Glove Mastery + Mirror refined copy in combat
	rs_reloaded.layer = 10
	_check(rs_reloaded.has_pending_endless_upgrade(), "Layer 10 triggers second Endless Upgrade Intermission")
	_check(rs_reloaded.claim_endless_upgrade_glove() and rs_reloaded.get_glove_mastery("iron") == 1, "Glove Mastery Lv.I (+10%%) claimed cleanly at Layer 10")
	rs_reloaded.layer = 15
	_check(rs_reloaded.claim_endless_upgrade_gesture(GameTypes.Gesture.ROCK) and rs_reloaded.gesture_base_damage[GameTypes.Gesture.ROCK] == 23, "Layer 15 Gesture Training gives Rock +8 base ATK (15 -> 23)")
	var eng_ref := CombatEngine.new(rs_reloaded, "bruiser", 15, GameTypes.EncounterType.NORMAL, [], _make_rng(12))
	_force_enemy_gesture(eng_ref, GameTypes.Gesture.PAPER)
	var rep_ref := eng_ref.resolve_turn(GameTypes.Gesture.SCISSORS)
	# Coal Index refined Lv.1 (+10%) = 16.5 * 2 = 33; Mirror Middle copies Coal Lv.1 = 33 -> 15 + 66 = 81!
	_check(rep_ref["damage_to_enemy"] == 81, "Refined Coal Lv.1 + Mirror doubles to 81 DMG on Scissors (%d)" % rep_ref["damage_to_enemy"])

	# Medic Law Dial excluded-gesture UI reveal test (never reveals enemy choice)
	var rs_med := RunState.new()
	rs_med.glove_id = "medic"
	RunState.active_run = rs_med
	var main_med = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main_med)
	await process_frame
	var real_g := main_med.combat.bag[main_med.combat.pending_enemy_slot]["gesture"] as GameTypes.Gesture
	var excl: int = int(main_med.displayed_medic_excluded_gesture)
	_check(excl != -1 and excl != int(real_g) and main_med._medic_exclude_badge != null and main_med._medic_exclude_badge.visible, "Medic Law Dial displays excluded-gesture badge (%d != real %d)" % [excl, int(real_g)])
	main_med.free()
	RunState.clear_save()
