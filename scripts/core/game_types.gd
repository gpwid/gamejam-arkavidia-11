class_name GameTypes
extends RefCounted

## Shared enums and pure rule helpers for BARE HANDS.

enum Gesture {
	ROCK = 0,
	SCISSORS = 1,
	PAPER = 2,
}

enum Outcome {
	WIN = 0,
	DRAW = 1,
	LOSE = 2,
}

enum TriangleMode {
	NORMAL = 0,
	INVERTED = 1,
}

enum Finger {
	THUMB = 0,
	INDEX = 1,
	MIDDLE = 2,
	RING = 3,
	PINKY = 4,
}

enum EncounterType {
	NORMAL = 0,
	ELITE = 1,
	BOSS = 2,
}

enum RingCategory {
	FLAT,
	ECONOMY,
	SCALING,
	TRIGGER,
	ADD_MULT,
	MUL_MULT,
	TACTICAL,
}

const FINGER_COUNT := 5
const MAX_LIVES := 3
const LIFE_MAX_HP := 60
const BASE_GESTURE_DAMAGE := 15
const UPGRADE_GESTURE_AMOUNT := 10
const ROCK_KNUCKLE_EFFECTIVENESS := 0.75
const SOFT_CAP_ROCK_RING_MULT := 3.0
const SOFT_CAP_PAPER_RING_MULT := 6.0
const SOFT_CAP_SCISSORS_RING_MULT := 6.0


static func gesture_name(g: Gesture) -> String:
	match g:
		Gesture.ROCK:
			return "Batu"
		Gesture.SCISSORS:
			return "Gunting"
		Gesture.PAPER:
			return "Kertas"
	return "?"


static func finger_name(f: int) -> String:
	match f:
		Finger.THUMB:
			return "Jempol"
		Finger.INDEX:
			return "Telunjuk"
		Finger.MIDDLE:
			return "Tengah"
		Finger.RING:
			return "Manis"
		Finger.PINKY:
			return "Kelingking"
	return "?"


## Returns which finger indices can trigger rings for the given gesture (Rock uses Index & Middle Knuckle slots).
static func active_fingers_for_gesture(g: Gesture) -> Array[int]:
	match g:
		Gesture.ROCK:
			return [Finger.INDEX, Finger.MIDDLE]
		Gesture.SCISSORS:
			return [Finger.INDEX, Finger.MIDDLE]
		Gesture.PAPER:
			return [Finger.THUMB, Finger.INDEX, Finger.MIDDLE, Finger.RING, Finger.PINKY]
	return []


## Trigger multiplier per active finger slot for the given gesture and resolved ring category.
static func ring_trigger_count(g: Gesture, cat: RingCategory) -> int:
	if g == Gesture.SCISSORS and (cat == RingCategory.FLAT or cat == RingCategory.ADD_MULT):
		return 2
	return 1


## Legacy helper preserving gesture-level trigger count for flat/additive bursts (Scissors = 2x).
static func finger_trigger_count(g: Gesture) -> int:
	return 2 if g == Gesture.SCISSORS else 1


## Numerical effectiveness scale for equipped rings when played by the given gesture.
static func ring_effectiveness_scale(g: Gesture) -> float:
	return ROCK_KNUCKLE_EFFECTIVENESS if g == Gesture.ROCK else 1.0


## Ring multiplier soft cap threshold for the given gesture.
static func ring_multiplier_soft_cap(g: Gesture) -> float:
	match g:
		Gesture.ROCK:
			return SOFT_CAP_ROCK_RING_MULT
		Gesture.SCISSORS:
			return SOFT_CAP_SCISSORS_RING_MULT
		_:
			return SOFT_CAP_PAPER_RING_MULT


## Applies smooth diminishing returns above the gesture's ring multiplier soft cap without hard-discarding excess.
static func apply_ring_multiplier_soft_cap(raw_mult: float, g: Gesture) -> float:
	var cap := ring_multiplier_soft_cap(g)
	if raw_mult <= cap:
		return raw_mult
	var excess := raw_mult - cap
	return cap + 1.5 * (sqrt(1.0 + excess) - 1.0)


## Resolves player vs enemy gesture under the Law Triangle and overrides.
static func resolve_clash(
	player_g: Gesture,
	enemy_g: Gesture,
	triangle: TriangleMode,
	broken_pair: Array = [],
	rock_beats_rock: bool = false
) -> Outcome:
	if player_g == enemy_g:
		if rock_beats_rock and player_g == Gesture.ROCK:
			return Outcome.WIN
		return Outcome.DRAW

	if broken_pair.size() == 2:
		if (player_g == broken_pair[0] and enemy_g == broken_pair[1]) or (player_g == broken_pair[1] and enemy_g == broken_pair[0]):
			return Outcome.DRAW

	var normal_win := (
		(player_g == Gesture.ROCK and enemy_g == Gesture.SCISSORS)
		or (player_g == Gesture.SCISSORS and enemy_g == Gesture.PAPER)
		or (player_g == Gesture.PAPER and enemy_g == Gesture.ROCK)
	)
	if triangle == TriangleMode.INVERTED:
		return Outcome.LOSE if normal_win else Outcome.WIN
	return Outcome.WIN if normal_win else Outcome.LOSE
