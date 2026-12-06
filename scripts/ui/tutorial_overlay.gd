class_name TutorialOverlay
extends Control

## Interactive spotlight tutorial & Pesulap prompt overlay for Battle and Shop scenes.

signal finished(accepted_or_completed: bool)

const CharacterVoiceUtil := preload("res://scripts/audio/character_voice.gd")

const BOX_SIZE := Vector2(600.0, 168.0)
const CANDIDATE_ANCHORS := {
	"top_left": Vector2(84.0, 20.0),
	"top_center": Vector2(200.0, 22.0),
	"bottom_left": Vector2(36.0, 534.0),
	"bottom_center": Vector2(300.0, 542.0),
	"bottom_mid": Vector2(350.0, 524.0),
	"mid_left": Vector2(44.0, 280.0),
	"mid_right": Vector2(540.0, 284.0),
}

const PROMPT_TEXT := "Selamat datang di meja pertamamu, Nona. Mau aku jelasin dulu [color=#7C00C8]cara mainnya[/color] biar nggak salah langkah?"
const DECLINE_QUIPS := [
	"Ya sudah, terserah Nona aja.",
	"Baik, silakan coba sendiri kalau begitu.",
	"Sesuai maumu, Nona. Semoga tanganmu cukup hoki.",
]

@onready var _spotlight: ColorRect = %DimSpotlight
@onready var _box_wrap: Control = %BoxWrap
@onready var _dialogue_lbl: RichTextLabel = %DialogueText
@onready var _continue_hint: Label = %ContinueHint
@onready var _choice_row: HBoxContainer = %ChoiceRow
@onready var _accept_btn: DialogButton = %AcceptBtn
@onready var _decline_btn: DialogButton = %DeclineBtn

var _voice_player: AudioStreamPlayer
var _quip_state: Dictionary = {}
var _steps: Array[Dictionary] = []
var _step_idx: int = -1
var _phase: String = "idle" # idle, prompt, decline_quip, steps
var _spot_tween: Tween = null
var _box_tween: Tween = null
var _anim_hole: Rect2 = Rect2(640.0, 360.0, 0.0, 0.0)
var _anim_hole_active: float = 0.0
var _on_accept_callback: Callable = Callable()
var _on_decline_callback: Callable = Callable()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "TutorialVoice"
	_voice_player.bus = &"SFX"
	add_child(_voice_player)

	_accept_btn.pressed.connect(_on_accept_pressed)
	_decline_btn.pressed.connect(_on_decline_pressed)
	_accept_btn.focus_neighbor_right = _decline_btn.get_path()
	_accept_btn.focus_neighbor_left = _decline_btn.get_path()
	_decline_btn.focus_neighbor_left = _accept_btn.get_path()
	_decline_btn.focus_neighbor_right = _accept_btn.get_path()
	_sync_shader_params()


func is_open() -> bool:
	return visible and _phase != "idle"


func start_prompt_and_steps(steps: Array[Dictionary], on_accept: Callable = Callable(), on_decline: Callable = Callable()) -> void:
	_steps = steps
	_step_idx = -1
	_phase = "prompt"
	_on_accept_callback = on_accept
	_on_decline_callback = on_decline
	visible = true

	_anim_hole = Rect2(640.0, 360.0, 0.0, 0.0)
	_anim_hole_active = 0.0
	_sync_shader_params()

	_box_wrap.position = Vector2(340.0, 242.0)
	_choice_row.position = Vector2(340.0, 424.0)
	_choice_row.visible = true
	_continue_hint.visible = false
	CharacterVoiceUtil.start_bubble(_quip_state, _dialogue_lbl, PROMPT_TEXT, "mystery", "magician")
	if is_inside_tree():
		_accept_btn.grab_focus()


func start_steps_only(steps: Array[Dictionary]) -> void:
	if steps.is_empty():
		return
	_steps = steps
	_step_idx = -1
	_phase = "steps"
	_on_accept_callback = Callable()
	_on_decline_callback = Callable()
	visible = true
	_choice_row.visible = false
	_show_step(0)


func close_immediate() -> void:
	_phase = "idle"
	visible = false
	_choice_row.visible = false
	_kill_tweens()
	CharacterVoiceUtil.finish_bubble(_quip_state, _dialogue_lbl)


func _process(delta: float) -> void:
	if not visible or _phase == "idle":
		return
	if _is_parent_paused():
		return
	CharacterVoiceUtil.tick_bubble(delta, _quip_state, _dialogue_lbl, _voice_player, "magician")
	if _phase == "steps" or _phase == "decline_quip":
		_continue_hint.visible = not bool(_quip_state.get("active", false))


func _gui_input(event: InputEvent) -> void:
	if not visible or _phase == "idle" or _is_parent_paused():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_handle_advance_input()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _phase == "idle" or _is_parent_paused():
		return
	if event is InputEventKey and event.pressed and not event.echo and not (event.alt_pressed or event.ctrl_pressed or event.shift_pressed or event.meta_pressed):
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if _phase == "prompt":
				if _decline_btn.has_focus():
					_on_decline_pressed()
				else:
					_on_accept_pressed()
			else:
				_handle_advance_input()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _is_parent_paused() -> bool:
	var p := get_parent()
	if p == null:
		return false
	var popup := p.get_node_or_null("PausePopup") as CanvasItem
	return popup != null and popup.visible


func _on_accept_pressed() -> void:
	if _phase != "prompt":
		return
	if _on_accept_callback.is_valid():
		_on_accept_callback.call()
	_choice_row.visible = false
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()
	if _steps.is_empty():
		_finish_tutorial(true)
		return
	_phase = "steps"
	_show_step(0)


