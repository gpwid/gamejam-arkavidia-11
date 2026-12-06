class_name CombatEngine
extends RefCounted

## Pure turn-based combat logic for BARE HANDS (independent of UI/sprites).

var run_state: RunState
var enemy_def: GameCatalog.EnemyDef
var layer: int
var encounter_type: GameTypes.EncounterType
var curses: Array[String] = []
var rng: RandomNumberGenerator

var enemy_max_hp: int
var enemy_hp: int
var enemy_attack: int
var enrage_stacks: int = 0

## Each element: { "gesture": GameTypes.Gesture, "used": bool, "hidden": bool }
var bag: Array[Dictionary] = []

var triangle_mode: GameTypes.TriangleMode = GameTypes.TriangleMode.NORMAL
var broken_pair: Array = []
var draw_multiplier: int = 1
var gambler_damage_mult: float = 1.0

var iron_stored_damage: int = 0
var paper_wins_count: int = 0
var magician_flip_used: bool = false
var magician_phase_two: bool = false
var magician_final_act_turns: int = 0
var forbidden_rock_turns: int = 0

## -1 = locked for entire battle; >0 = locked for N turns; 0 = unlocked.
var finger_lock_turns: Array[int] = [0, 0, 0, 0, 0]

var last_turn_was_draw: bool = false
var player_last_gesture: int = -1
var turn_number: int = 0

var pending_enemy_slot: int = -1
var revealed_not_coming_gesture: int = -1
var battle_over: bool = false
var player_won_battle: bool = false


func _init(
	p_run_state: RunState,
	p_enemy_id: String,
	p_layer: int,
	p_encounter: GameTypes.EncounterType,
	p_curses: Array[String] = [],
	p_rng: RandomNumberGenerator = null
) -> void:
	run_state = p_run_state
	enemy_def = GameCatalog.get_enemy(p_enemy_id)
	assert(enemy_def != null, "Unknown enemy id: %s" % p_enemy_id)
	layer = p_layer
	encounter_type = p_encounter
	curses = p_curses.duplicate()
	if p_rng != null:
		rng = p_rng
	else:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	if run_state != null and run_state.endless_mode:
		var b := run_state.current_endless_battle()
		enemy_max_hp = GameCatalog.endless_enemy_max_hp(b, encounter_type)
		enemy_attack = GameCatalog.endless_enemy_base_attack(b)
	else:
		enemy_max_hp = GameCatalog.enemy_max_hp(layer, encounter_type)
		enemy_attack = GameCatalog.enemy_base_attack(layer)
	enemy_hp = enemy_max_hp

	if has_curse("inverted"):
		triangle_mode = GameTypes.TriangleMode.INVERTED

	if has_curse("stiff"):
		var f := rng.randi_range(0, GameTypes.FINGER_COUNT - 1)
		finger_lock_turns[f] = -1

	_fill_bag(false)
	prepare_next_turn()


func has_curse(curse_id: String) -> bool:
	return curses.has(curse_id)


func glove_effects_enabled() -> bool:
	return not has_curse("ancient")


