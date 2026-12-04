extends Node

## Centralized audio manager handling persistent BGM playback/crossfades and pooled SFX.

const DEFAULT_CONFIG_PATH := "res://resources/audio/audio_config.tres"
const SFX_POOL_SIZE := 8
const META_SKIP_AUTO_CLICK := "skip_auto_click_sfx"

@export var config: AudioConfig = null

var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm_player: AudioStreamPlayer
var _current_bgm_stream: AudioStream = null
var _bgm_fade_in_tween: Tween = null
var _bgm_fade_out_tween: Tween = null
var _bgm_transition_id: int = 0
var _bgm_target_db: Dictionary = {}
var _bgm_gain: Dictionary = {}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next_index: int = 0

var _last_hover_frame: int = -1
var _last_click_frame: int = -1
var _last_bell_frame: int = -1
var _last_select_frame: int = -1


func _ready() -> void:
	if config == null and ResourceLoader.exists(DEFAULT_CONFIG_PATH):
		config = load(DEFAULT_CONFIG_PATH) as AudioConfig

	_init_bgm_players()
	_init_sfx_pool()

	var tree := get_tree()
	if tree != null:
		tree.node_added.connect(_on_node_added)
		_hook_subtree(tree.root)


func _exit_tree() -> void:
	stop_bgm(0.0)
	stop_all_sfx()
	if _bgm_a != null:
		_bgm_a.stream = null
	if _bgm_b != null:
		_bgm_b.stream = null
	for p in _sfx_pool:
		if p != null:
			p.stream = null


func _init_bgm_players() -> void:
	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.name = "BgmPlayerA"
	_bgm_a.bus = &"Music"
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.name = "BgmPlayerB"
	_bgm_b.bus = &"Music"
	add_child(_bgm_b)

	_active_bgm_player = _bgm_a
	_bgm_target_db[_bgm_a] = -10.0
	_bgm_target_db[_bgm_b] = -10.0
	_bgm_gain[_bgm_a] = 0.0
	_bgm_gain[_bgm_b] = 0.0


func _init_sfx_pool() -> void:
	_sfx_pool.clear()
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)


func set_config(new_config: AudioConfig) -> void:
	config = new_config


func mark_skip_auto_click(btn: BaseButton) -> void:
	if btn != null:
		btn.set_meta(META_SKIP_AUTO_CLICK, true)


func play_ui_hover() -> void:
	if config == null or config.ui_hover_sfx == null:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_hover_frame:
		return
	_last_hover_frame = frame
	_play_sfx_stream(config.ui_hover_sfx, config.ui_hover_volume_db, 1.0)


func play_ui_click(pitch: float = 1.0) -> void:
	if config == null or config.ui_click_sfx == null:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_click_frame:
		return
	_last_click_frame = frame
	_play_sfx_stream(config.ui_click_sfx, config.ui_click_volume_db, pitch)


func play_shop_confirm(pitch: float = 1.0) -> void:
	if config == null:
		return
	var stream := config.shop_confirm_sfx if config.shop_confirm_sfx != null else config.ui_click_sfx
	var vol := config.shop_confirm_volume_db if config.shop_confirm_sfx != null else config.ui_click_volume_db
	if stream == null:
		return
	_play_sfx_stream(stream, vol, pitch)


func play_bell(pitch: float = 1.0) -> void:
	if config == null or config.bell_sfx == null:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_bell_frame:
		return
	_last_bell_frame = frame
	_play_sfx_stream(config.bell_sfx, config.bell_volume_db, pitch)


func play_gesture_select(gesture: GameTypes.Gesture) -> void:
	if config == null:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_select_frame:
		return
	_last_select_frame = frame

	var g_set := config.get_gesture_audio(gesture)
	if g_set != null and g_set.select_sfx != null:
		_play_sfx_stream(g_set.select_sfx, g_set.select_volume_db, 1.0)
	elif config.ui_click_sfx != null:
		# Fallback to pitched UI click while dedicated gesture selection assets are unassigned.
		_play_sfx_stream(config.ui_click_sfx, config.ui_click_volume_db, 1.0 + float(int(gesture)) * 0.08)


func play_gesture_win(gesture: GameTypes.Gesture) -> void:
	if config == null:
		return
	var g_set := config.get_gesture_audio(gesture)
	if g_set != null and g_set.win_sfx != null:
		_play_sfx_stream(g_set.win_sfx, g_set.win_volume_db, 1.0)


func play_menu_bgm(fade_seconds: float = -1.0) -> void:
	if config == null:
		return
	var dur := config.menu_transition_duration if fade_seconds < 0.0 else fade_seconds
	play_bgm(config.menu_bgm, config.menu_bgm_volume_db, dur, dur)


