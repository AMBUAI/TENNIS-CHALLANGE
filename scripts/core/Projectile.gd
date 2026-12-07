extends Node2D
class_name Projectile
## Shared projectile for all 7 special balls, starter ball, and AI counterattacks.
## Uses continuous swept segment-vs-circle collision so fast balls never tunnel.

signal scored_point(proj: Projectile)
signal intercepted_by_opponent(proj: Projectile)
signal hit_player(proj: Projectile, damage: int, is_smash: bool, wave_id: int)
signal dodged_by_player(proj: Projectile, wave_id: int)

var is_player_shot: bool = true
var ball_type: int = GameConfig.BallType.STANDARD
var is_smash: bool = false
var damage: int = 0
var speed: float = 520.0
var direction: Vector2 = Vector2.UP
var will_score: bool = false
var thunder_ai_tracks: bool = true
var wave_id: int = -1
var has_resolved: bool = false

# Special ball state
var is_split_child: bool = false
var _has_split: bool = false
var _flight_time: float = 0.0
var _curve_phase: float = 1.0
var is_currently_invisible: bool = false
var hit_radius: float = 11.0

var _sprite: Sprite2D
var _trail: PackedVector2Array = PackedVector2Array()
var _trail_color: Color = Color.WHITE
var _player_ref: PlayerController
var _opponent_ref: Node2D
var _parent_container: Node2D

func configure_player_shot(
	p_ball_type: int,
	p_origin: Vector2,
	p_dir: Vector2,
	p_will_score: bool,
	p_thunder_tracks: bool,
	p_player: PlayerController,
	p_opponent: Node2D,
	p_container: Node2D,
	p_split_child: bool = false
) -> void:
	is_player_shot = true
	ball_type = p_ball_type
	will_score = p_will_score
	thunder_ai_tracks = p_thunder_tracks
	_player_ref = p_player
	_opponent_ref = p_opponent
	_parent_container = p_container
	is_split_child = p_split_child
	global_position = p_origin
	direction = p_dir.normalized()

	var data: Dictionary = GameConfig.BALL_DATA[ball_type]
	speed = float(data["speed"])
	_trail_color = data["color"]
	_curve_phase = 1.0 if p_dir.x >= 0.0 else -1.0
	_setup_visual(data["icon"], 1.1)

func configure_counterattack(
	p_origin: Vector2,
	p_dir: Vector2,
	p_speed: float,
	p_is_smash: bool,
	p_wave_id: int,
	p_player: PlayerController
) -> void:
	is_player_shot = false
	is_smash = p_is_smash
	damage = GameConfig.SMASH_COUNTER_DAMAGE if p_is_smash else GameConfig.NORMAL_COUNTER_DAMAGE
	speed = p_speed
	wave_id = p_wave_id
	_player_ref = p_player
	global_position = p_origin
	direction = p_dir.normalized()
	hit_radius = 13.0 if p_is_smash else 11.0
	_trail_color = Color(1.0, 0.25, 0.15) if p_is_smash else Color(0.96, 0.35, 0.30)
	var tex_path := "res://assets/sprites/ball_smash.png" if p_is_smash else "res://assets/sprites/ball_counter.png"
	_setup_visual(tex_path, 1.25 if p_is_smash else 1.05)

func _setup_visual(tex_path: String, scale_val: float) -> void:
	_sprite = Sprite2D.new()
	if ResourceLoader.exists(tex_path):
		_sprite.texture = load(tex_path)
	_sprite.scale = Vector2(scale_val, scale_val)
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	if has_resolved:
		return

	_flight_time += delta
	var prev_pos := global_position
	var step := _compute_velocity(delta) * delta
	global_position += step

	# Keep trail concise and non-obscuring
	_trail.append(global_position)
	if _trail.size() > (10 if is_smash or ball_type == GameConfig.BallType.FAST or ball_type == GameConfig.BallType.THUNDER else 7):
		_trail.remove_at(0)

	if is_player_shot:
		_process_player_shot(prev_pos, global_position)
	else:
		_process_counterattack(prev_pos, global_position)

	queue_redraw()

func _compute_velocity(_delta: float) -> Vector2:
	if not is_player_shot:
		return direction * speed

	match ball_type:
		GameConfig.BallType.CURVE:
			# Lateral sinusoidal curve
			var lateral := Vector2(-direction.y, direction.x) * cos(_flight_time * 7.5) * 240.0 * _curve_phase
			return direction * speed + lateral
		GameConfig.BallType.SLOW:
			# Decelerates slightly after crossing the net to disrupt timing
			var slow_mult := 0.78 if global_position.y < GameConfig.NET_Y else 1.0
			return direction * (speed * slow_mult)
		GameConfig.BallType.GHOST:
			# Disappears during mid-flight (gameplay mechanic: AI loses tracking)
			var progress := inverse_lerp(GameConfig.PLAYER_BOUNDS.position.y, GameConfig.OPPONENT_BOUNDS.position.y, global_position.y)
			is_currently_invisible = (progress > 0.25 and progress < 0.72)
			if _sprite:
				_sprite.modulate.a = 0.12 if is_currently_invisible else 1.0
			return direction * speed
		GameConfig.BallType.RIPPER:
			# Normally invisible to opponent, eerie shimmer for player
			is_currently_invisible = true
			if _sprite:
				_sprite.modulate.a = 0.65 + 0.25 * sin(_flight_time * 18.0)
			return direction * speed
		_:
			return direction * speed

