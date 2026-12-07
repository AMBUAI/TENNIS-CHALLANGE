extends Node2D
class_name MatchManager
## Centralized match state machine & coordinator for Tennis Challenge.
## Coordinates attack resolution, HP/damage, scoring, simultaneous dodge waves, and match end.

enum MatchState {
	READY_TO_ATTACK,
	PLAYER_SHOT_IN_FLIGHT,
	OPPONENT_PREPARING_COUNTER,
	COUNTERATTACK_IN_FLIGHT,
	POINT_RESOLUTION,
	MATCH_VICTORY,
	MATCH_DEFEAT,
	PAUSED,
}

signal state_changed(new_state: int)
signal match_ended(victory: bool, final_score: int, final_hp: int)

var state: int = MatchState.READY_TO_ATTACK
var player_hp: int = GameConfig.STARTING_HP
var point_index: int = 0
var games_won: int = 0
var _cooldowns: Dictionary = {}

var _next_wave_id: int = 1
var _active_counter_balls: int = 0
var _active_player_ball_type: int = GameConfig.BallType.STANDARD

var court: Court
var player: PlayerController
var opponent: OpponentAI
var unlock_manager: UnlockManager
var projectile_layer: Node2D
var vfx_layer: Node2D
var hud: MatchHUD
var sidebar: BallSidebar
var joystick: VirtualJoystick
var throw_btn: Button

func initialize(
	p_court: Court,
	p_player: PlayerController,
	p_opponent: OpponentAI,
	p_unlock: UnlockManager,
	p_proj_layer: Node2D,
	p_vfx_layer: Node2D,
	p_hud: MatchHUD,
	p_sidebar: BallSidebar,
	p_joystick: VirtualJoystick,
	p_throw_btn: Button
) -> void:
	court = p_court
	player = p_player
	opponent = p_opponent
	unlock_manager = p_unlock
	projectile_layer = p_proj_layer
	vfx_layer = p_vfx_layer
	hud = p_hud
	sidebar = p_sidebar
	joystick = p_joystick
	throw_btn = p_throw_btn

	player.joystick = joystick
	opponent.setup(player)
	sidebar.setup(unlock_manager)

	if not opponent.counterattack_ready.is_connected(_on_opponent_counterattack_ready):
		opponent.counterattack_ready.connect(_on_opponent_counterattack_ready)
	if not opponent.status_changed.is_connected(_on_opponent_status_changed):
		opponent.status_changed.connect(_on_opponent_status_changed)
	if not unlock_manager.ball_unlocked.is_connected(_on_ball_unlocked):
		unlock_manager.ball_unlocked.connect(_on_ball_unlocked)
	if not throw_btn.pressed.is_connected(attempt_throw):
		throw_btn.pressed.connect(attempt_throw)

	reset_match()

func reset_match() -> void:
	get_tree().paused = false
	player_hp = GameConfig.STARTING_HP
	point_index = 0
	games_won = 0
	_cooldowns.clear()
	for bt in GameConfig.BALL_DATA:
		_cooldowns[bt] = 0
	_next_wave_id = 1
	_active_counter_balls = 0
	_active_player_ball_type = GameConfig.BallType.STANDARD

	# Clear all existing projectiles and VFX
	for child in projectile_layer.get_children():
		child.queue_free()
	for child in vfx_layer.get_children():
		child.queue_free()

	unlock_manager.reset()
	player.reset_position()
	opponent.reset_ai()
	sidebar.set_cooldowns(_cooldowns)
	sidebar.select_ball(GameConfig.BallType.STANDARD)
	sidebar.refresh()

	hud.update_hp(player_hp)
	hud.update_tennis_score(games_won, point_index)
	hud.set_opponent_status("CHAMPION: READY", Color(0.75, 0.90, 1.0))

	_set_state(MatchState.READY_TO_ATTACK)

func _set_state(new_state: int) -> void:
	state = new_state
	if throw_btn:
		var can_attack := (state == MatchState.READY_TO_ATTACK)
		throw_btn.disabled = not can_attack
		throw_btn.modulate = Color.WHITE if can_attack else Color(0.55, 0.55, 0.62, 0.75)
	state_changed.emit(state)