func play_character_bgm(enemy_id: String, fade_seconds: float = -1.0) -> void:
	if config == null:
		return
	var dur := config.character_transition_duration if fade_seconds < 0.0 else fade_seconds
	var entry := config.get_character_entry(enemy_id)
	if entry != null and entry.bgm != null:
		play_bgm(entry.bgm, entry.bgm_volume_db, dur, dur)
	else:
		play_bgm(config.fallback_battle_bgm, config.fallback_battle_bgm_volume_db, dur, dur)


func play_shop_bgm(fade_seconds: float = -1.0) -> void:
	if config == null:
		return
	var dur := config.shop_transition_duration if fade_seconds < 0.0 else fade_seconds
	if config.shop_bgm != null:
		play_bgm(config.shop_bgm, config.shop_bgm_volume_db, dur, dur)
	elif _active_bgm_player != null and _active_bgm_player.playing and _current_bgm_stream != null:
		# Keep the active battle/fallback track playing continuously across Battle <-> Shop.
		return
	else:
		play_bgm(config.fallback_battle_bgm, config.fallback_battle_bgm_volume_db, dur, dur)


func play_bgm(
	stream: AudioStream,
	target_volume_db: float = -8.0,
	fade_in_seconds: float = -1.0,
	fade_out_seconds: float = -1.0
) -> void:
	var fade_in := _resolve_fade_in(fade_in_seconds)
	var fade_out := _resolve_fade_out(fade_out_seconds)

	if stream == null:
		stop_bgm(fade_out)
		return

	_ensure_stream_loops(stream)

	if _active_bgm_player != null and _current_bgm_stream == stream and _active_bgm_player.playing:
		var prev_target := float(_bgm_target_db.get(_active_bgm_player, target_volume_db))
		var cur_gain := float(_bgm_gain.get(_active_bgm_player, 1.0))
		if is_equal_approx(prev_target, target_volume_db) and cur_gain >= 0.999:
			return
		_adjust_active_bgm(_active_bgm_player, prev_target, target_volume_db, cur_gain, fade_in)
		return

	_bgm_transition_id += 1
	var my_id := _bgm_transition_id
	_kill_bgm_tweens()

	var old_player := _active_bgm_player
	var new_player := _bgm_b if _active_bgm_player == _bgm_a else _bgm_a
	_active_bgm_player = new_player
	_current_bgm_stream = stream

	var start_gain := 0.0
	if new_player.playing and new_player.stream == stream:
		# Track is still fading out on the secondary player; resume smoothly without restarting.
		start_gain = clampf(float(_bgm_gain.get(new_player, 0.0)), 0.0, 1.0)
	else:
		if new_player.playing:
			new_player.stop()
		new_player.stream = stream
		_apply_player_gain(new_player, 0.0, target_volume_db)
		new_player.play()

	_bgm_target_db[new_player] = target_volume_db
	var effective_in := fade_in * (1.0 - start_gain)
	if effective_in <= 0.001:
		_apply_player_gain(new_player, 1.0, target_volume_db)
	else:
		_bgm_fade_in_tween = create_tween()
		_bgm_fade_in_tween.tween_method(
			func(g: float) -> void:
				_apply_player_gain(new_player, g, target_volume_db),
			start_gain,
			1.0,
			effective_in
		)

	if old_player != null and old_player.playing:
		var old_start_gain := clampf(float(_bgm_gain.get(old_player, 1.0)), 0.0, 1.0)
		var old_target_db := float(_bgm_target_db.get(old_player, -8.0))
		var effective_out := fade_out * old_start_gain
		if effective_out <= 0.001:
			old_player.stop()
			old_player.stream = null
			_bgm_gain[old_player] = 0.0
		else:
			_bgm_fade_out_tween = create_tween()
			_bgm_fade_out_tween.tween_method(
				func(g: float) -> void:
					_apply_player_gain(old_player, g, old_target_db),
				old_start_gain,
				0.0,
				effective_out
			)
			_bgm_fade_out_tween.tween_callback(func() -> void:
				if my_id == _bgm_transition_id and old_player != _active_bgm_player:
					old_player.stop()
					old_player.stream = null
					_bgm_gain[old_player] = 0.0
			)


