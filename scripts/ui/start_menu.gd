extends Control

## Start Menu behaviors: pixel-accurate trapezoid click masks, idle motion, save check, and navigation.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const CUTSCENE_SCENE_PATH := "res://scenes/intro_cutscene.tscn"
const SHOP_SCENE_PATH := "res://scenes/shop.tscn"

const FONT_TITLE := preload("res://assets/fonts/DelaGothicOne-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/DaysOne-Regular.ttf")
const CREDIT_SCROLL_SPEED := 42.0
const CREDIT_START_Y := 115.0
const CREDIT_SECTIONS := [
	{
		"title": "GAME DESIGN & DIRECTION",
		"entries": [
			"Gusti Panji Widodo — Lead Game Designer",
			"Zidan Rey Nugraha — Creative Director & Narrative",
		],
	},
	{
		"title": "PROGRAMMING & LOGIC",
		"entries": [
			"Zhidan Iannov Saaba — Core Architecture",
			"Gusti Panji Widodo — Gameplay, Enemy AI",
		],
	},
	{
		"title": "ART & VISUALS (2D)",
		"entries": [
			"Tengku Farah — Lead 2D Artist",
			"Muhammad Nabil Alfathan — 2D Assets & Props",
		],
	},
	{
		"title": "UI/UX DESIGN",
		"entries": [
			"Muhammad Nabil Alfathan — Layout Arena",
			"Zidan Rey Nugraha — UX Flow, Tooltip & Presentasi Visual",
		],
	},
	{
		"title": "SOUND DESIGN & MUSIC",
		"entries": [
			"Zhidan Iannov Saaba — Sound Design & Music",
		],
	},
]
## Tempat menambahkan daftar kredit aset eksternal (musik, SFX, font, dll.) di sini nanti.
const ASSET_CREDITS: Array[String] = []

@onready var _spiral_ring: TextureRect = %SpiralRing
@onready var _char_portrait: TextureRect = %CharPortrait
@onready var _logo: TextureRect = %LogoBareHands
@onready var _btn_continue: TextureButton = %BtnContinue
@onready var _btn_new_game: TextureButton = %BtnNewGame
@onready var _btn_endless: TextureButton = %BtnEndless
@onready var _btn_credit: TextureButton = %BtnCredit
@onready var _btn_quit: TextureButton = %BtnQuit
@onready var _btn_settings: TextureButton = %BtnSettings

@onready var _credit_popup: ColorRect = %CreditPopup
@onready var _credits_clip: Control = %CreditsScrollClip
@onready var _credits_track: VBoxContainer = %CreditsTrack
@onready var _close_credit_btn: TextureButton = %CloseCreditBtn
@onready var _settings_popup: ColorRect = %SettingsPopup
@onready var _master_volume_slider: HSlider = %MasterVolumeSlider
@onready var _master_vol_value: Label = %MasterVolValue
@onready var _music_volume_slider: HSlider = %MusicVolumeSlider
@onready var _music_vol_value: Label = %MusicVolValue
@onready var _sfx_volume_slider: HSlider = %SfxVolumeSlider
@onready var _sfx_vol_value: Label = %SfxVolValue
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _close_settings_btn: DialogButton = %CloseSettingsBtn
@onready var _quit_dialog: ColorRect = %QuitDialog
@onready var _quit_yes_btn: DialogButton = %QuitYesBtn
@onready var _quit_no_btn: DialogButton = %QuitNoBtn

var _time: float = 0.0
var _logo_base_y: float = 0.0
var _char_base_pos: Vector2 = Vector2.ZERO
var _leaving: bool = false
var _closing_settings: bool = false
var _credits_built: bool = false
var _modal_return_focus: Control = null