func attempt_throw() -> void:
	if state != MatchState.READY_TO_ATTACK:
		return
	var selected := sidebar.get_selected_ball()
	if not unlock_manager.is_unlocked(selected):
		return
	if int(_cooldowns.get(selected, 0)) > 0:
		return

	_active_player_ball_type = selected
	_set_state(MatchState.PLAYER_SHOT_IN_FLIGHT)

	# Decrement active cooldowns on every throw, then apply this ball's 3-5 throw cooldown
	for bt in _cooldowns:
		if int(_cooldowns[bt]) > 0:
			_cooldowns[bt] = int(_cooldowns[bt]) - 1
	var cd_throws := int(GameConfig.BALL_DATA[selected].get("cooldown_throws", 0))
	if cd_throws > 0:
		_cooldowns[selected] = cd_throws
		sidebar.set_cooldowns(_cooldowns)
		sidebar.select_ball(GameConfig.BallType.STANDARD)
	else:
		sidebar.set_cooldowns(_cooldowns)

	var will_score := GameConfig.roll_scoring_check(selected)
	var thunder_tracks := true
	if selected == GameConfig.BallType.THUNDER:
		thunder_tracks = GameConfig.roll_thunder_ai_can_track()

	var proj := Projectile.new()
	proj.configure_player_shot(
		selected,
		player.get_launch_origin(),
		player.get_aim_direction(),
		will_score,
		thunder_tracks,
		player,
		opponent,
		projectile_layer
	)
	proj.scored_point.connect(_on_player_shot_scored)
	proj.intercepted_by_opponent.connect(_on_player_shot_intercepted)
	projectile_layer.add_child(proj)

	player.play_launch_feedback()
	_spawn_burst(player.get_launch_origin(), GameConfig.BALL_DATA[selected]["color"], 8)
	AudioManager.play_sfx("throw")
	opponent.track_outgoing_shot(proj)

func _on_player_shot_scored(proj: Projectile) -> void:
	if state != MatchState.PLAYER_SHOT_IN_FLIGHT:
		return
	_set_state(MatchState.POINT_RESOLUTION)
	point_index += 1
	_spawn_burst(proj.global_position, Color(1.0, 0.92, 0.25), 16)
	AudioManager.play_sfx("score")

	if point_index >= GameConfig.TENNIS_POINTS.size():
		games_won += 1
		if games_won >= GameConfig.GAMES_TO_WIN_MATCH:
			hud.update_tennis_score(games_won, 0)
			hud.show_toast("MATCH WON! CHAMPION DEFEATED!", Color(0.35, 1.0, 0.55))
			_finish_match(true)
			return
		else:
			point_index = 0
			player_hp = GameConfig.STARTING_HP
			opponent.overdrive_mode = true
			hud.update_hp(player_hp)
			hud.update_tennis_score(games_won, point_index)
			hud.show_toast("GAME 1 WON! CHAMPION ENTERS OVERDRIVE!", Color(1.0, 0.52, 0.25))
			await get_tree().create_timer(1.0).timeout
			if state == MatchState.POINT_RESOLUTION:
				hud.set_opponent_status("OVERDRIVE: READY", Color(1.0, 0.52, 0.44))
				_set_state(MatchState.READY_TO_ATTACK)
	else:
		hud.update_tennis_score(games_won, point_index)
		hud.show_toast("ACE! POINT: %d" % GameConfig.TENNIS_POINTS[point_index], Color(0.35, 1.0, 0.55))
		await get_tree().create_timer(0.55).timeout
		if state == MatchState.POINT_RESOLUTION:
			hud.set_opponent_status("OVERDRIVE: READY" if opponent.overdrive_mode else "CHAMPION: READY", Color(0.75, 0.90, 1.0))
			_set_state(MatchState.READY_TO_ATTACK)

func _on_player_shot_intercepted(proj: Projectile) -> void:
	if state != MatchState.PLAYER_SHOT_IN_FLIGHT:
		return
	_set_state(MatchState.OPPONENT_PREPARING_COUNTER)
	_spawn_burst(proj.global_position, Color(0.95, 0.85, 0.55), 8)
	AudioManager.play_sfx("hit_return")
	var is_smash := GameConfig.roll_counterattack_is_smash(_active_player_ball_type)
	opponent.begin_counterattack_windup(is_smash)