func stop_bgm(fade_seconds: float = -1.0) -> void:
	var fade_out := _resolve_fade_out(fade_seconds)
	_bgm_transition_id += 1
	var my_id := _bgm_transition_id
	_kill_bgm_tweens()
	_current_bgm_stream = null

	if fade_out <= 0.001:
		for p in [_bgm_a, _bgm_b]:
			if p != null:
				p.stop()
				p.stream = null
				_bgm_gain[p] = 0.0
		return

	var started := false
	_bgm_fade_out_tween = create_tween().set_parallel(true)
	for p in [_bgm_a, _bgm_b]:
		if p != null and p.playing:
			started = true
			var start_g := clampf(float(_bgm_gain.get(p, 1.0)), 0.0, 1.0)
			var p_db := float(_bgm_target_db.get(p, -8.0))
			_bgm_fade_out_tween.tween_method(
				func(g: float) -> void:
					_apply_player_gain(p, g, p_db),
				start_g,
				0.0,
				fade_out * maxf(start_g, 0.05)
			)
	if started:
		_bgm_fade_out_tween.chain().tween_callback(func() -> void:
			if my_id == _bgm_transition_id and _current_bgm_stream == null:
				for p in [_bgm_a, _bgm_b]:
					if p != null:
						p.stop()
						p.stream = null
						_bgm_gain[p] = 0.0
		)


func stop_all_sfx() -> void:
	for p in _sfx_pool:
		if p != null and p.playing:
			p.stop()


func get_active_bgm_player() -> AudioStreamPlayer:
	return _active_bgm_player


func get_current_bgm_stream() -> AudioStream:
	return _current_bgm_stream


func is_crossfading() -> bool:
	var active_count := 0
	for p in [_bgm_a, _bgm_b]:
		if p != null and p.playing:
			active_count += 1
	return active_count > 1


func _resolve_fade_in(override_sec: float) -> float:
	if override_sec >= 0.0:
		return override_sec
	return config.default_fade_in_duration if config != null else 1.5


func _resolve_fade_out(override_sec: float) -> float:
	if override_sec >= 0.0:
		return override_sec
	return config.default_fade_out_duration if config != null else 1.5


func _kill_bgm_tweens() -> void:
	if _bgm_fade_in_tween != null and _bgm_fade_in_tween.is_valid():
		_bgm_fade_in_tween.kill()
	if _bgm_fade_out_tween != null and _bgm_fade_out_tween.is_valid():
		_bgm_fade_out_tween.kill()


func _adjust_active_bgm(
	player: AudioStreamPlayer,
	from_target_db: float,
	to_target_db: float,
	from_gain: float,
	fade_in: float
) -> void:
	if _bgm_fade_in_tween != null and _bgm_fade_in_tween.is_valid():
		_bgm_fade_in_tween.kill()
	_bgm_target_db[player] = to_target_db
	if fade_in <= 0.001:
		_apply_player_gain(player, 1.0, to_target_db)
		return
	var start_lin := db_to_linear(from_target_db) * _curve_gain(from_gain)
	var end_lin := db_to_linear(to_target_db)
	_bgm_fade_in_tween = create_tween()
	_bgm_fade_in_tween.tween_method(
		func(t: float) -> void:
			var g_lin := lerpf(start_lin, end_lin, t)
			_bgm_gain[player] = lerpf(from_gain, 1.0, t)
			player.volume_db = -80.0 if g_lin <= 0.0001 else linear_to_db(g_lin),
		0.0,
		1.0,
		fade_in
	)


func _curve_gain(norm_gain: float) -> float:
	var g := clampf(norm_gain, 0.0, 1.0)
	if config != null and config.equal_power_crossfade:
		return sin(g * PI * 0.5)
	return g


func _apply_player_gain(player: AudioStreamPlayer, norm_gain: float, target_db: float) -> void:
	if player == null:
		return
	var g := clampf(norm_gain, 0.0, 1.0)
	_bgm_gain[player] = g
	var lin := db_to_linear(target_db) * _curve_gain(g)
	player.volume_db = -80.0 if lin <= 0.0001 else linear_to_db(lin)


func _ensure_stream_loops(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


func _play_sfx_stream(stream: AudioStream, volume_db: float, pitch_scale: float) -> void:
	if stream == null or _sfx_pool.is_empty():
		return
	var player := _acquire_sfx_player()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func _acquire_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	var chosen := _sfx_pool[_sfx_next_index % _sfx_pool.size()]
	_sfx_next_index = (_sfx_next_index + 1) % _sfx_pool.size()
	return chosen


func _on_node_added(node: Node) -> void:
	_hook_button(node)


func _hook_subtree(root: Node) -> void:
	if root == null:
		return
	_hook_button(root)
	for child in root.get_children():
		_hook_subtree(child)


func _hook_button(node: Node) -> void:
	if node is BaseButton:
		var btn := node as BaseButton
		var cb := _on_base_button_pressed.bind(btn)
		if not btn.pressed.is_connected(cb):
			btn.pressed.connect(cb)


func _on_base_button_pressed(btn: BaseButton) -> void:
	if btn == null or btn.has_meta(META_SKIP_AUTO_CLICK):
		return
	play_ui_click()
