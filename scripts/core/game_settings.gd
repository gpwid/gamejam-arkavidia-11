extends Node

## Centralized audio & display settings manager persisted via ConfigFile in user://.

const DEFAULT_SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SECTION_DISPLAY := "display"

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"

const KEY_MASTER := "master_volume"
const KEY_MUSIC := "music_volume"
const KEY_SFX := "sfx_volume"
const KEY_FULLSCREEN := "fullscreen_mode"

const AUDIO_BUS_KEYS := {
	KEY_MASTER: BUS_MASTER,
	KEY_MUSIC: BUS_MUSIC,
	KEY_SFX: BUS_SFX,
}

var config_path: String = DEFAULT_SETTINGS_PATH
var volumes: Dictionary = {
	KEY_MASTER: 100.0,
	KEY_MUSIC: 100.0,
	KEY_SFX: 100.0,
}
var fullscreen_mode: bool = false


func _ready() -> void:
	load_and_apply()


func load_and_apply() -> void:
	volumes = {
		KEY_MASTER: 100.0,
		KEY_MUSIC: 100.0,
		KEY_SFX: 100.0,
	}
	fullscreen_mode = false

	var cfg := ConfigFile.new()
	if cfg.load(config_path) == OK:
		for key: String in AUDIO_BUS_KEYS.keys():
			volumes[key] = clampf(float(cfg.get_value(SECTION_AUDIO, key, 100.0)), 0.0, 100.0)
		fullscreen_mode = bool(cfg.get_value(SECTION_DISPLAY, KEY_FULLSCREEN, false))

	apply_all_audio()
	apply_fullscreen()


func save_settings() -> Error:
	var cfg := ConfigFile.new()
	for key: String in AUDIO_BUS_KEYS.keys():
		cfg.set_value(SECTION_AUDIO, key, get_bus_volume_percent(key))
	cfg.set_value(SECTION_DISPLAY, KEY_FULLSCREEN, fullscreen_mode)
	return cfg.save(config_path)


func get_bus_volume_percent(key: String) -> float:
	return clampf(float(volumes.get(key, 100.0)), 0.0, 100.0)


func set_bus_volume_percent(key: String, percent: float) -> void:
	if not AUDIO_BUS_KEYS.has(key):
		return
	var clamped := clampf(percent, 0.0, 100.0)
	volumes[key] = clamped
	_apply_bus_volume(AUDIO_BUS_KEYS[key], clamped)


func apply_all_audio() -> void:
	for key: String in AUDIO_BUS_KEYS.keys():
		_apply_bus_volume(AUDIO_BUS_KEYS[key], get_bus_volume_percent(key))


func set_fullscreen(enabled: bool) -> void:
	fullscreen_mode = enabled
	apply_fullscreen()


func apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_mode else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _apply_bus_volume(bus_name: StringName, percent: float) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	var linear := clampf(percent, 0.0, 100.0) / 100.0
	if linear <= 0.0001:
		AudioServer.set_bus_mute(bus_idx, true)
		AudioServer.set_bus_volume_db(bus_idx, -80.0)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(linear))
