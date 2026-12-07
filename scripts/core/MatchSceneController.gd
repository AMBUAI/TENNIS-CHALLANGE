extends Node2D
## Root controller for the active match scene.
## Wires Court, Player, Champion AI, Projectile/VFX layers, Mobile Landscape UI, and Pause/Result flow.

var _match_manager: MatchManager
var _pause_menu: PauseMenu
var _result_screen: ResultScreen
var _hud: MatchHUD

func _ready() -> void:
	# Background stadium color
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.14, 0.10)
	bg_layer.add_child(bg)

	# Gameplay layers
	var court := Court.new()
	add_child(court)

	var projectile_layer := Node2D.new()
	projectile_layer.name = "Projectiles"
	add_child(projectile_layer)

	var vfx_layer := Node2D.new()
	vfx_layer.name = "VFX"
	add_child(vfx_layer)

	var player := PlayerController.new()
	player.name = "Player"
	add_child(player)

	var opponent := OpponentAI.new()
	opponent.name = "ChampionAI"
	add_child(opponent)

	var unlock_mgr := UnlockManager.new()
	unlock_mgr.name = "UnlockManager"
	add_child(unlock_mgr)

	# UI Layer (Mobile Landscape)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	var ui_root := Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	_hud = MatchHUD.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(_hud)

	# Virtual Joystick (Lower-left of court area)
	var joystick := VirtualJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.position = Vector2(24, -172)
	ui_root.add_child(joystick)

	# Large THROW Button (Lower-right of court area, clear of the right-side ball bar)
	var throw_btn := Button.new()
	throw_btn.text = "THROW"
	throw_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	throw_btn.position = Vector2(-335, -148)
	throw_btn.custom_minimum_size = Vector2(138, 118)
	throw_btn.add_theme_font_size_override("font_size", 24)
	var throw_sb := StyleBoxFlat.new()
	throw_sb.bg_color = Color(0.92, 0.42, 0.12, 0.92)
	throw_sb.border_color = Color(1.0, 0.86, 0.40)
	throw_sb.set_border_width_all(3)
	throw_sb.set_corner_radius_all(28)
	throw_btn.add_theme_stylebox_override("normal", throw_sb)
	throw_btn.add_theme_stylebox_override("hover", throw_sb)
	var throw_pressed := throw_sb.duplicate()
	throw_pressed.bg_color = Color(0.75, 0.28, 0.06, 0.95)
	throw_btn.add_theme_stylebox_override("pressed", throw_pressed)
	ui_root.add_child(throw_btn)

	# Right-side scrollable ball bar
	var sidebar := BallSidebar.new()
	sidebar.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	sidebar.offset_left = -184
	sidebar.offset_right = -8
	sidebar.offset_top = 66
	sidebar.offset_bottom = -8
	ui_root.add_child(sidebar)

	# Pause & Result overlays
	_pause_menu = PauseMenu.new()
	ui_root.add_child(_pause_menu)

	_result_screen = ResultScreen.new()
	ui_root.add_child(_result_screen)

	# Match Manager
	_match_manager = MatchManager.new()
	_match_manager.name = "MatchManager"
	add_child(_match_manager)
	_match_manager.initialize(
		court, player, opponent, unlock_mgr,
		projectile_layer, vfx_layer, _hud, sidebar, joystick, throw_btn
	)

	_hud.pause_requested.connect(_on_pause_requested)
	_pause_menu.resume_requested.connect(_on_resume_requested)
	_pause_menu.restart_requested.connect(_on_restart_requested)
	_pause_menu.main_menu_requested.connect(_on_main_menu_requested)
	_result_screen.replay_requested.connect(_on_restart_requested)
	_result_screen.main_menu_requested.connect(_on_main_menu_requested)
	_match_manager.match_ended.connect(_on_match_ended)

	_apply_safe_area(ui_root)
	_hud.show_toast("VS ELITE CHAMPION — FIRST TO 7 POINTS!", Color(1.0, 0.90, 0.30))

func _apply_safe_area(ui_root: Control) -> void:
	var safe := DisplayServer.get_display_safe_area()
	var win_size := DisplayServer.window_get_size()
	if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0:
		var left_pad := maxf(0.0, float(safe.position.x))
		var right_pad := maxf(0.0, float(win_size.x - (safe.position.x + safe.size.x)))
		ui_root.offset_left = left_pad
		ui_root.offset_right = -right_pad

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_match_manager.attempt_throw()
	elif event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			_on_resume_requested()
		else:
			_on_pause_requested()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _match_manager != null and _match_manager.state != MatchManager.MatchState.MATCH_VICTORY and _match_manager.state != MatchManager.MatchState.MATCH_DEFEAT:
			_on_pause_requested()

func _on_pause_requested() -> void:
	if _result_screen.visible:
		return
	get_tree().paused = true
	_pause_menu.visible = true

func _on_resume_requested() -> void:
	_pause_menu.visible = false
	get_tree().paused = false

func _on_restart_requested() -> void:
	_pause_menu.visible = false
	_result_screen.visible = false
	_match_manager.reset_match()
	_hud.show_toast("NEW MATCH — GOOD LUCK!", Color(1.0, 0.90, 0.30))

func _on_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_match_ended(victory: bool, final_score: int, final_hp: int) -> void:
	_result_screen.show_result(victory, final_score, final_hp)
