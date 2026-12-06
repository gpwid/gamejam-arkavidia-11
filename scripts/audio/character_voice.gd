class_name CharacterVoice
extends RefCounted

## Procedural syllable synthesizer, voice intonation, and per-character/mood dialog text animation.

const SAMPLE_RATE := 22050
const SAMPLE_COUNT := 1024 # ~46 ms crisp syllable blip

const PROFILES := {
	"nora": {"hz": 340.0, "shape": "warm", "jitter": 0.04, "vol_db": -2.5, "char_delay": 0.020, "motion": "bounce"},
	"magician": {"hz": 162.0, "shape": "hollow", "jitter": 0.025, "vol_db": -2.0, "char_delay": 0.032, "motion": "float"},
	"echo": {"hz": 280.0, "shape": "hollow", "jitter": 0.02, "vol_db": -5.0, "char_delay": 0.036, "motion": "droop"},
	"bruiser": {"hz": 126.0, "shape": "grit", "jitter": 0.05, "vol_db": -1.0, "char_delay": 0.017, "motion": "punch"},
	"tailor": {"hz": 415.0, "shape": "reed", "jitter": 0.035, "vol_db": -3.5, "char_delay": 0.025, "motion": "snip"},
	"stamper": {"hz": 208.0, "shape": "flat", "jitter": 0.008, "vol_db": -2.5, "char_delay": 0.026, "motion": "step"},
	"mimic": {"hz": 308.0, "shape": "dual", "jitter": 0.03, "vol_db": -3.0, "char_delay": 0.019, "motion": "wave"},
	"gambler": {"hz": 258.0, "shape": "bright", "jitter": 0.06, "vol_db": -2.0, "char_delay": 0.015, "motion": "bounce"},
	"judge": {"hz": 138.0, "shape": "judge", "jitter": 0.015, "vol_db": 0.0, "char_delay": 0.037, "motion": "solemn"},
	"shopkeeper": {"hz": 238.0, "shape": "hollow", "jitter": 0.02, "vol_db": -3.5, "char_delay": 0.032, "motion": "float"},
}

const MOOD_SPEED_MUL := {
	"angry": 1.62,
	"tired": 1.65,
	"solemn": 1.45,
	"mystery": 1.22,
	"smug": 0.78,
	"panic": 0.74,
	"neutral": 1.0,
}

const MOOD_PITCH_MUL := {
	"angry": 0.93,
	"tired": 0.91,
	"solemn": 0.96,
	"mystery": 0.97,
	"smug": 1.05,
	"panic": 1.09,
	"neutral": 1.0,
}

static var _stream_cache: Dictionary = {}


static func get_profile(voice_id: String) -> Dictionary:
	return PROFILES.get(voice_id, PROFILES["nora"])


static func resolve_mood(voice_id: String, mood_hint: String, text: String = "") -> String:
	var h := mood_hint.to_lower().strip_edges()
	match h:
		"poke", "hurt", "small_hit", "enrage", "angry", "annoyed":
			return "angry"
		"win", "smug", "happy":
			return "smug"
		"panic", "shock":
			return "panic"
		"invert", "break_edge", "law", "solemn":
			return "solemn"
		"tired", "sleepy":
			return "tired"
		"mystery":
			return "mystery"

	var t := text.to_lower()
	if t.contains("?!"):
		return "panic" if voice_id == "nora" else "angry"
	if voice_id == "shopkeeper" and (
		t.contains("kurang") or t.contains("penuh") or t.contains("kosong")
		or t.contains("mentok") or t.contains("kepakai") or t.contains("dulu")
	):
		return "angry"
	if t.begins_with("ugh...") or t.contains("capek..."):
		return "tired"
	if voice_id == "judge":
		return "solemn"
	if voice_id in ["magician", "shopkeeper", "echo"]:
		return "mystery"
	return "neutral"


static func get_char_delay(voice_id: String, mood: String, ch: String) -> float:
	var prof := get_profile(voice_id)
	var base := float(prof.get("char_delay", 0.022)) * float(MOOD_SPEED_MUL.get(mood, 1.0))
	if ch in [".", "!", "?"]:
		return maxf(base * 4.4, 0.11)
	if ch in [",", ";", ":"]:
		return maxf(base * 2.4, 0.055)
	if ch == "—":
		return maxf(base * 4.0, 0.11)
	return base


static func should_play_blip(voice_id: String, mood: String, char_idx: int, ch: String) -> bool:
	if ch.strip_edges() == "":
		return false
	var step := 2 if get_char_delay(voice_id, mood, "a") >= 0.032 else 3
	return (char_idx % step) == 1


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
		var env := (norm / 0.14) if norm < 0.14 else pow(1.0 - (norm - 0.14) / 0.86, 1.45)
		var phase := TAU * hz * t_sec
		var sample := 0.0
		match shape:
			"warm":
				sample = sin(phase) * 0.72 + sin(phase * 2.0) * 0.22 + sin(phase * 0.5) * 0.06
			"hollow":
				sample = sin(phase) * 0.66 + sin(phase * 2.0) * 0.22 + sin(phase * 3.0) * 0.16
			"judge":
				sample = sin(phase) * 0.36 + sin(phase * 2.0) * 0.32 + sin(phase * 3.0) * 0.22 + sin(phase * 4.0) * 0.14
			"grit":
				sample = clampf(sin(phase) * 1.45 + sin(phase * 1.5) * 0.35, -0.95, 0.95) * 0.75
			"reed":
				sample = sin(phase) * 0.60 + sin(phase * 2.0) * 0.28 + sin(phase * 3.0) * 0.12
			"flat":
				sample = clampf((2.0 / PI) * asin(sin(phase)) * 1.2, -0.85, 0.85) * 0.72
			"dual":
				sample = sin(phase) * 0.45 + sin(phase * 1.015) * 0.22 + sin(phase * 2.0) * 0.24 + sin(phase * 3.0) * 0.14
			_:
				sample = sin(phase) * 0.65 + sin(phase * 2.0) * 0.30 + sin(phase * 3.0) * 0.08

		var s16 := int(clampf(sample * env * 0.90, -1.0, 1.0) * 32767.0)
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


