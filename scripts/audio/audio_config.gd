@tool
class_name AudioConfig
extends Resource

## Central Inspector-editable audio configuration for BARE HANDS.

@export_group("UI Sounds")
@export var ui_hover_sfx: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var ui_hover_volume_db: float = -12.0
@export var ui_click_sfx: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var ui_click_volume_db: float = -4.0
@export var shop_confirm_sfx: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var shop_confirm_volume_db: float = -4.0

@export_group("Bell Sound")
@export var bell_sfx: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var bell_volume_db: float = -2.0

@export_group("Gesture Sounds")
@export var rock_audio: GestureAudioSet = null
@export var scissors_audio: GestureAudioSet = null
@export var paper_audio: GestureAudioSet = null

@export_group("Background Music")
@export var menu_bgm: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var menu_bgm_volume_db: float = -10.0
@export var fallback_battle_bgm: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var fallback_battle_bgm_volume_db: float = -8.0
@export var shop_bgm: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var shop_bgm_volume_db: float = -8.0
@export var character_bgm_list: Array[CharacterAudioEntry] = []

@export_group("BGM Transitions")
@export_range(0.0, 10.0, 0.1) var default_fade_in_duration: float = 1.5
@export_range(0.0, 10.0, 0.1) var default_fade_out_duration: float = 1.5
@export_range(0.0, 10.0, 0.1) var character_transition_duration: float = 2.0
@export_range(0.0, 10.0, 0.1) var shop_transition_duration: float = 1.5
@export_range(0.0, 10.0, 0.1) var menu_transition_duration: float = 1.5
@export var equal_power_crossfade: bool = true


func get_gesture_audio(gesture: GameTypes.Gesture) -> GestureAudioSet:
	match gesture:
		GameTypes.Gesture.ROCK:
			return rock_audio
		GameTypes.Gesture.SCISSORS:
			return scissors_audio
		GameTypes.Gesture.PAPER:
			return paper_audio
	return null


func get_character_entry(enemy_id: String) -> CharacterAudioEntry:
	for entry in character_bgm_list:
		if entry != null and entry.enemy_id == enemy_id:
			return entry
	return null
