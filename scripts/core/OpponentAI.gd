extends Node2D
class_name OpponentAI
## Elite Tournament Champion AI on the far court.
## Predicts shot interception fairly, respects court bounds & ball-specific mechanics,
## and launches deceptive single or multi-ball counterattacks.

signal counterattack_ready(origin: Vector2, targets: Array[Vector2], is_smash: bool)
signal status_changed(status_text: String, color: Color)

var _sprite: Sprite2D
var _target_pos: Vector2
var _patrol_timer: float = 0.0
var _reaction_timer: float = 0.0
var _windup_timer: float = 0.0
var _is_winding_up: bool = false
var _is_diving: bool = false
var _dive_elapsed: float = 0.0
var _dive_duration: float = 0.30
var _dive_start: Vector2 = Vector2.ZERO
var _dive_end: Vector2 = Vector2.ZERO
var _dive_lean: float = 1.0
var _dive_lift: float = 0.0
var overdrive_mode: bool = false
var _pending_smash: bool = false
var _pending_volley_count: int = 1
var _last_known_ball_pos: Vector2 = Vector2.ZERO
var _last_known_ball_dir: Vector2 = Vector2.UP
var _rally_count: int = 0
var _player_ref: PlayerController
var _tracked_shot: Projectile

func _ready() -> void:
	_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://assets/sprites/champion_unit.png"):
		_sprite.texture = load("res://assets/sprites/champion_unit.png")
	_sprite.scale = Vector2(1.18, 1.18)
	add_child(_sprite)
	reset_ai()

func setup(player: PlayerController) -> void:
	_player_ref = player

func reset_ai() -> void:
	var b := GameConfig.OPPONENT_BOUNDS
	global_position = Vector2(b.position.x + b.size.x * 0.5, b.position.y + b.size.y * 0.35)
	_target_pos = global_position
	_patrol_timer = 0.0
	_reaction_timer = 0.0
	_windup_timer = 0.0
	_is_winding_up = false
	_is_diving = false
	_dive_elapsed = 0.0
	_dive_lift = 0.0
	overdrive_mode = false
	_pending_smash = false
	_pending_volley_count = 1
	_rally_count = 0
	_tracked_shot = null
	if _sprite:
		_sprite.modulate = Color.WHITE
		_sprite.scale = Vector2(1.18, 1.18)
	queue_redraw()

func track_outgoing_shot(shot: Projectile) -> void:
	_tracked_shot = shot
	_reaction_timer = GameConfig.ai_reaction_delay
	_last_known_ball_pos = shot.global_position
	_last_known_ball_dir = shot.direction
	status_changed.emit("CHAMPION: TRACKING", Color(0.75, 0.90, 1.0))

func begin_counterattack_windup(is_smash: bool) -> void:
	_tracked_shot = null
	_is_winding_up = true
	_is_diving = false
	_pending_smash = is_smash
	_rally_count += 1
	_pending_volley_count = _choose_volley_count()
	if is_smash:
		_windup_timer = 0.19 if overdrive_mode else GameConfig.ai_smash_windup_time
	else:
		_windup_timer = 0.08 if overdrive_mode else GameConfig.ai_normal_windup_time

	if is_smash:
		AudioManager.play_sfx("smash_windup")
		status_changed.emit("OVERDRIVE: SMASH!" if overdrive_mode else "CHAMPION: SMASH WIND-UP!", Color(1.0, 0.35, 0.25))
	elif _pending_volley_count > 1:
		var prefix := "OVERDRIVE" if overdrive_mode else "CHAMPION"
		status_changed.emit("%s: %d-BALL VOLLEY!" % [prefix, _pending_volley_count], Color(1.0, 0.78, 0.28))
	else:
		status_changed.emit("OVERDRIVE: RETURNING" if overdrive_mode else "CHAMPION: RETURNING", Color(0.95, 0.88, 0.55))
	queue_redraw()

func _choose_volley_count() -> int:
	# Aggressive Elite Champion volleys: mixes 1, 2, 3, and 5-ball barrages (even stronger in Game 2 Overdrive).
	if _rally_count == 1:
		if overdrive_mode:
			return 2
		return 2 if GameConfig.randf_range(0.0, 1.0) < 0.45 else 1
	var boost := 0.22 if overdrive_mode else 0.0
	var roll := GameConfig.randf_range(0.0, 1.0)
	if _rally_count >= 3 and roll < 0.32 + boost:
		return 5
	if _rally_count >= 2 and roll < 0.60 + boost:
		return 3
	if roll < (0.94 if overdrive_mode else 0.88):
		return 2
	return 1

func _physics_process(delta: float) -> void:
	if _is_winding_up:
		_is_diving = false
		_dive_lift = 0.0
		_windup_timer -= delta
		if _sprite:
			var pulse := 1.18 + (0.18 if _pending_smash else 0.08) * absf(sin(_windup_timer * 22.0))
			_sprite.position.y = 0.0
			_sprite.scale = Vector2(pulse, pulse)
			_sprite.rotation = 0.0
			_sprite.modulate = Color(1.0, 0.45, 0.35) if _pending_smash else Color(1.0, 0.92, 0.70)
		queue_redraw()
		if _windup_timer <= 0.0:
			_execute_counterattack()
		return

	if _is_diving:
		_dive_elapsed += delta
		var t := minf(1.0, _dive_elapsed / _dive_duration)
		var ease := 1.0 - pow(1.0 - t, 2.2)
		global_position = _dive_start.lerp(_dive_end, ease)
		_dive_lift = sin(t * PI) * 16.0
		if _sprite:
			_sprite.position.y = -_dive_lift
			_sprite.rotation = _dive_lean * 0.72
			_sprite.scale = Vector2(1.30, 0.82)
		queue_redraw()
		if t >= 1.0:
			_is_diving = false
			_dive_lift = 0.0
			if _sprite:
				_sprite.position.y = 0.0
				_sprite.rotation = 0.0
				_sprite.scale = Vector2(1.18, 1.18)
		return

	if _tracked_shot != null and is_instance_valid(_tracked_shot) and not _tracked_shot.has_resolved:
		_update_interception_target(delta)
	else:
		_tracked_shot = null
		_update_patrol(delta)

	# Move toward target without teleporting, strictly inside opponent bounds
	var to_target := _target_pos - global_position
	var dist := to_target.length()
	if dist > 4.0:
		var base_spd := 1150.0 if overdrive_mode else GameConfig.ai_move_speed
		var step := minf(dist, base_spd * delta)
		global_position += (to_target / dist) * step

	var b := GameConfig.OPPONENT_BOUNDS
	global_position.x = clampf(global_position.x, b.position.x, b.position.x + b.size.x)
	global_position.y = clampf(global_position.y, b.position.y, b.position.y + b.size.y)