static func _ensure_home_transform(ctrl: Control) -> Vector2:
	if ctrl == null:
		return Vector2.ZERO
	if not ctrl.has_meta(&"_cv_home_pos"):
		ctrl.set_meta(&"_cv_home_pos", ctrl.position)
	return ctrl.get_meta(&"_cv_home_pos")


static func _punch_bubble_container(lbl: Control, mood: String) -> void:
	if lbl == null or DisplayServer.get_name() == "headless" or not lbl.is_inside_tree():
		return
	var host := lbl.get_parent() as Control
	if host == null:
		return
	if host.has_meta(&"_cv_host_tw"):
		var prev_tw = host.get_meta(&"_cv_host_tw")
		if prev_tw is Tween and prev_tw.is_valid():
			prev_tw.kill()
	host.pivot_offset = host.size * 0.5
	var s := 1.08 if mood in ["angry", "panic", "solemn"] else 1.05
	host.scale = Vector2(s, s)
	var tw := host.create_tween()
	host.set_meta(&"_cv_host_tw", tw)
	tw.tween_property(host, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func apply_text_motion(ctrl: Control, elapsed: float, voice_id: String, mood: String, is_typing: bool) -> void:
	if ctrl == null or DisplayServer.get_name() == "headless":
		return
	var home := _ensure_home_transform(ctrl)
	ctrl.rotation = 0.0
	if not is_typing:
		ctrl.position = home
		return

	var off := Vector2.ZERO
	var motion: String = mood
	if motion == "neutral":
		motion = String(get_profile(voice_id).get("motion", "bounce"))

	if motion == "angry" or motion == "panic":
		var amp := 1.3 if motion == "panic" else 0.9
		off = Vector2(sin(elapsed * 58.0) * amp, cos(elapsed * 72.0) * (amp * 0.6))

	ctrl.position = home + off


static func start_bubble(state: Dictionary, lbl: Control, text: String, mood_hint: String = "neutral", voice_id: String = "") -> void:
	if lbl == null:
		return
	lbl.set("text", text)
	var home := _ensure_home_transform(lbl)
	lbl.position = home
	lbl.rotation = 0.0
	var resolved_mood := resolve_mood(voice_id, mood_hint, text)
	state["mood"] = resolved_mood
	state["anim_time"] = 0.0
	if DisplayServer.get_name() == "headless" or text.is_empty():
		lbl.set("visible_characters", -1)
		state["active"] = false
		return
	_punch_bubble_container(lbl, resolved_mood)
	var plain := (lbl as RichTextLabel).get_parsed_text() if lbl is RichTextLabel else text
	state["text"] = plain
	state["total"] = plain.length()
	state["shown"] = 0
	state["timer"] = 0.0
	state["active"] = true
	lbl.set("visible_characters", 0)


static func tick_bubble(delta: float, state: Dictionary, lbl: Control, player: AudioStreamPlayer, voice_id: String) -> void:
	if lbl == null:
		return
	var is_active := bool(state.get("active", false))
	var mood := String(state.get("mood", "neutral"))
	if not is_active:
		apply_text_motion(lbl, float(state.get("anim_time", 0.0)), voice_id, mood, false)
		return
	state["anim_time"] = float(state.get("anim_time", 0.0)) + delta
	var total := int(state.get("total", 0))
	var shown := int(state.get("shown", 0))
	var timer := float(state.get("timer", 0.0)) - delta
	var full_text := String(state.get("text", ""))
	while timer <= 0.0 and shown < total:
		shown += 1
		lbl.set("visible_characters", shown)
		var ch := full_text.substr(shown - 1, 1)
		if should_play_blip(voice_id, mood, shown, ch):
			play_syllable(player, voice_id, full_text, float(shown) / float(maxi(total, 1)), 0.0, mood)
		timer += get_char_delay(voice_id, mood, ch)
	state["shown"] = shown
	state["timer"] = timer
	var finished := shown >= total
	if finished:
		lbl.set("visible_characters", -1)
		state["active"] = false
	apply_text_motion(lbl, float(state.get("anim_time", 0.0)), voice_id, mood, not finished)


static func finish_bubble(state: Dictionary, lbl: Control) -> void:
	state["active"] = false
	if lbl == null:
		return
	lbl.set("visible_characters", -1)
	var home := _ensure_home_transform(lbl)
	lbl.position = home
	lbl.rotation = 0.0


static func play_syllable(
	player: AudioStreamPlayer,
	voice_id: String,
	text: String,
	progress: float,
	vol_offset_db: float = 0.0,
	mood: String = "neutral"
) -> void:
	if player == null or DisplayServer.get_name() == "headless":
		return
	var prof := get_profile(voice_id)
	var base_p := intonation_pitch(text, progress) * float(MOOD_PITCH_MUL.get(mood, 1.0))
	var jitter := float(prof.get("jitter", 0.03))
	player.stream = get_syllable_stream(voice_id)
	player.volume_db = float(prof.get("vol_db", -2.5)) + vol_offset_db
	player.pitch_scale = clampf(base_p + randf_range(-jitter, jitter), 0.55, 1.75)
	player.play()
