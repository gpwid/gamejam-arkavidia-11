class_name CharacterVoice
extends RefCounted

## Procedural syllable synthesizer & sentence-intonation engine for per-character voices.

const SAMPLE_RATE := 22050
const SAMPLE_COUNT := 1024 # ~46 ms crisp syllable blip

const PROFILES := {
	"nora": {"hz": 340.0, "shape": "warm", "jitter": 0.04, "vol_db": -12.0},
	"magician": {"hz": 162.0, "shape": "hollow", "jitter": 0.025, "vol_db": -11.0},
	"echo": {"hz": 280.0, "shape": "hollow", "jitter": 0.02, "vol_db": -15.0},
	"bruiser": {"hz": 112.0, "shape": "grit", "jitter": 0.05, "vol_db": -10.5},
	"tailor": {"hz": 415.0, "shape": "reed", "jitter": 0.035, "vol_db": -13.0},
	"stamper": {"hz": 208.0, "shape": "flat", "jitter": 0.008, "vol_db": -12.0},
	"mimic": {"hz": 308.0, "shape": "dual", "jitter": 0.03, "vol_db": -12.0},
	"gambler": {"hz": 258.0, "shape": "bright", "jitter": 0.06, "vol_db": -11.5},
	"judge": {"hz": 96.0, "shape": "dual", "jitter": 0.015, "vol_db": -10.5},
	"shopkeeper": {"hz": 238.0, "shape": "hollow", "jitter": 0.02, "vol_db": -13.5},
}

static var _stream_cache: Dictionary = {}


static func get_profile(voice_id: String) -> Dictionary:
	return PROFILES.get(voice_id, PROFILES["nora"])


static func intonation_pitch(text: String, progress: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	var stripped := text.strip_edges()
	var is_question := stripped.ends_with("?") or stripped.ends_with("?\"") or stripped.ends_with("?![/shake]") or stripped.ends_with("?[/shake]")
	var is_exclaim := stripped.ends_with("!") or stripped.ends_with("![/shake]") or stripped.ends_with("!\"")
	var is_trailing := stripped.ends_with("...") or stripped.ends_with("...\"")

	if is_question and not is_exclaim:
		var rise := smoothstep(0.45, 1.0, t)
		return lerpf(0.95, 1.18, rise)
	if is_question and is_exclaim:
		var surge := smoothstep(0.35, 1.0, t)
		return lerpf(1.02, 1.24, surge)
	if is_exclaim:
		return 1.12 - 0.10 * t + 0.05 * sin(t * PI * 3.0)
	if is_trailing:
		return lerpf(1.02, 0.87, t)
	return 1.0 + 0.05 * sin(t * PI) - 0.06 * maxf(0.0, (t - 0.65) / 0.35)


static func get_syllable_stream(voice_id: String) -> AudioStreamWAV:
	var key := voice_id if PROFILES.has(voice_id) else "nora"
	if _stream_cache.has(key):
		return _stream_cache[key]

	var prof: Dictionary = PROFILES[key]
	var hz := float(prof["hz"])
	var shape := String(prof["shape"])
	var pcm := PackedByteArray()
	pcm.resize(SAMPLE_COUNT * 2)

	for i in range(SAMPLE_COUNT):
		var t_sec := float(i) / float(SAMPLE_RATE)
		var norm := float(i) / float(SAMPLE_COUNT - 1)
		var env := (norm / 0.16) if norm < 0.16 else pow(1.0 - (norm - 0.16) / 0.84, 1.65)
		var phase := TAU * hz * t_sec
		var sample := 0.0
		match shape:
			"warm":
				sample = sin(phase) * 0.72 + sin(phase * 2.0) * 0.22 + sin(phase * 0.5) * 0.06
			"hollow":
				sample = sin(phase) * 0.78 + sin(phase * 3.0) * 0.16
			"grit":
				sample = clampf(sin(phase) * 1.45 + sin(phase * 1.5) * 0.35, -0.95, 0.95) * 0.75
			"reed":
				sample = sin(phase) * 0.60 + sin(phase * 2.0) * 0.28 + sin(phase * 3.0) * 0.12
			"flat":
				sample = clampf((2.0 / PI) * asin(sin(phase)) * 1.2, -0.85, 0.85) * 0.72
			"dual":
				sample = sin(phase) * 0.55 + sin(phase * 1.015) * 0.30 + sin(phase * 1.5) * 0.18
			_:
				sample = sin(phase) * 0.65 + sin(phase * 2.0) * 0.30 + sin(phase * 3.0) * 0.08

		var s16 := int(clampf(sample * env * 0.55, -1.0, 1.0) * 32767.0)
		pcm.encode_s16(i * 2, s16)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	_stream_cache[key] = wav
	return wav


static func clear_cache() -> void:
	_stream_cache.clear()


static func start_bubble(state: Dictionary, lbl: Label, text: String) -> void:
	if lbl == null:
		return
	lbl.text = text
	if DisplayServer.get_name() == "headless" or text.is_empty():
		lbl.visible_characters = -1
		state["active"] = false
		return
	state["text"] = text
	state["total"] = text.length()
	state["shown"] = 0
	state["timer"] = 0.0
	state["active"] = true
	lbl.visible_characters = 0


static func tick_bubble(delta: float, state: Dictionary, lbl: Label, player: AudioStreamPlayer, voice_id: String) -> void:
	if not bool(state.get("active", false)) or lbl == null:
		return
	var total := int(state.get("total", 0))
	var shown := int(state.get("shown", 0))
	var timer := float(state.get("timer", 0.0)) - delta
	var full_text := String(state.get("text", ""))
	while timer <= 0.0 and shown < total:
		shown += 1
		lbl.visible_characters = shown
		var ch := full_text.substr(shown - 1, 1)
		if ch != " " and (shown % 3) == 1:
			play_syllable(player, voice_id, full_text, float(shown) / float(maxi(total, 1)))
		timer += 0.08 if ch in [".", "!", "?"] else (0.045 if ch == "," else 0.019)
	state["shown"] = shown
	state["timer"] = timer
	if shown >= total:
		lbl.visible_characters = -1
		state["active"] = false


static func play_syllable(player: AudioStreamPlayer, voice_id: String, text: String, progress: float, vol_offset_db: float = 0.0) -> void:
	if player == null or DisplayServer.get_name() == "headless":
		return
	var prof := get_profile(voice_id)
	var base_p := intonation_pitch(text, progress)
	var jitter := float(prof.get("jitter", 0.03))
	player.stream = get_syllable_stream(voice_id)
	player.volume_db = float(prof.get("vol_db", -12.0)) + vol_offset_db
	player.pitch_scale = clampf(base_p + randf_range(-jitter, jitter), 0.6, 1.7)
	player.play()
