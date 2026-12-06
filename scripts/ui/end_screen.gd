class_name EndScreen
extends Control

## Standalone comic Victory (solid pink) & Game Over (solid black) results screen.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const START_MENU_SCENE_PATH := "res://scenes/start_menu.tscn"

const FONT_TITLE := preload("res://assets/fonts/DelaGothicOne-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/DaysOne-Regular.ttf")
const CharacterVoiceUtil := preload("res://scripts/audio/character_voice.gd")
const ShopTooltipUtil := preload("res://scripts/ui/shop_tooltip.gd")

const COL_BG_VICTORY := Color("e83e9e")
const COL_BG_GAMEOVER := Color("07050a")

@onready var _bg_rect: ColorRect = %EndBgRect
@onready var _spiral_wm: TextureRect = %SpiralWatermark
@onready var _content_vbox: VBoxContainer = %ContentVBox
@onready var _title_lbl: Label = %EndTitleLabel
@onready var _subtitle_lbl: Label = %EndSubtitleLabel
@onready var _stats_grid: GridContainer = %EndStatsGrid
@onready var _retry_btn: DialogButton = %RetryBtn
@onready var _endless_btn: DialogButton = %EndlessBtn
@onready var _menu_btn: DialogButton = %MenuBtn
@onready var _magician_box: Control = %MagicianBox
@onready var _magician_lbl: Label = %MagicianText
@onready var _unlock_banner: PanelContainer = %UnlockBanner

var run_state: RunState = RunState.new()
var _mode: String = "victory"
var _leaving: bool = false
var _voice_player: AudioStreamPlayer
var _quip_state: Dictionary = {}


func _ready() -> void:
	_mode = "gameover" if RunState.end_screen_mode == "gameover" else "victory"
	if RunState.active_run != null:
		run_state = RunState.active_run
		RunState.active_run = null

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "EndVoice"
	_voice_player.bus = &"SFX"
	add_child(_voice_player)

	_retry_btn.pressed.connect(_on_retry_pressed)
	_endless_btn.pressed.connect(_on_endless_pressed)
	_menu_btn.pressed.connect(_on_menu_pressed)
	_render_screen()
	_setup_focus_navigation()


func _process(delta: float) -> void:
	if _leaving or _magician_box == null or not _magician_box.visible:
		return
	CharacterVoiceUtil.tick_bubble(delta, _quip_state, _magician_lbl, _voice_player, "magician")


