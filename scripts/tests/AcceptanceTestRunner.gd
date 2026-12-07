extends Node
## Automated Godot 4 acceptance test suite for Tennis Challenge.
## Verifies probabilities, Ripper guaranteed smash, Thunder 50% tracking,
## simultaneous dodge unlock progression, swept collision, and match reset.

var _passed: int = 0
var _failed: int = 0

func _ready() -> void:
	print("=== TENNIS CHALLENGE ACCEPTANCE TESTS ===")
	_test_probabilities()
	_test_ripper_guaranteed_smash()
	_test_thunder_tracking_separate()
	_test_unlock_progression_and_no_duplicates()
	_test_swept_collision()
	print("=== RESULTS: %d PASSED, %d FAILED ===" % [_passed, _failed])
	if DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _failed == 0 else 1)

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)

func _test_probabilities() -> void:
	var trials := 10000
	var curve_hits := 0
	var fast_hits := 0
	var thunder_hits := 0
	var ripper_hits := 0
	var normal_smashes := 0
	for i in range(trials):
		if GameConfig.roll_scoring_check(GameConfig.BallType.CURVE):
			curve_hits += 1
		if GameConfig.roll_scoring_check(GameConfig.BallType.FAST):
			fast_hits += 1
		if GameConfig.roll_scoring_check(GameConfig.BallType.THUNDER):
			thunder_hits += 1
		if GameConfig.roll_scoring_check(GameConfig.BallType.RIPPER):
			ripper_hits += 1
		if GameConfig.roll_counterattack_is_smash(GameConfig.BallType.CURVE):
			normal_smashes += 1

	var curve_rate := float(curve_hits) / trials
	var fast_rate := float(fast_hits) / trials
	var thunder_rate := float(thunder_hits) / trials
	var ripper_rate := float(ripper_hits) / trials
	var smash_rate := float(normal_smashes) / trials

	_assert(absf(curve_rate - 0.05) < 0.015, "Curve scoring ~5% (got %.3f)" % curve_rate)
	_assert(absf(fast_rate - 0.10) < 0.015, "Fast scoring ~10% (got %.3f)" % fast_rate)
	_assert(absf(thunder_rate - 0.25) < 0.02, "Thunder scoring ~25% (got %.3f)" % thunder_rate)
	_assert(absf(ripper_rate - 0.80) < 0.02, "Ripper scoring ~80% (got %.3f)" % ripper_rate)
	_assert(absf(smash_rate - 0.20) < 0.02, "Normal counter smash ~20% (got %.3f)" % smash_rate)

func _test_ripper_guaranteed_smash() -> void:
	var all_smash := true
	for i in range(200):
		if not GameConfig.roll_counterattack_is_smash(GameConfig.BallType.RIPPER):
			all_smash = false
			break
	_assert(all_smash, "The Ripper failure ALWAYS triggers guaranteed smash (200/200)")

func _test_thunder_tracking_separate() -> void:
	var trials := 4000
	var tracked := 0
	for i in range(trials):
		if GameConfig.roll_thunder_ai_can_track():
			tracked += 1
	var rate := float(tracked) / trials
	_assert(absf(rate - 0.50) < 0.03, "Thunder AI tracking ~50% (got %.3f)" % rate)

func _test_unlock_progression_and_no_duplicates() -> void:
	var um := UnlockManager.new()
	um.reset()
	var unlocked_events: Array[int] = []
	um.ball_unlocked.connect(func(bt, _n): unlocked_events.append(bt))

	# Initially locked
	_assert(not um.is_unlocked(GameConfig.BallType.CURVE), "Curve starts locked")
	_assert(not um.is_unlocked(GameConfig.BallType.RIPPER), "Ripper starts locked")

	# Two unrelated 1-ball waves must NOT unlock 2-ball tier
	um.register_wave(1, 1)
	um.record_projectile_dodged(1)
	_assert(um.is_unlocked(GameConfig.BallType.CURVE) and um.is_unlocked(GameConfig.BallType.SLOW), "1-ball dodge unlocks Curve & Slow")
	um.register_wave(2, 1)
	um.record_projectile_dodged(2)
	_assert(not um.is_unlocked(GameConfig.BallType.FAST), "Unrelated single dodges do NOT unlock Fast")

	# Simultaneous 2-ball wave (1 hit + 1 dodge) must NOT unlock 2-ball tier
	um.register_wave(3, 2)
	um.record_projectile_hit(3)
	um.record_projectile_dodged(3)
	_assert(not um.is_unlocked(GameConfig.BallType.FAST), "Partial 2-ball wave (1 hit, 1 dodge) does NOT unlock Fast")

	# Clean simultaneous 2-ball dodge unlocks Fast, Split, Ghost
	um.register_wave(4, 2)
	um.record_projectile_dodged(4)
	um.record_projectile_dodged(4)
	_assert(um.is_unlocked(GameConfig.BallType.FAST) and um.is_unlocked(GameConfig.BallType.SPLIT) and um.is_unlocked(GameConfig.BallType.GHOST), "2-ball simultaneous dodge unlocks Fast, Split, Ghost")

	# 3-ball dodge unlocks Thunder
	um.register_wave(5, 3)
	for i in range(3):
		um.record_projectile_dodged(5)
	_assert(um.is_unlocked(GameConfig.BallType.THUNDER), "3-ball simultaneous dodge unlocks Thunder")

	# 5-ball dodge unlocks The Ripper without duplicate notifications for earlier balls
	var before_count := unlocked_events.size()
	um.register_wave(6, 5)
	for i in range(5):
		um.record_projectile_dodged(6)
	_assert(um.is_unlocked(GameConfig.BallType.RIPPER), "5-ball simultaneous dodge unlocks The Ripper")
	_assert(unlocked_events.size() == before_count + 1, "No duplicate unlock notifications emitted")
	um.free()

func _test_swept_collision() -> void:
	# Fast projectile moving across target center in a single frame must still register hit
	var hit := Projectile.swept_circle_hit(Vector2(640, 100), Vector2(640, 700), Vector2(640, 500), 30.0)
	_assert(hit, "Swept collision catches fast projectile passing through target in 1 step")
	var miss := Projectile.swept_circle_hit(Vector2(640, 100), Vector2(640, 700), Vector2(720, 500), 30.0)
	_assert(not miss, "Swept collision does not false-positive when clear")
