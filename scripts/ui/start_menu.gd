extends Control

## Start Menu behaviors: pixel-accurate trapezoid click masks, idle motion, save check, and navigation.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const SHOP_SCENE_PATH := "res://scenes/shop.tscn"

@onready var _spiral_ring: TextureRect = %SpiralRing
@onready var _logo: TextureRect = %LogoBareHands
@onready var _btn_continue: TextureButton = %BtnContinue
@onready var _btn_new_game: TextureButton = %BtnNewGame
@onready var _btn_credit: TextureButton = %BtnCredit
@onready var _btn_quit: TextureButton = %BtnQuit
@onready var _btn_settings: TextureButton = %BtnSettings

@onready var _credit_popup: ColorRect = %CreditPopup
@onready var _close_credit_btn: DialogButton = %CloseCreditBtn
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
@onready var _bgm_player: AudioStreamPlayer = %BgmPlayer
@onready var _hover_sfx_player: AudioStreamPlayer = %HoverSFXPlayer
@onready var _click_sfx_player: AudioStreamPlayer = %ClickSFXPlayer

var _time: float = 0.0
var _logo_base_y: float = 0.0
var _last_hover_frame: int = -1
var _last_click_frame: int = -1


func _ready() -> void:
	_logo_base_y = _logo.position.y
	_setup_click_masks()
	_refresh_continue_state()
	_sync_settings_ui()
	_connect_sfx_signals()
	_connect_signals()
	_start_menu_bgm()


func _exit_tree() -> void:
	_stop_menu_bgm()


func _process(delta: float) -> void:
	_time += delta
	var pulse := 1.0 + sin(_time * 2.4) * 0.025
	_spiral_ring.scale = Vector2(pulse, pulse)
	_logo.position.y = _logo_base_y + sin(_time * 1.8) * 3.0


func _unhandled_input(event: InputEvent) -> void:
	var gs := _get_settings()
	if gs != null and gs.has_method("is_transitioning") and gs.is_transitioning():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _quit_dialog.visible:
			_quit_dialog.visible = false
		elif _credit_popup.visible:
			_credit_popup.visible = false
		elif _settings_popup.visible:
			_settings_popup.visible = false


func _setup_click_masks() -> void:
	for btn: TextureButton in [_btn_continue, _btn_new_game, _btn_credit, _btn_quit, _btn_settings]:
		UiTheme.apply_alpha_click_mask(btn)


func _refresh_continue_state() -> void:
	_btn_continue.disabled = not RunState.has_save()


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


func _connect_signals() -> void:
	_btn_continue.pressed.connect(_on_continue_pressed)
	_btn_new_game.pressed.connect(_on_new_game_pressed)
	_btn_credit.pressed.connect(func() -> void: _credit_popup.visible = true)
	_close_credit_btn.pressed.connect(func() -> void: _credit_popup.visible = false)
	_btn_settings.pressed.connect(_on_open_settings)
	_close_settings_btn.pressed.connect(_on_save_and_close_settings)
	_btn_quit.pressed.connect(func() -> void: _quit_dialog.visible = true)
	_quit_yes_btn.pressed.connect(_on_quit_confirmed)
	_quit_no_btn.pressed.connect(func() -> void: _quit_dialog.visible = false)
	_master_volume_slider.value_changed.connect(_on_volume_slider_changed.bind("master_volume", _master_vol_value))
	_music_volume_slider.value_changed.connect(_on_volume_slider_changed.bind("music_volume", _music_vol_value))
	_sfx_volume_slider.value_changed.connect(_on_volume_slider_changed.bind("sfx_volume", _sfx_vol_value))
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	for btn: TextureButton in [_btn_continue, _btn_new_game, _btn_credit, _btn_quit, _btn_settings]:
		btn.mouse_entered.connect(_on_btn_hover.bind(btn, true))
		btn.mouse_exited.connect(_on_btn_hover.bind(btn, false))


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
		if not btn.pressed.is_connected(_play_click_sfx):
			btn.pressed.connect(_play_click_sfx)


func _on_sfx_button_entered(btn: BaseButton) -> void:
	if btn == null or btn.disabled:
		return
	_play_hover_sfx()


func _play_hover_sfx() -> void:
	if _hover_sfx_player == null or _hover_sfx_player.stream == null:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_hover_frame:
		return
	_last_hover_frame = frame
	_hover_sfx_player.play()


func _play_click_sfx() -> void:
	if _click_sfx_player == null or not is_instance_valid(_click_sfx_player) or _click_sfx_player.stream == null:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_click_frame:
		return
	_last_click_frame = frame
	_click_sfx_player.play()


func _detach_click_sfx_for_scene_change() -> void:
	if _click_sfx_player == null or not is_instance_valid(_click_sfx_player):
		return
	if not _click_sfx_player.playing:
		return
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	_click_sfx_player.reparent(tree.root)
	if not _click_sfx_player.finished.is_connected(_click_sfx_player.queue_free):
		_click_sfx_player.finished.connect(_click_sfx_player.queue_free, CONNECT_ONE_SHOT)


func _start_menu_bgm() -> void:
	if _bgm_player == null or _bgm_player.stream == null:
		return
	if _bgm_player.stream is AudioStreamOggVorbis:
		_bgm_player.stream.loop = true
	if not _bgm_player.playing:
		_bgm_player.play()


func _stop_menu_bgm() -> void:
	if _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func _on_continue_pressed() -> void:
	if not RunState.has_save():
		return
	var gs := _get_settings()
	if gs != null and gs.has_method("is_transitioning") and gs.is_transitioning():
		return
	_stop_menu_bgm()
	_detach_click_sfx_for_scene_change()
	RunState.active_run = null
	RunState.pending_load_from_save = true
	var dest := SHOP_SCENE_PATH if RunState.peek_saved_in_shop() else MAIN_SCENE_PATH
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(dest)
	else:
		get_tree().change_scene_to_file(dest)


func _on_new_game_pressed() -> void:
	var gs := _get_settings()
	if gs != null and gs.has_method("is_transitioning") and gs.is_transitioning():
		return
	_stop_menu_bgm()
	_detach_click_sfx_for_scene_change()
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.clear_save()
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(MAIN_SCENE_PATH)
	else:
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_open_settings() -> void:
	_sync_settings_ui()
	_settings_popup.visible = true


func _on_save_and_close_settings() -> void:
	var settings := _get_settings()
	if settings != null:
		settings.save_settings()
	_settings_popup.visible = false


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
	get_tree().quit()