func _render_screen() -> void:
	var is_win := (_mode == "victory")
	var score := run_state.compute_score()
	var high_score := run_state.record_high_score()

	_bg_rect.color = COL_BG_VICTORY if is_win else COL_BG_GAMEOVER
	_spiral_wm.modulate = Color(1.0, 0.78, 0.94, 0.18) if is_win else Color(0.55, 0.16, 0.78, 0.14)
	_content_vbox.offset_top = 24.0
	_content_vbox.offset_bottom = 504.0
	_subtitle_lbl.visible = false
	_magician_box.visible = true

	if is_win:
		if not RunState.is_endless_unlocked():
			RunState.unlock_endless()
		var first_unlock := RunState.consume_endless_just_unlocked()
		run_state.endless_unlocked = RunState.is_endless_unlocked()
		_endless_btn.visible = true
		_endless_btn.disabled = false
		_title_lbl.text = "KAMU MENANG!"
		_title_lbl.add_theme_color_override("font_color", Color.WHITE)
		_retry_btn.label_text = "Main Lagi"
		var win_msg := _pick_victory_quip(score, high_score)
		CharacterVoiceUtil.start_bubble(_quip_state, _magician_lbl, win_msg, "smug", "magician")
		if _unlock_banner != null:
			_unlock_banner.visible = first_unlock
			if first_unlock and DisplayServer.get_name() != "headless":
				_unlock_banner.pivot_offset = _unlock_banner.size * 0.5
				_unlock_banner.scale = Vector2(0.86, 0.86)
				_unlock_banner.modulate.a = 0.0
				var btw := create_tween().set_parallel(true)
				btw.tween_property(_unlock_banner, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				btw.tween_property(_unlock_banner, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD)
	else:
		_endless_btn.visible = false
		if _unlock_banner != null:
			_unlock_banner.visible = false
		if run_state.endless_mode:
			run_state.record_endless_best()
		RunState.clear_save()
		_title_lbl.text = "GAME OVER"
		_title_lbl.add_theme_color_override("font_color", Color("ff4764"))
		_retry_btn.label_text = "Coba Lagi"
		var lose_msg := _pick_gameover_quip()
		CharacterVoiceUtil.start_bubble(_quip_state, _magician_lbl, lose_msg, "mystery", "magician")

	_populate_stats(is_win, score, high_score)
	if is_inside_tree():
		_retry_btn.grab_focus()


func _ring_count() -> int:
	var cnt := 0
	for slot in run_state.ring_slots:
		if slot != null:
			cnt += 1
	return cnt


func _pick_victory_quip(score: int, high_score: int) -> String:
	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var glove_name := g_def.display_name if g_def != null else "Tangan Kosong"
	var rings := _ring_count()
	var pool: Array[String] = [
		"Nona ngelewatin %d laga dengan %d ronde menang. Ambil uangnya buat ongkos pulang." % [run_state.battles_won, run_state.rounds_won],
		"Total %d damage Nona keluarin sampai tembus ke sini. Lumayan galak juga buat yang awalnya ngantuk di stasiun." % run_state.total_damage_dealt,
	]
	if score >= high_score and score > 0:
		pool.append("Tebakanku meleset. Modal %s dan %d cincin aja, Nona masih sempet bikin rekor baru." % [glove_name, rings])
	if run_state.lives >= GameTypes.MAX_LIVES:
		pool.append("Nyawa masih utuh tiga semua sampai ujung. Lain kali aku perlu nyari lawan yang lebih keras buat Nona.")
	elif run_state.lives == 1:
		pool.append("Nyawa tinggal satu biji pun masih lolos pulang. Hoki tangan Nona malam ini kebangetan.")
	else:
		pool.append("Masih nyisa %d nyawa setelah %d laga. Penumpang lain di stasiun pasti bingung lihat dompetmu mendadak penuh." % [run_state.lives, run_state.battles_won])
	return pool[randi_range(0, pool.size() - 1)]


func _pick_gameover_quip() -> String:
	var enemy_name := RunState.end_enemy_name if RunState.end_enemy_name != "" else "lawanmu"
	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var glove_name := g_def.display_name if g_def != null else "Tangan Kosong"
	var rings := _ring_count()
	var pool: Array[String] = []
	if run_state.endless_mode:
		pool = [
			"Sayang sekali, Nona. %s memutus langkahmu di Endless Laga #%d." % [enemy_name, run_state.current_endless_battle()],
			"Sayang sekali! Bertahan sampai Endless Laga #%d dengan %d total damage itu udah gila sih." % [run_state.current_endless_battle(), run_state.total_damage_dealt],
		]
	else:
		pool = [
			"Sayang sekali, Nona. %s ternyata masih terlalu alot buat %d ronde menangmu tadi." % [enemy_name, run_state.rounds_won],
			"Sayang sekali, padahal Nona udah nyetak %d damage selama %d laga. Istirahat sebentar dulu." % [run_state.total_damage_dealt, run_state.battles_won],
		]
	if rings == 0:
		pool.append("Sayang sekali. Nona nekat hadapin %s tanpa sebiji cincin pun di jari, ya jelas tumbang." % enemy_name)
	else:
		pool.append("Yah, sayang sekali. %s sama %d cincin di tanganmu belum cukup nahan %s malam ini." % [glove_name, rings, enemy_name])
	if run_state.coins >= 15:
		pool.append("Sayang sekali, uang $ %d masih nganggur di saku tapi keburu kalah duluan. Lain kali belanjain di toko ya." % run_state.coins)
	else:
		pool.append("Sayang sekali, Nona. Kurang beruntung malam ini, baru menang %d ronde udah habis duluan." % run_state.rounds_won)
	return pool[randi_range(0, pool.size() - 1)]


func _populate_stats(is_win: bool, score: int, high_score: int) -> void:
	for ch in _stats_grid.get_children():
		ch.queue_free()

	var stage_label := "ENDLESS #%d" % run_state.current_endless_battle() if run_state.endless_mode else ("LAPISAN %d / 5" % mini(run_state.layer, 5))
	var is_new_best := score >= high_score and score > 0
	var items := [
		{"icon": "mult", "title": "SKOR: %d" % score, "badge": Color("d4238c") if is_win else Color("8c14d8"), "highlight": false},
		{"icon": "atk", "title": "REKOR BARU!" if is_new_best else "REKOR: %d" % high_score, "badge": Color("5e00a3") if is_new_best else Color("d62845"), "highlight": is_new_best},
		{"icon": "coin", "title": "UANG: $ %d" % run_state.coins, "badge": Color("f0a500"), "highlight": false},
		{"icon": "glove", "title": stage_label, "badge": Color("1f75d8"), "highlight": false},
	]
	for item in items:
		_stats_grid.add_child(_make_comic_stat_card(item))


func _make_comic_stat_card(item: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(348.0, 74.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f2eff7")
	sb.border_color = Color.BLACK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(1)
	sb.skew = Vector2(0.11, 0.0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.94)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(6, 6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 14)
	card.add_child(hb)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(46.0, 46.0)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ib_sb := StyleBoxFlat.new()
	ib_sb.bg_color = item["badge"]
	ib_sb.border_color = Color.BLACK
	ib_sb.set_border_width_all(2)
	ib_sb.set_corner_radius_all(2)
	ib_sb.content_margin_left = 6.0
	ib_sb.content_margin_right = 6.0
	ib_sb.content_margin_top = 6.0
	ib_sb.content_margin_bottom = 6.0
	icon_box.add_theme_stylebox_override("panel", ib_sb)
	hb.add_child(icon_box)

	var ico := TextureRect.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = ShopTooltipUtil.stat_icon(String(item["icon"]))
	icon_box.add_child(ico)

	var t_lbl := Label.new()
	t_lbl.text = String(item["title"])
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t_lbl.add_theme_font_override("font", FONT_TITLE)
	t_lbl.add_theme_font_size_override("font_size", 22)
	t_lbl.add_theme_color_override("font_color", Color("8c14d8") if bool(item.get("highlight", false)) else Color("0c0812"))
	hb.add_child(t_lbl)

	return card


func _setup_focus_navigation() -> void:
	var row_btns: Array[Control] = [_retry_btn]
	if _endless_btn != null and _endless_btn.visible:
		_endless_btn.focus_mode = Control.FOCUS_ALL
		row_btns.append(_endless_btn)
	elif _endless_btn != null:
		_endless_btn.focus_mode = Control.FOCUS_NONE
	row_btns.append(_menu_btn)
	for i in range(row_btns.size()):
		var cur := row_btns[i]
		var prev := row_btns[(i - 1 + row_btns.size()) % row_btns.size()]
		var nxt := row_btns[(i + 1) % row_btns.size()]
		cur.focus_neighbor_left = prev.get_path()
		cur.focus_neighbor_right = nxt.get_path()
		cur.focus_previous = prev.get_path()
		cur.focus_next = nxt.get_path()


func get_mode() -> String:
	return _mode


func _on_retry_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = run_state.endless_mode and _mode != "victory"
	RunState.clear_save()
	_goto_scene(MAIN_SCENE_PATH)


func _on_endless_pressed() -> void:
	if _leaving or _mode != "victory":
		return
	_leaving = true
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = true
	RunState.tutorial_prompt_pending = false
	RunState.clear_save()
	_goto_scene(MAIN_SCENE_PATH)


func _on_menu_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.pending_endless_start = false
	RunState.clear_save()
	_goto_scene(START_MENU_SCENE_PATH)


func _goto_scene(scene_path: String) -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(scene_path)
	else:
		get_tree().change_scene_to_file(scene_path)