func _update_interception_target(delta: float) -> void:
	if _reaction_timer > 0.0:
		_reaction_timer -= delta
		return

	var shot := _tracked_shot
	# Special-ball awareness:
	# - Thunder Ball: 50% tracking limitation
	if shot.ball_type == GameConfig.BallType.THUNDER and not shot.thunder_ai_tracks:
		return
	# - Ghost Ball & The Ripper: lose tracking while invisible
	if shot.is_currently_invisible:
		return

	_last_known_ball_pos = shot.global_position
	_last_known_ball_dir = shot.direction

	# If shot is destined to score, AI still tries to chase but arrives slightly off/late
	var b := GameConfig.OPPONENT_BOUNDS
	var intercept_y := clampf(b.position.y + b.size.y * 0.42, b.position.y, b.position.y + b.size.y)
	var dy := intercept_y - _last_known_ball_pos.y
	var dir_y := _last_known_ball_dir.y
	var predicted_x := _last_known_ball_pos.x
	if absf(dir_y) > 0.05:
		var t := dy / dir_y
		predicted_x += _last_known_ball_dir.x * maxf(0.0, t)

	# Curve Ball anticipation
	if shot.ball_type == GameConfig.BallType.CURVE:
		predicted_x += sin(shot._flight_time * 7.5) * 32.0
	# Slow Ball: hold deeper to avoid premature interception
	elif shot.ball_type == GameConfig.BallType.SLOW:
		intercept_y = b.position.y + b.size.y * 0.25

	if shot.will_score:
		# Fair miss offset when shot is a scoring ace
		var miss_side := 75.0 if predicted_x < b.position.x + b.size.x * 0.5 else -75.0
		predicted_x += miss_side

	_target_pos = Vector2(
		clampf(predicted_x, b.position.x, b.position.x + b.size.x),
		intercept_y
	)
	var dist_to_intercept := global_position.distance_to(_target_pos)
	if not shot.will_score and not _is_diving and dist_to_intercept > 85.0 and shot.global_position.y < GameConfig.NET_Y + 95.0:
		_is_diving = true
		_dive_elapsed = 0.0
		_dive_duration = clampf(dist_to_intercept / 1500.0, 0.18, 0.34)
		_dive_start = global_position
		_dive_end = _target_pos
		_dive_lean = 1.0 if _target_pos.x >= global_position.x else -1.0

func _update_patrol(delta: float) -> void:
	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		_patrol_timer = GameConfig.randf_range(0.65, 1.35)
		var b := GameConfig.OPPONENT_BOUNDS
		_target_pos = Vector2(
			GameConfig.randf_range(b.position.x + 80.0, b.position.x + b.size.x - 80.0),
			GameConfig.randf_range(b.position.y + 30.0, b.position.y + b.size.y - 45.0)
		)

func _execute_counterattack() -> void:
	_is_winding_up = false
	if _sprite:
		_sprite.modulate = Color.WHITE
		_sprite.scale = Vector2(1.18, 1.18)
	queue_redraw()

	var origin := global_position + Vector2(0, 26)
	var targets: Array[Vector2] = []
	var player_pos := _player_ref.global_position if _player_ref != null else Vector2(640, 560)
	var aim_lead := _player_ref.aim_x * 140.0 if _player_ref != null else 0.0
	var lead_x := player_pos.x + aim_lead
	var b := GameConfig.PLAYER_BOUNDS

	if _pending_volley_count == 1:
		var aim_jitter := GameConfig.randf_range(-35.0, 35.0)
		targets.append(Vector2(clampf(lead_x + aim_jitter, b.position.x, b.position.x + b.size.x), GameConfig.COURT_BOTTOM + 30.0))
	else:
		# Spread multi-ball barrage across player's court so skillful dodging avoids all of them
		var center_x := clampf(lead_x + GameConfig.randf_range(-25.0, 25.0), b.position.x + 110.0, b.position.x + b.size.x - 110.0)
		var spread := 88.0 if _pending_volley_count <= 3 else 74.0
		var half := float(_pending_volley_count - 1) * 0.5
		for i in range(_pending_volley_count):
			var offset := (float(i) - half) * spread + GameConfig.randf_range(-14.0, 14.0)
			var tx := clampf(center_x + offset, GameConfig.COURT_LEFT + 30.0, GameConfig.COURT_RIGHT - 30.0)
			targets.append(Vector2(tx, GameConfig.COURT_BOTTOM + 30.0))

	counterattack_ready.emit(origin, targets, _pending_smash)

func _draw() -> void:
	if _is_winding_up and _pending_smash:
		draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 24, Color(1.0, 0.25, 0.15, 0.85), 3.0)
