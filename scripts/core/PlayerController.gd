extends Node2D
class_name PlayerController
## Player-controlled tennis-ball launcher unit on the near court.
## Moves via VirtualJoystick within legal court bounds and aims toward far court.

@export var move_speed: float = 470.0
@export var hit_radius: float = 19.0

var joystick: VirtualJoystick
var aim_x: float = 0.0
var _sprite: Sprite2D
var _flash_timer: float = 0.0
var _recoil_offset: float = 0.0
var _dodge_ring_alpha: float = 0.0

func _ready() -> void:
	_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://assets/sprites/player_unit.png"):
		_sprite.texture = load("res://assets/sprites/player_unit.png")
	_sprite.scale = Vector2(1.15, 1.15)
	add_child(_sprite)
	reset_position()

func reset_position() -> void:
	var b := GameConfig.PLAYER_BOUNDS
	global_position = Vector2(b.position.x + b.size.x * 0.5, b.position.y + b.size.y * 0.65)
	aim_x = 0.0
	_flash_timer = 0.0
	_recoil_offset = 0.0
	_dodge_ring_alpha = 0.0
	if _sprite:
		_sprite.modulate = Color.WHITE
		_sprite.rotation = 0.0

func _physics_process(delta: float) -> void:
	var input_vec := Vector2.ZERO
	if joystick != null:
		input_vec = joystick.output

	if input_vec.length() > 0.01:
		global_position += input_vec * move_speed * delta
		aim_x = lerpf(aim_x, clampf(input_vec.x * 0.55, -0.55, 0.55), 8.0 * delta)
	else:
		aim_x = lerpf(aim_x, 0.0, 4.0 * delta)

	# Keep strictly inside legal playable area
	var b := GameConfig.PLAYER_BOUNDS
	global_position.x = clampf(global_position.x, b.position.x, b.position.x + b.size.x)
	global_position.y = clampf(global_position.y, b.position.y, b.position.y + b.size.y)

	if _sprite:
		_sprite.rotation = lerpf(_sprite.rotation, aim_x * 0.32, 12.0 * delta)
		_recoil_offset = lerpf(_recoil_offset, 0.0, 14.0 * delta)
		_sprite.position.y = _recoil_offset

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _sprite:
			_sprite.modulate = Color.WHITE

	if _dodge_ring_alpha > 0.0:
		_dodge_ring_alpha = maxf(0.0, _dodge_ring_alpha - delta * 2.5)
		queue_redraw()

func get_launch_origin() -> Vector2:
	return global_position + Vector2(0, -24)

func get_aim_direction() -> Vector2:
	return Vector2(aim_x, -1.0).normalized()

func play_launch_feedback() -> void:
	_recoil_offset = 8.0

func play_damage_feedback() -> void:
	_flash_timer = 0.22
	if _sprite:
		_sprite.modulate = Color(1.0, 0.25, 0.25)

func play_dodge_feedback() -> void:
	_dodge_ring_alpha = 0.85
	queue_redraw()

func _draw() -> void:
	if _dodge_ring_alpha > 0.01:
		draw_arc(Vector2.ZERO, hit_radius + 10.0, 0.0, TAU, 24, Color(0.3, 0.95, 0.75, _dodge_ring_alpha), 3.0)
