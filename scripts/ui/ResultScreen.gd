extends Control
class_name ResultScreen
## Victory / Defeat screen with match summary, Replay, and Return-to-Menu options.

signal replay_requested
signal main_menu_requested

var _title_lbl: Label
var _stats_lbl: Label
var _panel: PanelContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.07, 0.78)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-210, -165)
	_panel.custom_minimum_size = Vector2(420, 330)
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 36)
	vbox.add_child(_title_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 18)
	_stats_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	vbox.add_child(_stats_lbl)

	var replay_btn := Button.new()
	replay_btn.text = "PLAY AGAIN"
	replay_btn.custom_minimum_size = Vector2(0, 56)
	replay_btn.add_theme_font_size_override("font_size", 20)
	replay_btn.pressed.connect(func(): replay_requested.emit())
	vbox.add_child(replay_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.custom_minimum_size = Vector2(0, 50)
	menu_btn.add_theme_font_size_override("font_size", 18)
	menu_btn.pressed.connect(func(): main_menu_requested.emit())
	vbox.add_child(menu_btn)

func show_result(victory: bool, games_won: int, final_hp: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.18, 0.96)
	sb.border_color = Color(0.28, 0.92, 0.50) if victory else Color(0.95, 0.28, 0.28)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	_panel.add_theme_stylebox_override("panel", sb)

	_title_lbl.text = "VICTORY!" if victory else "DEFEAT"
	_title_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55) if victory else Color(1.0, 0.35, 0.35))
	_stats_lbl.text = "Games Won: %d / %d\nRemaining HP: %d / %d" % [games_won, GameConfig.GAMES_TO_WIN_MATCH, final_hp, GameConfig.STARTING_HP]
	visible = true