func _ready() -> void:
	RunState.endless_just_unlocked = false
	_logo_base_y = _logo.position.y
	if _char_portrait != null:
		_char_base_pos = _char_portrait.position
		if DisplayServer.get_name() != "headless":
			_char_portrait.position.x = _char_base_pos.x + 28.0
			_char_portrait.modulate.a = 0.0
			var intro_tw := create_tween().set_parallel(true)
			intro_tw.tween_property(_char_portrait, "position:x", _char_base_pos.x, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			intro_tw.tween_property(_char_portrait, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD)
	_setup_click_masks()
	_setup_focus_visuals()
	_build_credits_content()
	_refresh_continue_state()
	_refresh_endless_state()
	_setup_focus_navigation()
	_sync_settings_ui()
	_connect_sfx_signals()
	_connect_signals()
	var gs := _get_settings()
	if gs != null and gs.has_signal("input_modality_changed"):
		if not gs.input_modality_changed.is_connected(_on_input_modality_changed):
			gs.input_modality_changed.connect(_on_input_modality_changed)
	var audio := _get_audio()
	if audio != null:
		audio.play_menu_bgm()


func _exit_tree() -> void:
	var gs := _get_settings()
	if gs != null and gs.has_signal("input_modality_changed"):
		if gs.input_modality_changed.is_connected(_on_input_modality_changed):
			gs.input_modality_changed.disconnect(_on_input_modality_changed)


func _on_input_modality_changed(_keyboard_active: bool) -> void:
	for btn: TextureButton in _menu_stack_buttons():
		_sync_menu_btn_focus_tint(btn)


func _menu_stack_buttons() -> Array[TextureButton]:
	return [_btn_continue, _btn_new_game, _btn_endless, _btn_credit, _btn_quit, _btn_settings]


func _process(delta: float) -> void:
	_time += delta
	var glow := 0.5 + 0.5 * sin(_time * 2.4)
	var pulse := 1.0 + sin(_time * 2.4) * 0.025
	_spiral_ring.scale = Vector2(pulse, pulse)
	_spiral_ring.modulate = Color(1.0 + glow * 0.08, 0.96 + glow * 0.04, 1.0 + glow * 0.12)
	_logo.position.y = _logo_base_y + sin(_time * 1.8) * 3.0
	if _char_portrait != null and _char_portrait.modulate.a >= 0.99:
		var bob := sin(_time * 2.0 + 0.7) * 4.0
		var tilt := deg_to_rad(sin(_time * 1.15) * 0.75)
		var breath := 1.0 + sin(_time * 2.2 + 0.3) * 0.010
		_char_portrait.position = _char_base_pos + Vector2(0.0, bob)
		_char_portrait.rotation = tilt
		_char_portrait.scale = Vector2(breath, breath)
	if _credit_popup.visible:
		_tick_credits_scroll(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _is_leaving_or_transitioning():
		return
	if _credit_popup.visible and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_nudge_credits_scroll(-44.0)
			_mark_input_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_nudge_credits_scroll(44.0)
			_mark_input_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and not _has_shortcut_modifier(event) and event.keycode == KEY_ESCAPE:
		if _quit_dialog.visible:
			_close_modal(_quit_dialog)
			_mark_input_handled()
		elif _credit_popup.visible:
			_close_modal(_credit_popup)
			_mark_input_handled()
		elif _settings_popup.visible:
			_on_save_and_close_settings()
			_mark_input_handled()


static func _has_shortcut_modifier(event: InputEventKey) -> bool:
	return event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed


func _mark_input_handled() -> void:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _setup_click_masks() -> void:
	for btn: TextureButton in _menu_stack_buttons():
		UiTheme.apply_alpha_click_mask(btn)


func _setup_focus_visuals() -> void:
	for btn: TextureButton in _menu_stack_buttons():
		var art_rect := _compute_button_art_rect(btn)
		UiTheme.attach_focus_ring(btn, 0.0, UiTheme.COL_GOLD, 3.0, art_rect)
		btn.focus_entered.connect(_sync_menu_btn_focus_tint.bind(btn))
		btn.focus_exited.connect(_sync_menu_btn_focus_tint.bind(btn))
	for slider: HSlider in [_master_volume_slider, _music_volume_slider, _sfx_volume_slider]:
		UiTheme.attach_focus_ring(slider, 3.0, UiTheme.COL_GOLD, 2.5)
	UiTheme.attach_focus_ring(_close_credit_btn, 4.0, UiTheme.COL_GOLD, 2.0)
	UiTheme.apply_check_button_focus(_fullscreen_check)


func _compute_button_art_rect(btn: TextureButton) -> Rect2:
	if btn == null or btn.texture_normal == null:
		return Rect2()
	var img := btn.texture_normal.get_image()
	if img == null or img.is_empty():
		return Rect2()
	var used := Rect2(img.get_used_rect())
	var tex_sz := btn.texture_normal.get_size()
	if tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		return Rect2()
	if btn.stretch_mode == TextureButton.STRETCH_SCALE:
		var scale_xy := Vector2(btn.size.x / tex_sz.x, btn.size.y / tex_sz.y)
		return Rect2(used.position * scale_xy, used.size * scale_xy)
	var offset := (btn.size - tex_sz) * 0.5
	return Rect2(used.position + offset, used.size)


func _sync_menu_btn_focus_tint(btn: TextureButton) -> void:
	if btn == null:
		return
	var focus_visual := UiTheme.is_focus_visual_active(btn) and not btn.disabled
	btn.self_modulate = Color(1.06, 0.97, 0.75, 1.0) if focus_visual else Color.WHITE


func _refresh_continue_state() -> void:
	_btn_continue.disabled = not RunState.has_save()
	_btn_continue.mouse_default_cursor_shape = Control.CURSOR_ARROW if _btn_continue.disabled else Control.CURSOR_POINTING_HAND
	_sync_menu_focus_modes()


func _refresh_endless_state() -> void:
	if _btn_endless == null:
		return
	var unlocked := RunState.is_endless_unlocked()
	_btn_endless.disabled = not unlocked
	_btn_endless.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	if unlocked:
		var best_b := RunState.get_endless_best_battle()
		_btn_endless.tooltip_text = "Lawan musuh tanpa batas! Rekor terbaik: Laga #%d" % best_b if best_b > 0 else "Lawan musuh yang terus menguat tanpa batas!"
	else:
		_btn_endless.tooltip_text = "Kalahkan Boss Lapisan 5 di Mode Normal untuk membuka Mode Endless."
	_sync_menu_btn_focus_tint(_btn_endless)
	_sync_menu_focus_modes()


func _sync_settings_ui() -> void:
	var settings := _get_settings()
	if settings != null:
		_set_volume_control(_master_volume_slider, _master_vol_value, settings.get_bus_volume_percent(settings.KEY_MASTER))
		_set_volume_control(_music_volume_slider, _music_vol_value, settings.get_bus_volume_percent(settings.KEY_MUSIC))
		_set_volume_control(_sfx_volume_slider, _sfx_vol_value, settings.get_bus_volume_percent(settings.KEY_SFX))
		_fullscreen_check.set_pressed_no_signal(settings.fullscreen_mode)
	if OS.has_feature("web"):
		_btn_quit.visible = false


func _set_volume_control(slider: HSlider, value_lbl: Label, percent: float) -> void:
	slider.set_value_no_signal(percent)
	value_lbl.text = "%d%%" % int(round(percent))


func _get_settings() -> Node:
	return get_node_or_null("/root/GameSettings")


func _get_audio() -> Node:
	return get_node_or_null("/root/AudioManager")


func _connect_signals() -> void:
	_btn_continue.pressed.connect(_on_continue_pressed)
	_btn_new_game.pressed.connect(_on_new_game_pressed)
	_btn_credit.pressed.connect(_on_open_credit)
	_close_credit_btn.pressed.connect(func() -> void: _close_modal(_credit_popup))
	_btn_settings.pressed.connect(_on_open_settings)
	_btn_endless.pressed.connect(_on_endless_pressed)
	_close_settings_btn.pressed.connect(_on_save_and_close_settings)
	_btn_quit.pressed.connect(_on_open_quit_dialog)
	_quit_yes_btn.pressed.connect(_on_quit_confirmed)
	_quit_no_btn.pressed.connect(func() -> void: _close_modal(_quit_dialog))
	_master_volume_slider.value_changed.connect(_on_volume_slider_changed.bind("master_volume", _master_vol_value))
	_music_volume_slider.value_changed.connect(_on_volume_slider_changed.bind("music_volume", _music_vol_value))
	_sfx_volume_slider.value_changed.connect(_on_volume_slider_changed.bind("sfx_volume", _sfx_vol_value))
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	for btn: TextureButton in _menu_stack_buttons():
		btn.mouse_entered.connect(_on_btn_hover.bind(btn, true))
		btn.mouse_exited.connect(_on_btn_hover.bind(btn, false))
	_close_credit_btn.mouse_entered.connect(_on_btn_hover.bind(_close_credit_btn, true))
	_close_credit_btn.mouse_exited.connect(_on_btn_hover.bind(_close_credit_btn, false))


func _on_btn_hover(btn: TextureButton, entered: bool) -> void:
	if btn.disabled:
		btn.scale = Vector2.ONE
		return
	var target := Vector2(1.03, 1.03) if entered else Vector2.ONE
	var tw := create_tween()
	tw.tween_property(btn, "scale", target, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _menu_sfx_buttons() -> Array[BaseButton]:
	return [
		_btn_continue,
		_btn_new_game,
		_btn_credit,
		_btn_quit,
		_btn_settings,
		_btn_endless,
		_close_credit_btn,
		_fullscreen_check,
		_close_settings_btn,
		_quit_yes_btn,
		_quit_no_btn,
	]


func _connect_sfx_signals() -> void:
	for btn: BaseButton in _menu_sfx_buttons():
		if btn == null:
			continue
		var hover_cb := _on_sfx_button_entered.bind(btn)
		if not btn.mouse_entered.is_connected(hover_cb):
			btn.mouse_entered.connect(hover_cb)


func _on_sfx_button_entered(btn: BaseButton) -> void:
	if btn == null or btn.disabled:
		return
	var audio := _get_audio()
	if audio != null:
		audio.play_ui_hover()


func _on_continue_pressed() -> void:
	if not RunState.has_save() or _is_leaving_or_transitioning():
		return
	_begin_scene_exit()
	RunState.active_run = null
	RunState.pending_endless_start = false
	RunState.pending_load_from_save = true
	RunState.tutorial_prompt_pending = false
	var dest := SHOP_SCENE_PATH if RunState.peek_saved_in_shop() else MAIN_SCENE_PATH
	var gs := _get_settings()
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(dest)
	else:
		get_tree().change_scene_to_file(dest)


func _on_new_game_pressed() -> void:
	if _is_leaving_or_transitioning():
		return
	_begin_scene_exit()
	RunState.active_run = null
	RunState.pending_endless_start = false
	RunState.pending_load_from_save = false
	RunState.cutscene_mode = "intro"
	RunState.end_screen_mode = "victory"
	RunState.end_enemy_name = ""
	RunState.tutorial_prompt_pending = false
	RunState.clear_save()
	var gs := _get_settings()
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(CUTSCENE_SCENE_PATH)
	else:
		get_tree().change_scene_to_file(CUTSCENE_SCENE_PATH)


func _on_endless_pressed() -> void:
	if _btn_endless == null or _btn_endless.disabled or not RunState.is_endless_unlocked() or _is_leaving_or_transitioning():
		return
	_begin_scene_exit()
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = true
	RunState.cutscene_mode = "intro"
	RunState.end_screen_mode = "victory"
	RunState.end_enemy_name = ""
	RunState.tutorial_prompt_pending = false
	RunState.clear_save()
	var gs := _get_settings()
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(MAIN_SCENE_PATH)
	else:
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_open_credit() -> void:
	if _is_modal_open() or _is_leaving_or_transitioning():
		return
	_build_credits_content()
	_reset_credits_scroll()
	_open_modal(_credit_popup, _close_credit_btn, _btn_credit)


func _build_credits_content() -> void:
	if _credits_built or _credits_track == null:
		return
	_credits_built = true
	for sec in CREDIT_SECTIONS:
		_add_credit_section(String(sec["title"]), sec["entries"])
	if not ASSET_CREDITS.is_empty():
		_add_credit_section("ASSET CREDITS", ASSET_CREDITS)
	var footer_spacer := Control.new()
	footer_spacer.custom_minimum_size = Vector2(0.0, 14.0)
	footer_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_track.add_child(footer_spacer)
	var jam_lbl := Label.new()
	jam_lbl.text = "BARE HANDS — Gamevidia Arkavidia 11.0\nTema: BACK to BASICS\n\n100% Bebas Generative AI.\nSeluruh aset visual, UI, audio, dan kode dibuat oleh tim."
	jam_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jam_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	jam_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jam_lbl.add_theme_font_override("font", FONT_BODY)
	jam_lbl.add_theme_font_size_override("font_size", 15)
	jam_lbl.add_theme_color_override("font_color", Color(0.90, 0.85, 0.96))
	jam_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	jam_lbl.add_theme_constant_override("outline_size", 2)
	_credits_track.add_child(jam_lbl)


func _add_credit_section(heading: String, entries: Array) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	var h_lbl := Label.new()
	h_lbl.text = heading
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_lbl.add_theme_font_override("font", FONT_TITLE)
	h_lbl.add_theme_font_size_override("font_size", 19)
	h_lbl.add_theme_color_override("font_color", Color.WHITE)
	h_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	h_lbl.add_theme_constant_override("outline_size", 3)
	box.add_child(h_lbl)
	for entry in entries:
		var line := Label.new()
		line.text = String(entry)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_font_override("font", FONT_BODY)
		line.add_theme_font_size_override("font_size", 16)
		line.add_theme_color_override("font_color", Color(0.93, 0.91, 0.97))
		line.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
		line.add_theme_constant_override("outline_size", 2)
		box.add_child(line)
	_credits_track.add_child(box)


func _reset_credits_scroll() -> void:
	if _credits_track != null:
		_credits_track.position.y = CREDIT_START_Y


func _tick_credits_scroll(delta: float) -> void:
	if _credits_track == null or _credits_clip == null:
		return
	var mult := 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		mult = 3.0
	elif Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		mult = -2.5
	_credits_track.position.y -= CREDIT_SCROLL_SPEED * mult * delta
	var track_h := maxf(_credits_track.get_combined_minimum_size().y, _credits_track.size.y)
	var clip_h := _credits_clip.size.y if _credits_clip.size.y > 0.0 else 652.0
	if _credits_track.position.y + track_h < -24.0:
		_credits_track.position.y = clip_h + 24.0
	elif _credits_track.position.y > clip_h + 40.0 and mult < 0.0:
		_credits_track.position.y = clip_h + 40.0


func _nudge_credits_scroll(dy: float) -> void:
	if _credits_track == null or _credits_clip == null:
		return
	var track_h := maxf(_credits_track.get_combined_minimum_size().y, _credits_track.size.y)
	var clip_h := _credits_clip.size.y if _credits_clip.size.y > 0.0 else 652.0
	_credits_track.position.y = clampf(_credits_track.position.y + dy, -track_h - 20.0, clip_h + 24.0)


func _on_open_settings() -> void:
	if _is_modal_open() or _is_leaving_or_transitioning():
		return
	_sync_settings_ui()
	_open_modal(_settings_popup, _master_volume_slider, _btn_settings)


func _on_save_and_close_settings() -> void:
	if not _settings_popup.visible or _closing_settings or _is_leaving_or_transitioning():
		return
	_closing_settings = true
	var settings := _get_settings()
	if settings != null:
		settings.save_settings()
	_close_modal(_settings_popup)
	_closing_settings = false


func _on_open_quit_dialog() -> void:
	if _is_modal_open() or _is_leaving_or_transitioning():
		return
	_open_modal(_quit_dialog, _quit_no_btn, _btn_quit)


func _is_modal_open() -> bool:
	return _credit_popup.visible or _settings_popup.visible or _quit_dialog.visible


func _sync_menu_focus_modes() -> void:
	var allow := not _is_modal_open() and not _leaving
	_btn_continue.focus_mode = Control.FOCUS_ALL if (allow and not _btn_continue.disabled) else Control.FOCUS_NONE
	_btn_endless.focus_mode = Control.FOCUS_ALL if (allow and not _btn_endless.disabled) else Control.FOCUS_NONE
	for btn: TextureButton in [_btn_new_game, _btn_credit, _btn_quit, _btn_settings]:
		btn.focus_mode = Control.FOCUS_ALL if allow else Control.FOCUS_NONE
	_setup_menu_focus_neighbors()


func _setup_focus_navigation() -> void:
	_setup_menu_focus_neighbors()
	_close_credit_btn.focus_next = _close_credit_btn.get_path()
	_close_credit_btn.focus_previous = _close_credit_btn.get_path()

	var settings_ring: Array[Control] = [
		_master_volume_slider,
		_music_volume_slider,
		_sfx_volume_slider,
		_fullscreen_check,
		_close_settings_btn,
	]
	_wire_vertical_focus_ring(settings_ring)

	var quit_ring: Array[Control] = [_quit_yes_btn, _quit_no_btn]
	_wire_vertical_focus_ring(quit_ring)


func _setup_menu_focus_neighbors() -> void:
	var top_btn: Control = _btn_new_game if _btn_continue.disabled else _btn_continue
	var continue_path := _btn_continue.get_path()
	var new_game_path := _btn_new_game.get_path()
	var credit_path := _btn_credit.get_path()
	var quit_path := _btn_quit.get_path()
	var settings_path := _btn_settings.get_path()
	var top_path := top_btn.get_path()

	var endless_enabled := _btn_endless != null and not _btn_endless.disabled
	var endless_path := _btn_endless.get_path() if endless_enabled else NodePath()

	_btn_continue.focus_neighbor_top = settings_path
	_btn_continue.focus_neighbor_bottom = new_game_path
	_btn_continue.focus_previous = settings_path
	_btn_continue.focus_next = new_game_path

	_btn_new_game.focus_neighbor_top = settings_path if _btn_continue.disabled else continue_path
	_btn_new_game.focus_neighbor_bottom = endless_path if endless_enabled else credit_path
	_btn_new_game.focus_previous = settings_path if _btn_continue.disabled else continue_path
	_btn_new_game.focus_next = endless_path if endless_enabled else credit_path

	if endless_enabled:
		_btn_endless.focus_neighbor_top = new_game_path
		_btn_endless.focus_neighbor_bottom = credit_path
		_btn_endless.focus_previous = new_game_path
		_btn_endless.focus_next = credit_path

	_btn_credit.focus_neighbor_top = endless_path if endless_enabled else new_game_path
	_btn_credit.focus_neighbor_bottom = quit_path
	_btn_credit.focus_neighbor_right = settings_path
	_btn_credit.focus_previous = endless_path if endless_enabled else new_game_path
	_btn_credit.focus_next = quit_path

	_btn_quit.focus_neighbor_top = credit_path
	_btn_quit.focus_neighbor_left = credit_path
	_btn_quit.focus_neighbor_right = settings_path
	_btn_quit.focus_neighbor_bottom = top_path
	_btn_quit.focus_previous = credit_path
	_btn_quit.focus_next = settings_path

	_btn_settings.focus_neighbor_top = credit_path
	_btn_settings.focus_neighbor_left = quit_path
	_btn_settings.focus_neighbor_bottom = top_path
	_btn_settings.focus_previous = quit_path
	_btn_settings.focus_next = top_path


func _wire_vertical_focus_ring(controls: Array[Control]) -> void:
	var count := controls.size()
	for i in range(count):
		var cur := controls[i]
		var prev := controls[(i - 1 + count) % count]
		var nxt := controls[(i + 1) % count]
		cur.focus_neighbor_top = prev.get_path()
		cur.focus_neighbor_bottom = nxt.get_path()
		cur.focus_previous = prev.get_path()
		cur.focus_next = nxt.get_path()


func _open_modal(modal: Control, initial_focus: Control, fallback_return: Control = null) -> void:
	if is_inside_tree():
		var vp := get_viewport()
		var cur_focus := vp.gui_get_focus_owner() if vp != null else null
		_modal_return_focus = cur_focus if (cur_focus != null and is_instance_valid(cur_focus)) else fallback_return
	else:
		_modal_return_focus = fallback_return
	modal.visible = true
	_sync_menu_focus_modes()
	if is_inside_tree() and initial_focus != null and initial_focus.is_visible_in_tree():
		initial_focus.grab_focus()


func _close_modal(modal: Control) -> void:
	modal.visible = false
	_sync_menu_focus_modes()
	if not is_inside_tree():
		_modal_return_focus = null
		return
	var target := _modal_return_focus
	_modal_return_focus = null
	if (
		target != null
		and is_instance_valid(target)
		and target.is_visible_in_tree()
		and target.focus_mode != Control.FOCUS_NONE
		and not (target is BaseButton and target.disabled)
	):
		target.grab_focus()
	else:
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()


func _on_volume_slider_changed(val: float, key: String, value_lbl: Label) -> void:
	var settings := _get_settings()
	if settings != null:
		settings.set_bus_volume_percent(key, val)
	if value_lbl != null:
		value_lbl.text = "%d%%" % int(round(val))


func _on_fullscreen_toggled(enabled: bool) -> void:
	var settings := _get_settings()
	if settings != null:
		settings.set_fullscreen(enabled)


func _on_quit_confirmed() -> void:
	if _is_leaving_or_transitioning():
		return
	_leaving = true
	get_tree().quit()


func _is_leaving_or_transitioning() -> bool:
	if _leaving:
		return true
	var gs := _get_settings()
	return gs != null and gs.has_method("is_transitioning") and gs.is_transitioning()


func _begin_scene_exit() -> void:
	_leaving = true
	_modal_return_focus = null
	_credit_popup.visible = false
	_settings_popup.visible = false
	_quit_dialog.visible = false
	_sync_menu_focus_modes()
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()
