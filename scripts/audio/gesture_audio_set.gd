@tool
class_name GestureAudioSet
extends Resource

## Configurable selection and winning sound effects for a single gesture.

@export var select_sfx: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var select_volume_db: float = -4.0
@export var win_sfx: AudioStream = null
@export_range(-40.0, 6.0, 0.5) var win_volume_db: float = -2.0
