@tool
class_name CharacterAudioEntry
extends Resource

## Associates a character/enemy ID with its dedicated background music track.

@export var enemy_id: String = ""
@export var display_name: String = ""
@export var bgm: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var bgm_volume_db: float = -8.0