func _process_player_shot(prev_pos: Vector2, cur_pos: Vector2) -> void:
	# Split Ball splits near the net/opponent into two diverging trajectories
	if ball_type == GameConfig.BallType.SPLIT and not is_split_child and not _has_split and cur_pos.y <= GameConfig.NET_Y - 25.0:
		_has_split = true
		_spawn_split_twin()

	# Check if ball scored (passed baseline)
	if cur_pos.y <= GameConfig.COURT_TOP - 14.0:
		has_resolved = true
		if will_score or (ball_type == GameConfig.BallType.THUNDER and not thunder_ai_tracks and GameConfig.thunder_untracked_awards_point):
			scored_point.emit(self)
		else:
			intercepted_by_opponent.emit(self)
		queue_free()
		return

	# If shot is NOT destined to score, opponent can intercept it once it reaches their court zone
	if not will_score and _opponent_ref != null and is_instance_valid(_opponent_ref):
		if ball_type == GameConfig.BallType.THUNDER and not thunder_ai_tracks:
			return # AI failed the 50% tracking roll; ball flies past
		if swept_circle_hit(prev_pos, cur_pos, _opponent_ref.global_position, 26.0 + hit_radius):
			has_resolved = true
			intercepted_by_opponent.emit(self)
			queue_free()
			return

func _spawn_split_twin() -> void:
	if _parent_container == null:
		return
	# Diverge current ball left, spawn twin diverging right (visual + dual-path pressure)
	var base_dir := direction
	direction = base_dir.rotated(-0.22).normalized()
	var twin := Projectile.new()
	twin.configure_player_shot(
		ball_type,
		global_position,
		base_dir.rotated(0.22).normalized(),
		false, # Only primary ball resolves scoring/state so Split Ball never awards 2 points
		true,
		_player_ref,
		_opponent_ref,
		_parent_container,
		true
	)
	_parent_container.add_child(twin)
	# Twin auto-cleans up at baseline without double-triggering state
	twin.intercepted_by_opponent.connect(func(_p): pass)
	twin.scored_point.connect(func(_p): pass)

func _process_counterattack(prev_pos: Vector2, cur_pos: Vector2) -> void:
	if _player_ref != null and is_instance_valid(_player_ref):
		if swept_circle_hit(prev_pos, cur_pos, _player_ref.global_position, _player_ref.hit_radius + hit_radius):
			has_resolved = true
			hit_player.emit(self, damage, is_smash, wave_id)
			queue_free()
			return

	if cur_pos.y >= GameConfig.COURT_BOTTOM + 24.0:
		has_resolved = true
		dodged_by_player.emit(self, wave_id)
		queue_free()

## Continuous swept segment-to-circle collision check.
static func swept_circle_hit(seg_a: Vector2, seg_b: Vector2, center: Vector2, radius: float) -> bool:
	var ab := seg_b - seg_a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return seg_a.distance_squared_to(center) <= radius * radius
	var t := clampf((center - seg_a).dot(ab) / len_sq, 0.0, 1.0)
	var closest := seg_a + ab * t
	return closest.distance_squared_to(center) <= radius * radius

func _draw() -> void:
	if _trail.size() >= 2:
		for i in range(_trail.size() - 1):
			var alpha := float(i + 1) / float(_trail.size()) * 0.42
			var p1 := to_local(_trail[i])
			var p2 := to_local(_trail[i + 1])
			var w := (6.0 if is_smash else 4.0) * (float(i + 1) / float(_trail.size()))
			draw_line(p1, p2, Color(_trail_color.r, _trail_color.g, _trail_color.b, alpha), w)

	# Subtle lightning aura for Thunder Ball
	if ball_type == GameConfig.BallType.THUNDER and is_player_shot:
		var jitter := Vector2(sin(_flight_time * 45.0) * 6.0, cos(_flight_time * 52.0) * 6.0)
		draw_line(Vector2.ZERO, jitter, Color(1.0, 0.98, 0.55, 0.8), 2.0)
		draw_line(Vector2.ZERO, -jitter, Color(0.6, 0.9, 1.0, 0.7), 2.0)