func _on_decline_pressed() -> void:
	if _phase != "prompt":
		return
	if _on_decline_callback.is_valid():
		_on_decline_callback.call()
	_choice_row.visible = false
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			vp.gui_release_focus()
	_phase = "decline_quip"
	_anim_hole_active = 0.0
	_sync_shader_params()
	var line := String(DECLINE_QUIPS[randi_range(0, DECLINE_QUIPS.size() - 1)])
	CharacterVoiceUtil.start_bubble(_quip_state, _dialogue_lbl, line, "smug", "magician")
	_continue_hint.visible = not bool(_quip_state.get("active", false))


func _handle_advance_input() -> void:
	if _phase == "prompt":
		if bool(_quip_state.get("active", false)):
			CharacterVoiceUtil.finish_bubble(_quip_state, _dialogue_lbl)
		return
	if bool(_quip_state.get("active", false)):
		CharacterVoiceUtil.finish_bubble(_quip_state, _dialogue_lbl)
		_continue_hint.visible = true
		return
	if _phase == "decline_quip":
		_finish_tutorial(false)
		return
	if _phase == "steps":
		_show_step(_step_idx + 1)


func _show_step(idx: int) -> void:
	if idx >= _steps.size():
		_finish_tutorial(true)
		return
	_step_idx = idx
	var step := _steps[idx]
	var hole := _resolve_step_rect(step)
	var preferred := String(step.get("anchor", "bottom_center"))
	var target_box_pos := _solve_non_overlapping_pos(preferred, hole)
	var mood := String(step.get("mood", "mystery"))
	var text := String(step.get("text", ""))

	CharacterVoiceUtil.start_bubble(_quip_state, _dialogue_lbl, text, mood, "magician")
	_continue_hint.visible = not bool(_quip_state.get("active", false))
	_animate_to_step(hole, target_box_pos)


func _resolve_step_rect(step: Dictionary) -> Rect2:
	var pad := float(step.get("pad", 10.0))
	if step.has("rect") and step["rect"] is Rect2:
		return (step["rect"] as Rect2).grow(pad)
	var nodes: Array = step.get("nodes", [])
	var has_rect := false
	var combined := Rect2()
	for n in nodes:
		if n is Control and is_instance_valid(n) and n.is_visible_in_tree():
			var r := Rect2(n.global_position, n.size)
			if not has_rect:
				combined = r
				has_rect = true
			else:
				combined = combined.merge(r)
	return combined.grow(pad) if has_rect else Rect2()


func _solve_non_overlapping_pos(preferred: String, hole: Rect2) -> Vector2:
	var safe_hole := hole.grow(14.0)
	var pref_pos: Vector2 = CANDIDATE_ANCHORS.get(preferred, CANDIDATE_ANCHORS["bottom_center"])
	if hole.size == Vector2.ZERO or not Rect2(pref_pos, BOX_SIZE).intersects(safe_hole):
		return pref_pos

	var best_pos := pref_pos
	var best_score := -1.0
	for pos: Vector2 in CANDIDATE_ANCHORS.values():
		var cand := Rect2(pos, BOX_SIZE)
		if cand.intersects(safe_hole):
			continue
		var dist := (pos + BOX_SIZE * 0.5).distance_to(hole.get_center())
		if dist > best_score:
			best_score = dist
			best_pos = pos
	return best_pos


func _animate_to_step(hole: Rect2, box_pos: Vector2) -> void:
	_kill_tweens()
	var has_hole := hole.size.x > 1.0 and hole.size.y > 1.0
	var target_active := 1.0 if has_hole else 0.0
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_anim_hole = hole
		_anim_hole_active = target_active
		_box_wrap.position = box_pos
		_sync_shader_params()
		return

	if _anim_hole_active < 0.05 and has_hole:
		_anim_hole = Rect2(hole.get_center(), Vector2(4.0, 4.0))
	var start_hole := _anim_hole
	var start_active := _anim_hole_active
	_spot_tween = create_tween()
	_spot_tween.tween_method(func(t: float) -> void:
		_anim_hole = Rect2(
			start_hole.position.lerp(hole.position, t),
			start_hole.size.lerp(hole.size, t)
		)
		_anim_hole_active = lerpf(start_active, target_active, t)
		_sync_shader_params()
	, 0.0, 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_box_tween = create_tween()
	_box_tween.tween_property(_box_wrap, "position", box_pos, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sync_shader_params() -> void:
	var mat := _spotlight.material as ShaderMaterial
	if mat == null:
		return
	var vs := size if size != Vector2.ZERO else Vector2(1280.0, 720.0)
	mat.set_shader_parameter("view_size", vs)
	mat.set_shader_parameter("hole_rect", Vector4(_anim_hole.position.x, _anim_hole.position.y, _anim_hole.size.x, _anim_hole.size.y))
	mat.set_shader_parameter("hole_active", _anim_hole_active)


func _kill_tweens() -> void:
	if _spot_tween != null and _spot_tween.is_valid():
		_spot_tween.kill()
	_spot_tween = null
	if _box_tween != null and _box_tween.is_valid():
		_box_tween.kill()
	_box_tween = null


func _finish_tutorial(accepted_or_completed: bool) -> void:
	_phase = "idle"
	visible = false
	_choice_row.visible = false
	_kill_tweens()
	CharacterVoiceUtil.finish_bubble(_quip_state, _dialogue_lbl)
	finished.emit(accepted_or_completed)


func get_box_rect() -> Rect2:
	return Rect2(_box_wrap.position, _box_wrap.size)


func get_hole_rect() -> Rect2:
	return _anim_hole
