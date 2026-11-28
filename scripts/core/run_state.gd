class_name RunState
extends RefCounted

## Persistent player & progression state across a single run.

var layer: int = 1
var encounter_index: int = 0 # 0: Normal, 1: Elite, 2: Boss
var endless_mode: bool = false
var endless_unlocked: bool = false

var lives: int = GameTypes.MAX_LIVES
var current_life_hp: int = GameTypes.LIFE_MAX_HP
var coins: int = 0

var glove_id: String = "bare_hands"
var ring_slots: Array = [null, null, null, null, null]
var gesture_base_damage: Dictionary = {}


func _init() -> void:
	reset_run()


func reset_run() -> void:
	layer = 1
	encounter_index = 0
	endless_mode = false
	lives = GameTypes.MAX_LIVES
	current_life_hp = GameTypes.LIFE_MAX_HP
	coins = 0
	glove_id = "bare_hands"
	ring_slots = [null, null, null, null, null]
	gesture_base_damage = {
		GameTypes.Gesture.ROCK: GameTypes.BASE_GESTURE_DAMAGE,
		GameTypes.Gesture.SCISSORS: GameTypes.BASE_GESTURE_DAMAGE,
		GameTypes.Gesture.PAPER: GameTypes.BASE_GESTURE_DAMAGE,
	}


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
		return false
	return true


func advance_after_shop() -> void:
	layer += 1
	encounter_index = 0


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
	ring_slots[slot_index] = {"id": ring_id, "ember_bonus": 0}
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
