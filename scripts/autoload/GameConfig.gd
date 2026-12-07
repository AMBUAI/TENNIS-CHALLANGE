extends Node
## Central configuration for Tennis Challenge: ball definitions, probabilities,
## match rules, and tunable Elite Champion AI parameters.

enum BallType {
	STANDARD = 0,
	CURVE = 1,
	SLOW = 2,
	FAST = 3,
	SPLIT = 4,
	GHOST = 5,
	THUNDER = 6,
	RIPPER = 7,
}

const STARTING_HP: int = 100
const TENNIS_POINTS := [0, 15, 30, 40]
const GAMES_TO_WIN_MATCH: int = 2
const NORMAL_COUNTER_DAMAGE: int = 10
const SMASH_COUNTER_DAMAGE: int = 10
const NORMAL_COUNTER_PROBABILITY: float = 0.80
const SMASH_COUNTER_PROBABILITY: float = 0.20

## Configurable Thunder Ball tracking limitation (separate from its 25% scoring chance).
@export var thunder_ai_track_chance: float = 0.50
## Configurable outcome when AI fails to track a Thunder Ball.
@export var thunder_untracked_awards_point: bool = true

## Tunable Elite Tournament Champion AI parameters.
@export var ai_reaction_delay: float = 0.015
@export var ai_move_speed: float = 920.0
@export var ai_dive_speed: float = 1550.0
@export var ai_prediction_accuracy: float = 0.98
@export var ai_smash_windup_time: float = 0.24
@export var ai_normal_windup_time: float = 0.10

## Court geometry in world coordinates (centered in 1280x720 landscape viewport).
const COURT_LEFT: float = 190.0
const COURT_RIGHT: float = 1050.0
const COURT_TOP: float = 92.0
const COURT_BOTTOM: float = 684.0
const NET_Y: float = 388.0

## Playable boundaries (keep units inside their respective court halves).
const PLAYER_BOUNDS := Rect2(215.0, 422.0, 810.0, 236.0)
const OPPONENT_BOUNDS := Rect2(215.0, 114.0, 810.0, 236.0)

const BALL_DATA := {
	BallType.STANDARD: {
		"id": "standard",
		"name": "Standard",
		"abbrev": "STD",
		"unlock_req": 0,
		"cooldown_throws": 0,
		"score_chance": 0.05,
		"speed": 520.0,
		"color": Color(0.84, 0.92, 0.20),
		"icon": "res://assets/sprites/ball_standard.png",
		"desc": "Starter ball (5% score)",
	},
	BallType.CURVE: {
		"id": "curve",
		"name": "Curve Ball",
		"abbrev": "CRV",
		"unlock_req": 1,
		"cooldown_throws": 3,
		"score_chance": 0.05,
		"speed": 500.0,
		"color": Color(0.18, 0.78, 0.94),
		"icon": "res://assets/sprites/ball_curve.png",
		"desc": "Dodge 1: Curved arc (5%)",
	},
	BallType.SLOW: {
		"id": "slow",
		"name": "Slow Ball",
		"abbrev": "SLW",
		"unlock_req": 1,
		"cooldown_throws": 3,
		"score_chance": 0.05,
		"speed": 265.0,
		"color": Color(0.30, 0.47, 0.92),
		"icon": "res://assets/sprites/ball_slow.png",
		"desc": "Dodge 1: Slow timing (5%)",
	},
	BallType.FAST: {
		"id": "fast",
		"name": "Fast Ball",
		"abbrev": "FST",
		"unlock_req": 2,
		"cooldown_throws": 4,
		"score_chance": 0.10,
		"speed": 820.0,
		"color": Color(1.0, 0.51, 0.14),
		"icon": "res://assets/sprites/ball_fast.png",
		"desc": "Dodge 2: High speed (10%)",
	},
	BallType.SPLIT: {
		"id": "split",
		"name": "Split Ball",
		"abbrev": "SPL",
		"unlock_req": 2,
		"cooldown_throws": 4,
		"score_chance": 0.10,
		"speed": 540.0,
		"color": Color(0.22, 0.86, 0.49),
		"icon": "res://assets/sprites/ball_split.png",
		"desc": "Dodge 2: Dual path (10%)",
	},
	BallType.GHOST: {
		"id": "ghost",
		"name": "Ghost Ball",
		"abbrev": "GHS",
		"unlock_req": 2,
		"cooldown_throws": 4,
		"score_chance": 0.10,
		"speed": 540.0,
		"color": Color(0.69, 0.45, 1.0),
		"icon": "res://assets/sprites/ball_ghost.png",
		"desc": "Dodge 2: Vanishes mid-flight (10%)",
	},
	BallType.THUNDER: {
		"id": "thunder",
		"name": "Thunder Ball",
		"abbrev": "THD",
		"unlock_req": 3,
		"cooldown_throws": 5,
		"score_chance": 0.25,
		"speed": 980.0,
		"color": Color(1.0, 0.86, 0.16),
		"icon": "res://assets/sprites/ball_thunder.png",
		"desc": "Dodge 3: Extreme speed (25%)",
	},
	BallType.RIPPER: {
		"id": "ripper",
		"name": "The Ripper",
		"abbrev": "RPR",
		"unlock_req": 5,
		"cooldown_throws": 5,
		"score_chance": 0.80,
		"speed": 880.0,
		"color": Color(0.88, 0.14, 0.27),
		"icon": "res://assets/sprites/ball_ripper.png",
		"desc": "Dodge 5: 80% score, 20% Smash!",
	},
}

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

func roll_probability(chance: float) -> bool:
	return _rng.randf() < chance

func roll_scoring_check(ball_type: int) -> bool:
	var data: Dictionary = BALL_DATA.get(ball_type, BALL_DATA[BallType.STANDARD])
	return roll_probability(float(data["score_chance"]))

## Stage 2 counterattack roll for non-Ripper balls (independent 80% normal / 20% smash).
func roll_counterattack_is_smash(ball_type: int) -> bool:
	if ball_type == BallType.RIPPER:
		# The Ripper's 20% failure ALWAYS triggers a guaranteed smash.
		return true
	return roll_probability(SMASH_COUNTER_PROBABILITY)

func roll_thunder_ai_can_track() -> bool:
	return roll_probability(thunder_ai_track_chance)

func randf_range(a: float, b: float) -> float:
	return _rng.randf_range(a, b)

func randi_range(a: int, b: int) -> int:
	return _rng.randi_range(a, b)
