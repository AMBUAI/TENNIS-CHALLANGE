extends Node
class_name UnlockManager
## Tracks simultaneous dodge windows and permanent match-scoped ball unlocks.
## Prevents duplicate unlocks, repeated notifications, and counting unrelated dodges.

signal ball_unlocked(ball_type: int, ball_name: String)
signal dodge_wave_resolved(dodged_count: int)

var unlocked_balls: Dictionary = {}
var _waves: Dictionary = {} # wave_id -> { "total": int, "dodged": int, "hit": int, "resolved": int }

func _ready() -> void:
	reset()

func reset() -> void:
	unlocked_balls.clear()
	_waves.clear()
	unlocked_balls[GameConfig.BallType.STANDARD] = true
	for bt in GameConfig.BALL_DATA:
		if bt != GameConfig.BallType.STANDARD:
			unlocked_balls[bt] = false

func is_unlocked(ball_type: int) -> bool:
	return unlocked_balls.get(ball_type, false)

func register_wave(wave_id: int, ball_count: int) -> void:
	_waves[wave_id] = {
		"total": ball_count,
		"dodged": 0,
		"hit": 0,
		"resolved": 0,
	}

func record_projectile_dodged(wave_id: int) -> void:
	if not _waves.has(wave_id):
		return
	var w: Dictionary = _waves[wave_id]
	w["dodged"] += 1
	w["resolved"] += 1
	_check_wave_complete(wave_id)

func record_projectile_hit(wave_id: int) -> void:
	if not _waves.has(wave_id):
		return
	var w: Dictionary = _waves[wave_id]
	w["hit"] += 1
	w["resolved"] += 1
	_check_wave_complete(wave_id)

func _check_wave_complete(wave_id: int) -> void:
	var w: Dictionary = _waves[wave_id]
	if w["resolved"] < w["total"]:
		return
	var dodged: int = w["dodged"]
	_waves.erase(wave_id)
	if dodged > 0:
		dodge_wave_resolved.emit(dodged)
		apply_simultaneous_dodge_count(dodged)

## Evaluates simultaneous dodges from a single attack window against unlock thresholds.
func apply_simultaneous_dodge_count(simultaneous_dodges: int) -> Array[int]:
	var newly_unlocked: Array[int] = []
	var order := [
		GameConfig.BallType.CURVE,
		GameConfig.BallType.SLOW,
		GameConfig.BallType.FAST,
		GameConfig.BallType.SPLIT,
		GameConfig.BallType.GHOST,
		GameConfig.BallType.THUNDER,
		GameConfig.BallType.RIPPER,
	]
	for bt in order:
		if unlocked_balls.get(bt, false):
			continue
		var req: int = int(GameConfig.BALL_DATA[bt]["unlock_req"])
		if simultaneous_dodges >= req:
			unlocked_balls[bt] = true
			newly_unlocked.append(bt)
			ball_unlocked.emit(bt, str(GameConfig.BALL_DATA[bt]["name"]))
	return newly_unlocked
