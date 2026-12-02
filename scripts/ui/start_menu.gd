extends Control

## Start Menu behaviors: pixel-accurate trapezoid click masks, idle motion, save check, and navigation.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"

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
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _close_settings_btn: DialogButton = %CloseSettingsBtn
@onready var _quit_dialog: ColorRect = %QuitDialog
@onready var _quit_yes_btn: DialogButton = %QuitYesBtn
@onready var _quit_no_btn: DialogButton = %QuitNoBtn

var _time: float = 0.0
var _logo_base_y: float = 0.0


func _ready() -> void:
	_logo_base_y = _logo.position.y
	_setup_click_masks()
	_refresh_continue_state()
	_sync_settings_ui()
	_connect_signals()


func _process(delta: float) -> void:
	_time += delta
	var pulse := 1.0 + sin(_time * 2.4) * 0.025
	_spiral_ring.scale = Vector2(pulse, pulse)
	_logo.position.y = _logo_base_y + sin(_time * 1.8) * 3.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _quit_dialog.visible:
			_quit_dialog.visible = false
		elif _credit_popup.visible:
			_credit_popup.visible = false
		elif _settings_popup.visible:
			_settings_popup.visible = false


func _setup_click_masks() -> void:
	for btn: TextureButton in [_btn_continue, _btn_new_game, _btn_credit, _btn_quit, _btn_settings]:
		if btn.texture_normal == null:
			continue
		var img: Image = btn.texture_normal.get_image()
		if img == null or img.is_empty():
			continue
		var mask := BitMap.new()
		mask.create_from_image_alpha(img, 0.25)
		btn.texture_click_mask = mask


func _refresh_continue_state() -> void:
	_btn_continue.disabled = not RunState.has_save()


func _sync_settings_ui() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		_volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(bus))
	var mode := DisplayServer.window_get_mode()
	_fullscreen_check.button_pressed = (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if OS.has_feature("web"):
		_btn_quit.visible = false


func _connect_signals() -> void:
	_btn_continue.pressed.connect(_on_continue_pressed)
	_btn_new_game.pressed.connect(_on_new_game_pressed)
	_btn_credit.pressed.connect(func() -> void: _credit_popup.visible = true)
	_close_credit_btn.pressed.connect(func() -> void: _credit_popup.visible = false)
	_btn_settings.pressed.connect(func() -> void: _settings_popup.visible = true)
	_close_settings_btn.pressed.connect(func() -> void: _settings_popup.visible = false)
	_btn_quit.pressed.connect(func() -> void: _quit_dialog.visible = true)
	_quit_yes_btn.pressed.connect(_on_quit_confirmed)
	_quit_no_btn.pressed.connect(func() -> void: _quit_dialog.visible = false)
	_volume_slider.value_changed.connect(_on_volume_changed)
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


func _on_continue_pressed() -> void:
	if not RunState.has_save():
		return
	RunState.pending_load_from_save = true
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_new_game_pressed() -> void:
	RunState.pending_load_from_save = false
	RunState.clear_save()
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _on_volume_changed(val: float) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(val, 0.0001)))
		AudioServer.set_bus_mute(bus, val <= 0.001)


func _on_fullscreen_toggled(enabled: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _on_quit_confirmed() -> void:
	get_tree().quit()
