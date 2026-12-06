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

const GAMEOVER_MAGICIAN_QUIPS := [
	"Sayang sekali, Nona. Kurang beruntung malam ini.",
	"Sayang sekali. Nggak semua orang cukup hoki buat pulang.",
	"Yah, sayang sekali. Lain kali mainnya lebih hati-hati ya.",
]

@onready var _bg_rect: ColorRect = %EndBgRect
@onready var _spiral_wm: TextureRect = %SpiralWatermark
@onready var _content_vbox: VBoxContainer = %ContentVBox
@onready var _title_lbl: Label = %EndTitleLabel
@onready var _subtitle_lbl: Label = %EndSubtitleLabel
@onready var _stats_grid: GridContainer = %EndStatsGrid
@onready var _retry_btn: DialogButton = %RetryBtn
@onready var _menu_btn: DialogButton = %MenuBtn
@onready var _magician_box: Control = %MagicianBox
@onready var _magician_lbl: Label = %MagicianText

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
	_menu_btn.pressed.connect(_on_menu_pressed)
	_setup_focus_navigation()
	_render_screen()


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

	if is_win:
		_content_vbox.offset_top = 48.0
		_content_vbox.offset_bottom = 590.0
		_title_lbl.text = "KAMU MENANG!"
		_title_lbl.add_theme_color_override("font_color", Color.WHITE)
		_subtitle_lbl.text = "Selamat pulang, Nora. Dompet penuh, urusan kelar!"
		_magician_box.visible = false
		_retry_btn.label_text = "Main Lagi"
	else:
		RunState.clear_save()
		_content_vbox.offset_top = 26.0
		_content_vbox.offset_bottom = 490.0
		_title_lbl.text = "GAME OVER"
		_title_lbl.add_theme_color_override("font_color", Color("ff4764"))
		var enemy_name := RunState.end_enemy_name if RunState.end_enemy_name != "" else "Musuh"
		_subtitle_lbl.text = "Langkahmu terhenti oleh %s di Lapisan %d." % [enemy_name, run_state.layer]
		_magician_box.visible = true
		var msg := String(GAMEOVER_MAGICIAN_QUIPS[randi_range(0, GAMEOVER_MAGICIAN_QUIPS.size() - 1)])
		CharacterVoiceUtil.start_bubble(_quip_state, _magician_lbl, msg)
		_retry_btn.label_text = "Coba Lagi"

	_populate_stats(is_win, score, high_score)
	if is_inside_tree():
		_retry_btn.grab_focus()


func _populate_stats(is_win: bool, score: int, high_score: int) -> void:
	for ch in _stats_grid.get_children():
		ch.queue_free()

	var g_def := GameCatalog.get_glove(run_state.glove_id)
	var atk_r := int(run_state.gesture_base_damage.get(GameTypes.Gesture.ROCK, GameTypes.BASE_GESTURE_DAMAGE))
	var atk_s := int(run_state.gesture_base_damage.get(GameTypes.Gesture.SCISSORS, GameTypes.BASE_GESTURE_DAMAGE))
	var atk_p := int(run_state.gesture_base_damage.get(GameTypes.Gesture.PAPER, GameTypes.BASE_GESTURE_DAMAGE))
	var ring_cnt := 0
	for slot in run_state.ring_slots:
		if slot != null:
			ring_cnt += 1

	var is_new_best := score >= high_score and score > 0
	var score_sub := "REKOR BARU!" if is_new_best else "High Score: %d" % high_score
	var items := [
		{"icon": "mult", "title": "SKOR: %d" % score, "sub": score_sub, "badge": Color("d4238c") if is_win else Color("8c14d8")},
		{"icon": "coin", "title": "UANG: $ %d" % run_state.coins, "sub": "Nyawa %d/%d  •  HP %d" % [run_state.lives, GameTypes.MAX_LIVES, run_state.current_life_hp], "badge": Color("f0a500")},
		{"icon": "atk", "title": "LAPISAN %d" % run_state.layer, "sub": "%d Laga  •  %d Ronde Menang" % [run_state.battles_won, run_state.rounds_won], "badge": Color("d62845")},
		{"icon": "glove", "title": g_def.display_name, "sub": "B:%d  G:%d  K:%d  •  %d Cincin" % [atk_r, atk_s, atk_p, ring_cnt], "badge": Color("1f75d8")},
	]
	for item in items:
		_stats_grid.add_child(_make_comic_stat_card(item))


func _make_comic_stat_card(item: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360.0, 82.0)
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
	sb.content_margin_left = 12.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(48.0, 48.0)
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

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = String(item["title"])
	t_lbl.add_theme_font_override("font", FONT_TITLE)
	t_lbl.add_theme_font_size_override("font_size", 20)
	t_lbl.add_theme_color_override("font_color", Color("0c0812"))
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = String(item["sub"])
	s_lbl.add_theme_font_override("font", FONT_BODY)
	s_lbl.add_theme_font_size_override("font_size", 13)
	s_lbl.add_theme_color_override("font_color", Color("5e00a3") if String(item["sub"]) == "REKOR BARU!" else Color("342e3f"))
	vb.add_child(s_lbl)

	return card


func _setup_focus_navigation() -> void:
	_retry_btn.focus_neighbor_right = _menu_btn.get_path()
	_retry_btn.focus_neighbor_left = _menu_btn.get_path()
	_retry_btn.focus_next = _menu_btn.get_path()
	_retry_btn.focus_previous = _menu_btn.get_path()
	_menu_btn.focus_neighbor_left = _retry_btn.get_path()
	_menu_btn.focus_neighbor_right = _retry_btn.get_path()
	_menu_btn.focus_next = _retry_btn.get_path()
	_menu_btn.focus_previous = _retry_btn.get_path()


func get_mode() -> String:
	return _mode


func _on_retry_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.clear_save()
	_goto_scene(MAIN_SCENE_PATH)


func _on_menu_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	RunState.active_run = null
	RunState.pending_load_from_save = false
	RunState.clear_save()
	_goto_scene(START_MENU_SCENE_PATH)


func _goto_scene(scene_path: String) -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs != null and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(scene_path)
	else:
		get_tree().change_scene_to_file(scene_path)