func is_finger_locked(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= GameTypes.FINGER_COUNT:
		return true
	return finger_lock_turns[slot_index] != 0


func can_player_pick_gesture(g: GameTypes.Gesture) -> bool:
	if battle_over:
		return false
	if g == GameTypes.Gesture.ROCK and forbidden_rock_turns > 0:
		return false
	return true


## Uses Sarung Pesulap active ability (1x per battle) before ringing the bell.
func try_magician_flip() -> bool:
	if battle_over or not glove_effects_enabled():
		return false
	if run_state.glove_id != "magician" or magician_flip_used:
		return false
	magician_flip_used = true
	triangle_mode = GameTypes.TriangleMode.INVERTED if triangle_mode == GameTypes.TriangleMode.NORMAL else GameTypes.TriangleMode.NORMAL
	return true


## Prepares the upcoming enemy gesture and Sarung Medis reveal before player input.
func prepare_next_turn() -> Dictionary:
	if battle_over:
		return {"refilled": false, "poison_result": null}

	var refilled := false
	var poison_result = null
	if _available_bag_indices().is_empty():
		_fill_bag(true)
		refilled = true
		if has_curse("venomous"):
			poison_result = run_state.apply_damage(15)
			if poison_result["game_over"]:
				battle_over = true
				player_won_battle = false
				return {"refilled": true, "poison_result": poison_result}

	pending_enemy_slot = _choose_enemy_slot()
	revealed_not_coming_gesture = -1

	if glove_effects_enabled() and run_state.glove_id == "medic" and pending_enemy_slot != -1:
		var chosen_g: int = bag[pending_enemy_slot]["gesture"]
		var candidates: Array[int] = []
		for g in [GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS, GameTypes.Gesture.PAPER]:
			if g != chosen_g:
				candidates.append(g)
		revealed_not_coming_gesture = candidates[rng.randi_range(0, candidates.size() - 1)]

	return {"refilled": refilled, "poison_result": poison_result}


## Executes a clash when the player rings the table bell.
func resolve_turn(player_g: GameTypes.Gesture) -> Dictionary:
	assert(not battle_over, "Cannot resolve turn after battle ended.")
	assert(can_player_pick_gesture(player_g), "Gesture %s is blocked this turn." % GameTypes.gesture_name(player_g))

	turn_number += 1
	var enemy_slot := pending_enemy_slot
	var enemy_g: GameTypes.Gesture = bag[enemy_slot]["gesture"]
	bag[enemy_slot]["used"] = true
	bag[enemy_slot]["hidden"] = false

	var rock_beats_rock := glove_effects_enabled() and run_state.glove_id == "boxing"
	var outcome := GameTypes.resolve_clash(player_g, enemy_g, triangle_mode, broken_pair, rock_beats_rock)

	var report := {
		"turn": turn_number,
		"player_gesture": player_g,
		"enemy_gesture": enemy_g,
		"outcome": outcome,
		"damage_to_enemy": 0,
		"damage_to_player": 0,
		"coins_gained": 0,
		"healed": 0,
		"ring_triggers": [],
		"shattered_rings": [],
		"locked_finger": -1,
		"magnet_discarded": false,
		"iron_counter_stored": 0,
		"boss_event": "",
		"magician_phase2_triggered": false,
		"draw_multiplier": draw_multiplier,
		"life_broken": false,
		"poisoned": false,
		"game_over": false,
		"battle_won": false,
	}

	# Consume turn-start blocks once this turn commits.
	if forbidden_rock_turns > 0:
		forbidden_rock_turns -= 1

	match outcome:
		GameTypes.Outcome.WIN:
			_handle_player_win(player_g, report)
		GameTypes.Outcome.DRAW:
			_handle_draw(report)
		GameTypes.Outcome.LOSE:
			_handle_player_lose(player_g, enemy_g, report)

	player_last_gesture = player_g

	# Decrement temporary finger locks from previous turns BEFORE applying new ones.
	_tick_temporary_locks()
	if report["locked_finger"] != -1:
		var lf: int = report["locked_finger"]
		var lock_dur: int = report.get("locked_duration", 1)
		# Permanent (-1) overrides temporary (>0).
		if finger_lock_turns[lf] != -1:
			finger_lock_turns[lf] = lock_dur

	# Cincin Magnet (triggers on win while open, after turn resolves).
	if outcome == GameTypes.Outcome.WIN and not battle_over:
		report["magnet_discarded"] = _process_magnet_rings(player_g)

	# Hakim Dimensi (Boss) triggers every 2 turns if still alive.
	if not battle_over and enemy_def.id == "judge" and turn_number % 2 == 0:
		report["boss_event"] = _trigger_judge_gimmick()

	if not battle_over:
		var prep := prepare_next_turn()
		report["bag_refilled"] = prep["refilled"]
		report["poisoned"] = prep["poison_result"] != null
		if prep["poison_result"] != null and prep["poison_result"]["game_over"]:
			report["game_over"] = true

	return report


func _handle_player_win(player_g: GameTypes.Gesture, report: Dictionary) -> void:
	var base_dmg := float(run_state.gesture_base_damage.get(player_g, GameTypes.BASE_GESTURE_DAMAGE))
	if has_curse("steel_plate"):
		base_dmg *= 0.5

	var flat_bonus := 0.0
	var add_mult := 0.0
	var mul_mult := 1.0
	var total_dmg_mult := 1.0

	if glove_effects_enabled():
		var mastery := run_state.get_glove_mastery_mult(run_state.glove_id)
		match run_state.glove_id:
			"bare_hands":
				run_state.coins += 2
				report["coins_gained"] += 2
				if player_g == GameTypes.Gesture.ROCK:
					base_dmg += float(roundi(10.0 * mastery))
			"boxing":
				base_dmg += float(roundi(5.0 * mastery))
				if player_g == GameTypes.Gesture.ROCK:
					total_dmg_mult *= (1.0 + 1.5 * mastery)
			"iron":
				if iron_stored_damage > 0:
					base_dmg += float(iron_stored_damage)
					iron_stored_damage = 0
			"medic":
				if player_g == GameTypes.Gesture.ROCK:
					base_dmg += float(roundi(5.0 * mastery))
					report["healed"] += run_state.heal_active_life(roundi(10.0 * mastery))
				elif player_g == GameTypes.Gesture.PAPER:
					paper_wins_count += 1
					if paper_wins_count % 3 == 0:
						report["healed"] += run_state.heal_active_life(roundi(20.0 * mastery))
			"magician":
				if player_g == GameTypes.Gesture.ROCK and triangle_mode == GameTypes.TriangleMode.INVERTED:
					total_dmg_mult *= (1.0 + 1.0 * mastery)

	var active_fingers := _unlocked_active_fingers(player_g)
	var gesture_scale := GameTypes.ring_effectiveness_scale(player_g)
	var gold_coins_awarded := false
	var ember_grown_fingers: Dictionary = {}

	for f in active_fingers:
		var resolved := _resolve_ring_slot(f)
		if resolved.is_empty():
			continue
		var ring_id: String = resolved["id"]
		var ring_def := GameCatalog.get_ring(ring_id)
		if ring_def == null:
			continue
		var source_slot: Dictionary = resolved["slot_ref"]
		var source_finger: int = int(resolved["source_finger"])
		var refine_mult := run_state.get_ring_refinement_mult(source_slot)
		var scale := gesture_scale * refine_mult
		var reps := GameTypes.ring_trigger_count(player_g, ring_def.category)

		for _r in range(reps):
			report["ring_triggers"].append({"finger": f, "ring_id": ring_id})

			match ring_id:
				"coal":
					flat_bonus += 15.0 * scale
				"needle":
					if source_finger == GameTypes.Finger.INDEX or source_finger == GameTypes.Finger.MIDDLE:
						flat_bonus += 20.0 * scale
				"gold":
					if not gold_coins_awarded:
						gold_coins_awarded = true
						run_state.coins += 3
						report["coins_gained"] += 3
					flat_bonus += float(run_state.coins) * 1.0 * scale
				"ember":
					if not ember_grown_fingers.has(source_finger):
						ember_grown_fingers[source_finger] = true
						source_slot["ember_bonus"] = int(source_slot.get("ember_bonus", 0)) + 5
					flat_bonus += float(source_slot["ember_bonus"]) * scale
				"nail":
					add_mult += 2.0 * scale
				"tense":
					if run_state.lives == 1:
						add_mult += 5.0 * scale
					elif run_state.current_life_hp <= 25:
						add_mult += 3.0 * scale
				"chain":
					add_mult += float(_count_open_fingers_left_of(f, active_fingers)) * scale
				"glass":
					mul_mult *= (1.0 + 0.5 * scale)
				"spring":
					if last_turn_was_draw:
						mul_mult *= (1.0 + 1.0 * scale)
				"inverted_ring":
					if triangle_mode == GameTypes.TriangleMode.INVERTED:
						mul_mult *= (1.0 + 1.0 * scale)

	var raw_ring_mult := (1.0 + add_mult) * mul_mult
	var capped_ring_mult := GameTypes.apply_ring_multiplier_soft_cap(raw_ring_mult, player_g)
	var total := (base_dmg + flat_bonus) * capped_ring_mult * float(draw_multiplier) * total_dmg_mult

	if enemy_def.id == "stamper" and total < 0.25 * float(enemy_max_hp):
		total *= 0.5

	var final_dmg := maxi(1, int(round(total)))
	enemy_hp = maxi(0, enemy_hp - final_dmg)
	report["damage_to_enemy"] = final_dmg

	# Reset draw state after a decisive clash.
	draw_multiplier = 1
	gambler_damage_mult = 1.0
	last_turn_was_draw = false

	if enemy_hp <= 0:
		battle_over = true
		player_won_battle = true
		report["battle_won"] = true
	elif enemy_def.id == "magician" and not magician_phase_two and float(enemy_hp) < 0.4 * float(enemy_max_hp):
		magician_phase_two = true
		magician_final_act_turns = 2
		report["magician_phase2_triggered"] = true
		_apply_magician_concealment(2)


func _handle_draw(report: Dictionary) -> void:
	if enemy_def.id == "gambler":
		draw_multiplier *= 2
		gambler_damage_mult = 1.5
	else:
		draw_multiplier += 1

	last_turn_was_draw = true
	report["draw_multiplier"] = draw_multiplier

	if glove_effects_enabled() and run_state.glove_id == "iron":
		var mastery := run_state.get_glove_mastery_mult("iron")
		iron_stored_damage += roundi(25.0 * mastery)


func _handle_player_lose(player_g: GameTypes.Gesture, enemy_g: GameTypes.Gesture, report: Dictionary) -> void:
	var magician_mult := 1.25 if (enemy_def.id == "magician" and magician_final_act_turns > 0) else 1.0
	var incoming := float(enemy_attack) * gambler_damage_mult * magician_mult
	if glove_effects_enabled() and run_state.glove_id == "iron" and player_g == GameTypes.Gesture.ROCK:
		incoming *= 0.5
		var mastery := run_state.get_glove_mastery_mult("iron")
		var counter := roundi(10.0 * mastery)
		iron_stored_damage += counter
		report["iron_counter_stored"] = counter

	var dmg_res := run_state.apply_damage(int(round(incoming)))
	report["damage_to_player"] = dmg_res["damage_taken"]
	report["life_broken"] = dmg_res["life_broken"]
	report["game_over"] = dmg_res["game_over"]
	if enemy_def.id == "magician" and magician_final_act_turns > 0:
		magician_final_act_turns -= 1

	# Reset draw state after a decisive clash.
	draw_multiplier = 1
	gambler_damage_mult = 1.0
	last_turn_was_draw = false

	var active_fingers := _unlocked_active_fingers(player_g)

	# Cincin Kaca (and Cincin Cermin copies acting as Glass) shatter if player loses while its finger slot is active.
	var to_shatter: Array[int] = []
	for f in active_fingers:
		var resolved := _resolve_ring_slot(f)
		if not resolved.is_empty() and resolved["id"] == "glass":
			to_shatter.append(f)
	for f in to_shatter:
		run_state.destroy_ring(f)
		report["shattered_rings"].append(f)

	# Paper loss locks 1 random unlocked finger for 1 turn.
	if player_g == GameTypes.Gesture.PAPER:
		var lock_target := _pick_random_unlocked_finger()
		if lock_target != -1:
			report["locked_finger"] = lock_target
			report["locked_duration"] = 1

	# Enemy win gimmicks.
	if enemy_def.id == "bruiser" and enemy_g == GameTypes.Gesture.ROCK:
		forbidden_rock_turns = 1
	elif enemy_def.id == "tailor" and (player_g == GameTypes.Gesture.SCISSORS or player_g == GameTypes.Gesture.PAPER):
		var lock_target := _pick_random_unlocked_finger()
		if lock_target != -1:
			report["locked_finger"] = lock_target
			report["locked_duration"] = -1

	if dmg_res["game_over"]:
		battle_over = true
		player_won_battle = false


func _process_magnet_rings(player_g: GameTypes.Gesture) -> bool:
	var active_fingers := _unlocked_active_fingers(player_g)
	var gesture_scale := GameTypes.ring_effectiveness_scale(player_g)
	for f in active_fingers:
		var resolved := _resolve_ring_slot(f)
		if resolved.is_empty() or resolved["id"] != "magnet":
			continue
		var avail := _available_bag_indices()
		if avail.size() <= 1:
			break
		var chance := minf(0.95, 0.20 * gesture_scale * run_state.get_ring_refinement_mult(resolved["slot_ref"]))
		if rng.randf() < chance:
			var candidates: Array[int] = []
			for idx in avail:
				if idx != pending_enemy_slot:
					candidates.append(idx)
			if not candidates.is_empty():
				var chosen := candidates[rng.randi_range(0, candidates.size() - 1)]
				bag[chosen]["used"] = true
				bag[chosen]["hidden"] = false
				return true
	return false


func _trigger_judge_gimmick() -> String:
	if rng.randf() < 0.5:
		triangle_mode = GameTypes.TriangleMode.INVERTED if triangle_mode == GameTypes.TriangleMode.NORMAL else GameTypes.TriangleMode.NORMAL
		broken_pair = []
		return "invert"
	var edges := [
		[GameTypes.Gesture.ROCK, GameTypes.Gesture.SCISSORS],
		[GameTypes.Gesture.SCISSORS, GameTypes.Gesture.PAPER],
		[GameTypes.Gesture.PAPER, GameTypes.Gesture.ROCK],
	]
	broken_pair = edges[rng.randi_range(0, edges.size() - 1)]
	return "break_edge"


func _fill_bag(is_refill: bool) -> void:
	bag.clear()
	if is_refill:
		enrage_stacks += 1
		enemy_attack += 15

	for _i in range(enemy_def.rock_count):
		bag.append({"gesture": GameTypes.Gesture.ROCK, "used": false, "hidden": false})
	for _i in range(enemy_def.scissors_count):
		bag.append({"gesture": GameTypes.Gesture.SCISSORS, "used": false, "hidden": false})
	for _i in range(enemy_def.paper_count):
		bag.append({"gesture": GameTypes.Gesture.PAPER, "used": false, "hidden": false})
	if enemy_def.id == "gambler":
		var bonus_g := rng.randi_range(0, 2) as GameTypes.Gesture
		bag.append({"gesture": bonus_g, "used": false, "hidden": false})
	for _i in range(enemy_def.mystery_count):
		var rand_g := rng.randi_range(0, 2) as GameTypes.Gesture
		bag.append({"gesture": rand_g, "used": false, "hidden": true})

	if enemy_def.id == "magician":
		_apply_magician_concealment(2 if magician_phase_two else 1)
	elif has_curse("fog"):
		var half_count := int(floor(float(bag.size()) * 0.5))
		var indices: Array[int] = []
		for i in range(bag.size()):
			if not bag[i]["hidden"]:
				indices.append(i)
		_shuffle_int_array(indices)
		for i in range(mini(half_count, indices.size())):
			bag[indices[i]]["hidden"] = true


func _apply_magician_concealment(target_hidden: int) -> void:
	var desired := clampi(target_hidden, 0, 2)
	var unused_unhidden: Array[int] = []
	var hidden_count := 0
	for i in range(bag.size()):
		if bag[i]["used"]:
			continue
		if bag[i]["hidden"]:
			hidden_count += 1
		else:
			unused_unhidden.append(i)
	var to_hide := maxi(0, desired - hidden_count)
	if to_hide == 0 or unused_unhidden.is_empty():
		return
	_shuffle_int_array(unused_unhidden)
	for i in range(mini(to_hide, unused_unhidden.size())):
		bag[unused_unhidden[i]]["hidden"] = true


func _choose_enemy_slot() -> int:
	var avail := _available_bag_indices()
	if avail.is_empty():
		return -1
	if enemy_def.id == "mimic" and player_last_gesture != -1:
		for idx in avail:
			if bag[idx]["gesture"] == player_last_gesture:
				return idx
	return avail[rng.randi_range(0, avail.size() - 1)]


func _available_bag_indices() -> Array[int]:
	var out: Array[int] = []
	for i in range(bag.size()):
		if not bag[i]["used"]:
			out.append(i)
	return out


func _unlocked_active_fingers(g: GameTypes.Gesture) -> Array[int]:
	var out: Array[int] = []
	for f in GameTypes.active_fingers_for_gesture(g):
		if not is_finger_locked(f):
			out.append(f)
	return out


func _count_open_fingers_left_of(slot_index: int, active_fingers: Array[int]) -> int:
	var count := 0
	for f in active_fingers:
		if f < slot_index:
			count += 1
	return count


## Resolves Cincin Cermin chains to the left without infinite recursion.
func _resolve_ring_slot(slot_index: int) -> Dictionary:
	var cur := slot_index
	var hops := 0
	while cur >= 0 and hops < GameTypes.FINGER_COUNT:
		var slot_data = run_state.ring_slots[cur]
		if slot_data == null:
			return {}
		if slot_data["id"] != "mirror":
			return {"id": slot_data["id"], "slot_ref": slot_data, "source_finger": cur}
		cur -= 1
		hops += 1
	return {}


func _pick_random_unlocked_finger() -> int:
	var unlocked: Array[int] = []
	for f in range(GameTypes.FINGER_COUNT):
		if not is_finger_locked(f):
			unlocked.append(f)
	if unlocked.is_empty():
		return -1
	return unlocked[rng.randi_range(0, unlocked.size() - 1)]


func _tick_temporary_locks() -> void:
	for f in range(GameTypes.FINGER_COUNT):
		if finger_lock_turns[f] > 0:
			finger_lock_turns[f] -= 1


func _shuffle_int_array(arr: Array[int]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
