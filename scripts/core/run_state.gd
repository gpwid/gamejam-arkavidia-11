class_name RunState
extends RefCounted

## Persistent player & progression state across a single run.

const SAVE_PATH := "user://save_run.json"
const HIGH_SCORE_PATH := "user://high_score.json"
static var pending_load_from_save: bool = false
static var pending_endless_start: bool = false
static var endless_just_unlocked: bool = false
static var active_run: RunState = null
static var cutscene_mode: String = "intro"
static var end_screen_mode: String = "victory"
static var end_enemy_name: String = ""
static var tutorial_prompt_pending: bool = false

var layer: int = 1
var encounter_index: int = 0 # 0: Normal, 1: Elite, 2: Boss
var endless_mode: bool = false
var endless_unlocked: bool = false
var endless_battle: int = 0
var tutorial_active: bool = false
var tutorial_shop_done: bool = false

var lives: int = GameTypes.MAX_LIVES
var current_life_hp: int = GameTypes.LIFE_MAX_HP
var coins: int = 0
var battles_won: int = 0
var rounds_won: int = 0
var total_damage_dealt: int = 0

var glove_id: String = "bare_hands"
var ring_slots: Array = [null, null, null, null, null]
var gesture_base_damage: Dictionary = {}
var endless_glove_mastery: Dictionary = {}
var endless_last_upgrade_layer: int = 0


func _init() -> void:
	reset_run()


func reset_run() -> void:
	layer = 1
	encounter_index = 0
	endless_mode = false
	endless_unlocked = is_endless_unlocked()
	endless_battle = 0
	tutorial_active = false
	tutorial_shop_done = false
	lives = GameTypes.MAX_LIVES
	current_life_hp = GameTypes.LIFE_MAX_HP
	coins = 0
	battles_won = 0
	rounds_won = 0
	total_damage_dealt = 0
	glove_id = "bare_hands"
	ring_slots = [null, null, null, null, null]
	endless_glove_mastery = {}
	endless_last_upgrade_layer = 0
	gesture_base_damage = {
		GameTypes.Gesture.ROCK: GameTypes.BASE_GESTURE_DAMAGE,
		GameTypes.Gesture.SCISSORS: GameTypes.BASE_GESTURE_DAMAGE,
		GameTypes.Gesture.PAPER: GameTypes.BASE_GESTURE_DAMAGE,
	}


func reset_endless_run() -> void:
	reset_run()
	endless_mode = true
	endless_unlocked = is_endless_unlocked()
	endless_battle = 1
	tutorial_active = false
	tutorial_shop_done = true


func current_endless_battle() -> int:
	if not endless_mode:
		return 0
	return maxi(endless_battle, 1)


func current_encounter_type() -> GameTypes.EncounterType:
	match encounter_index:
		0:
			return GameTypes.EncounterType.NORMAL
		1:
			return GameTypes.EncounterType.ELITE
		_:
			return GameTypes.EncounterType.BOSS


## Advances encounter after winning a fight. Returns true when entering Shop (after Boss).
func advance_after_win() -> bool:
	if encounter_index < 2:
		encounter_index += 1
		if endless_mode:
			endless_battle = maxi(endless_battle, 1) + 1
		return false
	return true


func advance_after_shop() -> void:
	layer += 1
	encounter_index = 0
	if endless_mode:
		endless_battle = maxi(endless_battle, 1) + 1


## Applies damage respecting Health Gate (excess damage on a broken life is discarded).
func apply_damage(amount: int) -> Dictionary:
	if amount <= 0 or lives <= 0:
		return {"damage_taken": 0, "life_broken": false, "game_over": lives <= 0}

	var taken := mini(amount, current_life_hp)
	current_life_hp -= taken
	var life_broken := false
	var game_over := false

	if current_life_hp <= 0:
		life_broken = true
		lives -= 1
		if lives > 0:
			current_life_hp = GameTypes.LIFE_MAX_HP
		else:
			current_life_hp = 0
			game_over = true

	return {
		"damage_taken": taken,
		"life_broken": life_broken,
		"game_over": game_over,
	}


func heal_active_life(amount: int) -> int:
	if amount <= 0 or lives <= 0:
		return 0
	var before := current_life_hp
	current_life_hp = mini(current_life_hp + amount, GameTypes.LIFE_MAX_HP)
	return current_life_hp - before


func add_extra_life() -> bool:
	if lives >= GameTypes.MAX_LIVES:
		return false
	lives += 1
	return true


func upgrade_gesture(g: GameTypes.Gesture, amount: int = GameTypes.UPGRADE_GESTURE_AMOUNT) -> void:
	gesture_base_damage[g] = int(gesture_base_damage.get(g, GameTypes.BASE_GESTURE_DAMAGE)) + amount


func equip_ring(slot_index: int, ring_id: String) -> bool:
	if slot_index < 0 or slot_index >= GameTypes.FINGER_COUNT:
		return false
	if GameCatalog.get_ring(ring_id) == null:
		return false
	if ring_slots[slot_index] != null:
		return false
	ring_slots[slot_index] = {"id": ring_id, "ember_bonus": 0, "refinement": 0}
	return true