func _on_opponent_counterattack_ready(origin: Vector2, targets: Array[Vector2], is_smash: bool) -> void:
	if state != MatchState.OPPONENT_PREPARING_COUNTER:
		return
	_set_state(MatchState.COUNTERATTACK_IN_FLIGHT)

	var wave_id := _next_wave_id
	_next_wave_id += 1
	_active_counter_balls = targets.size()
	unlock_manager.register_wave(wave_id, _active_counter_balls)

	if is_smash:
		AudioManager.play_sfx("smash_hit")
		_spawn_burst(origin, Color(1.0, 0.25, 0.15), 14)
	else:
		AudioManager.play_sfx("hit_return", 1.15)
		_spawn_burst(origin, Color(1.0, 0.70, 0.45), 8)

	var overdrive_boost := 190.0 if opponent.overdrive_mode else 0.0
	var speed_boost := float(point_index) * 22.0 + overdrive_boost
	var base_speed := (860.0 if is_smash else 610.0) + speed_boost
	for target in targets:
		var dir := (target - origin).normalized()
		var cproj := Projectile.new()
		cproj.configure_counterattack(origin, dir, base_speed, is_smash, wave_id, player)
		cproj.hit_player.connect(_on_counter_hit_player)
		cproj.dodged_by_player.connect(_on_counter_dodged_by_player)
		projectile_layer.add_child(cproj)

func _on_counter_hit_player(proj: Projectile, damage: int, is_smash: bool, wave_id: int) -> void:
	player_hp = maxi(0, player_hp - damage)
	hud.update_hp(player_hp)
	player.play_damage_feedback()
	_spawn_burst(proj.global_position, Color(1.0, 0.20, 0.20), 14 if is_smash else 8)
	AudioManager.play_sfx("damage")
	unlock_manager.record_projectile_hit(wave_id)
	_resolve_counter_ball_finished()

	if player_hp <= 0:
		_finish_match(false)

func _on_counter_dodged_by_player(_proj: Projectile, wave_id: int) -> void:
	player.play_dodge_feedback()
	AudioManager.play_sfx("dodge")
	unlock_manager.record_projectile_dodged(wave_id)
	_resolve_counter_ball_finished()

func _resolve_counter_ball_finished() -> void:
	_active_counter_balls = maxi(0, _active_counter_balls - 1)
	if _active_counter_balls == 0 and state == MatchState.COUNTERATTACK_IN_FLIGHT and player_hp > 0:
		hud.set_opponent_status("CHAMPION: READY", Color(0.75, 0.90, 1.0))
		_set_state(MatchState.READY_TO_ATTACK)

func _on_ball_unlocked(_ball_type: int, ball_name: String) -> void:
	AudioManager.play_sfx("unlock")
	hud.show_toast("UNLOCKED: %s!" % ball_name.to_upper(), Color(0.45, 0.95, 1.0))

func _on_opponent_status_changed(status_text: String, color: Color) -> void:
	hud.set_opponent_status(status_text, color)

func _finish_match(victory: bool) -> void:
	_set_state(MatchState.MATCH_VICTORY if victory else MatchState.MATCH_DEFEAT)
	AudioManager.play_sfx("victory" if victory else "defeat")
	match_ended.emit(victory, games_won, player_hp)

func _spawn_burst(pos: Vector2, color: Color, count: int) -> void:
	if vfx_layer == null:
		return
	var particles := CPUParticles2D.new()
	particles.global_position = pos
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = count
	particles.lifetime = 0.35
	particles.spread = 180.0
	particles.initial_velocity_min = 60.0
	particles.initial_velocity_max = 170.0
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	particles.color = color
	if ResourceLoader.exists("res://assets/sprites/particle_pixel.png"):
		particles.texture = load("res://assets/sprites/particle_pixel.png")
	vfx_layer.add_child(particles)
	get_tree().create_timer(0.5).timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)
