extends Control
class_name VirtualJoystick
## Multi-touch virtual joystick for mobile landscape movement & aiming.
## Remains active and responsive while projectiles are in flight.

@export var max_radius: float = 54.0
@export var deadzone: float = 0.12

var output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(150, 150)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_update_stick(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_reset_stick()
			accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			_update_stick(event.position)
			accept_event()

func _input(event: InputEvent) -> void:
	# Release if finger lifted outside control bounds
	if event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
		_reset_stick()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var local_pos := get_global_transform().affine_inverse() * event.position
		_update_stick(local_pos)

func _process(_delta: float) -> void:
	# Optional keyboard fallback when touch is idle
	if _touch_index == -1:
		var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if kb.length() > 0.01:
			output = kb.normalized()
			_knob_offset = output * max_radius
			queue_redraw()
		elif output != Vector2.ZERO:
			output = Vector2.ZERO
			_knob_offset = Vector2.ZERO
			queue_redraw()

func _update_stick(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	var dist := delta.length()
	if dist > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	var norm := delta / max_radius
	output = norm if norm.length() >= deadzone else Vector2.ZERO
	queue_redraw()

func _reset_stick() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	# Outer ring
	draw_circle(center, max_radius + 8.0, Color(0.08, 0.12, 0.18, 0.55))
	draw_arc(center, max_radius + 8.0, 0.0, TAU, 32, Color(0.85, 0.92, 1.0, 0.45), 3.0)
	# Crosshair ticks
	draw_line(center + Vector2(-14, 0), center + Vector2(14, 0), Color(1, 1, 1, 0.2), 2.0)
	draw_line(center + Vector2(0, -14), center + Vector2(0, 14), Color(1, 1, 1, 0.2), 2.0)
	# Knob
	var knob_pos := center + _knob_offset
	draw_circle(knob_pos, 24.0, Color(0.20, 0.65, 0.95, 0.85))
	draw_arc(knob_pos, 24.0, 0.0, TAU, 24, Color(0.95, 0.98, 1.0, 0.9), 3.0)