func has_pending_endless_upgrade() -> bool:
	return endless_mode and layer >= 5 and (layer % 5 == 0) and endless_last_upgrade_layer < layer


func get_glove_mastery(p_glove_id: String = "") -> int:
	if not endless_mode:
		return 0
	var gid := p_glove_id if p_glove_id != "" else glove_id
	return clampi(int(endless_glove_mastery.get(gid, 0)), 0, 5)


func get_glove_mastery_mult(p_glove_id: String = "") -> float:
	return 1.0 + 0.10 * float(get_glove_mastery(p_glove_id))


func get_ring_refinement(slot_index: int) -> int:
	if not endless_mode or slot_index < 0 or slot_index >= GameTypes.FINGER_COUNT:
		return 0
	var slot_data = ring_slots[slot_index]
	if typeof(slot_data) != TYPE_DICTIONARY:
		return 0
	return clampi(int(slot_data.get("refinement", 0)), 0, 5)


func get_ring_refinement_mult(slot_data: Variant) -> float:
	if not endless_mode or typeof(slot_data) != TYPE_DICTIONARY:
		return 1.0
	return 1.0 + 0.10 * float(clampi(int(slot_data.get("refinement", 0)), 0, 5))


func is_ring_refinable(slot_index: int) -> bool:
	if not endless_mode or slot_index < 0 or slot_index >= GameTypes.FINGER_COUNT:
		return false
	var slot_data = ring_slots[slot_index]
	if typeof(slot_data) != TYPE_DICTIONARY:
		return false
	if str(slot_data.get("id", "")) == "mirror":
		return false
	return clampi(int(slot_data.get("refinement", 0)), 0, 5) < 5


func claim_endless_upgrade_glove() -> bool:
	if not has_pending_endless_upgrade():
		return false
	var cur := get_glove_mastery(glove_id)
	if cur >= 5:
		return false
	endless_glove_mastery[glove_id] = cur + 1
	endless_last_upgrade_layer = layer
	return true


func claim_endless_upgrade_ring(slot_index: int) -> bool:
	if not has_pending_endless_upgrade():
		return false
	if not is_ring_refinable(slot_index):
		return false
	var cur := clampi(int(ring_slots[slot_index].get("refinement", 0)), 0, 5)
	ring_slots[slot_index]["refinement"] = cur + 1
	endless_last_upgrade_layer = layer
	return true


func claim_endless_upgrade_gesture(g: GameTypes.Gesture) -> bool:
	if not has_pending_endless_upgrade():
		return false
	var amt := 8 if g == GameTypes.Gesture.ROCK else 5
	upgrade_gesture(g, amt)
	endless_last_upgrade_layer = layer
	return true


func first_empty_ring_slot() -> int:
	for i in range(GameTypes.FINGER_COUNT):
		if ring_slots[i] == null:
			return i
	return -1


func swap_or_move_ring(from_idx: int, to_idx: int) -> bool:
	if from_idx < 0 or from_idx >= GameTypes.FINGER_COUNT:
		return false
	if to_idx < 0 or to_idx >= GameTypes.FINGER_COUNT:
		return false
	if from_idx == to_idx or ring_slots[from_idx] == null:
		return false
	var tmp = ring_slots[to_idx]
	ring_slots[to_idx] = ring_slots[from_idx]
	ring_slots[from_idx] = tmp
	return true


func sell_ring(slot_index: int) -> int:
	if slot_index < 0 or slot_index >= GameTypes.FINGER_COUNT:
		return 0
	var slot_data = ring_slots[slot_index]
	if slot_data == null:
		return 0
	var def := GameCatalog.get_ring(slot_data["id"])
	var refund := int(floor(float(def.shop_cost) * 0.5)) if def != null else 0
	ring_slots[slot_index] = null
	coins += refund
	return refund


func destroy_ring(slot_index: int) -> void:
	if slot_index >= 0 and slot_index < GameTypes.FINGER_COUNT:
		ring_slots[slot_index] = null


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func peek_saved_in_shop() -> bool:
	if not has_save():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return typeof(parsed) == TYPE_DICTIONARY and bool(parsed.get("in_shop", false))


static func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func compute_score() -> int:
	return coins * 20 + layer * 120 + battles_won * 80 + total_damage_dealt + lives * 100


static func _read_meta() -> Dictionary:
	if not FileAccess.file_exists(HIGH_SCORE_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(HIGH_SCORE_PATH))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _write_meta(meta: Dictionary) -> void:
	var f := FileAccess.open(HIGH_SCORE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(meta))


static func get_high_score() -> int:
	return int(_read_meta().get("high_score", 0))


static func is_endless_unlocked() -> bool:
	return bool(_read_meta().get("endless_unlocked", false))


## Persists Endless Mode unlock on first Normal Mode campaign completion. Returns true on initial false->true transition.
static func unlock_endless() -> bool:
	var meta := _read_meta()
	if bool(meta.get("endless_unlocked", false)):
		return false
	meta["endless_unlocked"] = true
	_write_meta(meta)
	endless_just_unlocked = true
	return true


static func consume_endless_just_unlocked() -> bool:
	var flag := endless_just_unlocked
	endless_just_unlocked = false
	return flag


static func get_endless_best_battle() -> int:
	return int(_read_meta().get("endless_best_battle", 0))


func record_endless_best() -> int:
	var meta := _read_meta()
	var reached := maxi(battles_won, current_endless_battle()) if endless_mode else 0
	var best := maxi(reached, int(meta.get("endless_best_battle", 0)))
	if endless_mode:
		meta["endless_best_battle"] = best
		meta["endless_high_score"] = maxi(compute_score(), int(meta.get("endless_high_score", 0)))
		_write_meta(meta)
	return best


func record_high_score() -> int:
	var cur := compute_score()
	var meta := _read_meta()
	var best := maxi(cur, int(meta.get("high_score", 0)))
	meta["high_score"] = best
	_write_meta(meta)
	return best


func save_to_disk(in_shop: bool = false) -> void:
	var data := {
		"layer": layer,
		"encounter_index": encounter_index,
		"endless_mode": endless_mode,
		"endless_unlocked": is_endless_unlocked(),
		"endless_battle": endless_battle,
		"tutorial_active": tutorial_active,
		"tutorial_shop_done": tutorial_shop_done,
		"lives": lives,
		"current_life_hp": current_life_hp,
		"coins": coins,
		"battles_won": battles_won,
		"rounds_won": rounds_won,
		"total_damage_dealt": total_damage_dealt,
		"glove_id": glove_id,
		"endless_glove_mastery": endless_glove_mastery,
		"endless_last_upgrade_layer": endless_last_upgrade_layer,
		"ring_slots": ring_slots,
		"gesture_base_damage": {
			"0": gesture_base_damage[GameTypes.Gesture.ROCK],
			"1": gesture_base_damage[GameTypes.Gesture.SCISSORS],
			"2": gesture_base_damage[GameTypes.Gesture.PAPER],
		},
		"in_shop": in_shop,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func load_from_disk() -> Dictionary:
	if not has_save():
		return {"ok": false, "in_shop": false}
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "in_shop": false}

	layer = int(parsed.get("layer", 1))
	encounter_index = int(parsed.get("encounter_index", 0))
	endless_mode = bool(parsed.get("endless_mode", false))
	endless_unlocked = is_endless_unlocked()
	endless_battle = int(parsed.get("endless_battle", (maxi(int(parsed.get("battles_won", 0)) + 1, 1) if endless_mode else 0)))
	tutorial_active = bool(parsed.get("tutorial_active", false))
	tutorial_shop_done = bool(parsed.get("tutorial_shop_done", false))
	lives = int(parsed.get("lives", GameTypes.MAX_LIVES))
	current_life_hp = int(parsed.get("current_life_hp", GameTypes.LIFE_MAX_HP))
	coins = int(parsed.get("coins", 0))
	battles_won = int(parsed.get("battles_won", 0))
	rounds_won = int(parsed.get("rounds_won", 0))
	total_damage_dealt = int(parsed.get("total_damage_dealt", 0))
	glove_id = str(parsed.get("glove_id", "bare_hands"))
	var saved_mastery = parsed.get("endless_glove_mastery", {})
	endless_glove_mastery = {}
	if typeof(saved_mastery) == TYPE_DICTIONARY:
		for k in saved_mastery.keys():
			endless_glove_mastery[str(k)] = clampi(int(saved_mastery[k]), 0, 5)
	endless_last_upgrade_layer = maxi(0, int(parsed.get("endless_last_upgrade_layer", 0)))

	var saved_rings: Array = parsed.get("ring_slots", [])
	ring_slots = [null, null, null, null, null]
	for i in range(mini(saved_rings.size(), GameTypes.FINGER_COUNT)):
		if typeof(saved_rings[i]) == TYPE_DICTIONARY:
			ring_slots[i] = {
				"id": str(saved_rings[i].get("id", "")),
				"ember_bonus": int(saved_rings[i].get("ember_bonus", 0)),
				"refinement": clampi(int(saved_rings[i].get("refinement", 0)), 0, 5),
			}

	var dmg_dict: Dictionary = parsed.get("gesture_base_damage", {})
	gesture_base_damage = {
		GameTypes.Gesture.ROCK: int(dmg_dict.get("0", GameTypes.BASE_GESTURE_DAMAGE)),
		GameTypes.Gesture.SCISSORS: int(dmg_dict.get("1", GameTypes.BASE_GESTURE_DAMAGE)),
		GameTypes.Gesture.PAPER: int(dmg_dict.get("2", GameTypes.BASE_GESTURE_DAMAGE)),
	}
	return {"ok": true, "in_shop": bool(parsed.get("in_shop", false))}
