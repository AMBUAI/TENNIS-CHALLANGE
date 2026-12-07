extends Control
class_name MatchHUD
## Compact Top HUD showing Player HP (100), Match Score (0/7), Opponent Status,
## Sound/Music toggles, Pause button, and brief Unlock/Point banners.

signal pause_requested

var _hp_bar: ProgressBar
var _hp_label: Label
var _score_label: Label
var _status_label: Label
var _sfx_btn: Button
var _bgm_btn: Button
var _toast_label: Label
var _toast_tween: Tween

func _ready() -> void:
	_build_ui()
	AudioManager.settings_changed.connect(_sync_audio_buttons)
	_sync_audio_buttons()

func _build_ui() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0, 58)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.92)
	sb.border_color = Color(0.22, 0.34, 0.48)
	sb.border_width_bottom = 2
	bar.add_theme_stylebox_override("panel", sb)
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	bar.add_child(margin)
	margin.add_child(hbox)

	# Player HP
	var hp_box := HBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 8)
	hbox.add_child(hp_box)

	var hp_title := Label.new()
	hp_title.text = "HP"
	hp_title.add_theme_font_size_override("font_size", 16)
	hp_title.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	hp_box.add_child(hp_title)

	_hp_bar = ProgressBar.new()
	_hp_bar.min_value = 0
	_hp_bar.max_value = GameConfig.STARTING_HP
	_hp_bar.value = GameConfig.STARTING_HP
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(170, 22)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.20, 0.85, 0.45)
	fill.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.16, 0.18, 0.24)
	bg.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("background", bg)
	hp_box.add_child(_hp_bar)

	_hp_label = Label.new()
	_hp_label.text = "100/100"
	_hp_label.add_theme_font_size_override("font_size", 15)
	hp_box.add_child(_hp_label)

	# Score
	_score_label = Label.new()
	_score_label.text = "GAMES: 0/2 • PTS: 0"
	_score_label.add_theme_font_size_override("font_size", 19)
	_score_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	hbox.add_child(_score_label)

	# Opponent status
	_status_label = Label.new()
	_status_label.text = "CHAMPION: READY"
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	hbox.add_child(_status_label)

	# Audio & Pause buttons
	_sfx_btn = Button.new()
	_sfx_btn.custom_minimum_size = Vector2(74, 36)
	_sfx_btn.pressed.connect(func(): AudioManager.toggle_sfx())
	hbox.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.custom_minimum_size = Vector2(74, 36)
	_bgm_btn.pressed.connect(func(): AudioManager.toggle_music())
	hbox.add_child(_bgm_btn)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE"
	pause_btn.custom_minimum_size = Vector2(86, 36)
	pause_btn.pressed.connect(func(): pause_requested.emit())
	hbox.add_child(pause_btn)

	# Toast banner below Top HUD
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-220, 68)
	_toast_label.custom_minimum_size = Vector2(440, 34)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	_toast_label.add_theme_constant_override("outline_size", 4)
	_toast_label.visible = false
	add_child(_toast_label)

func _sync_audio_buttons() -> void:
	if _sfx_btn:
		_sfx_btn.text = "SFX ON" if AudioManager.sfx_enabled else "SFX OFF"
	if _bgm_btn:
		_bgm_btn.text = "BGM ON" if AudioManager.music_enabled else "BGM OFF"

func update_hp(hp: int) -> void:
	var clamped := clampi(hp, 0, GameConfig.STARTING_HP)
	_hp_bar.value = clamped
	_hp_label.text = "%d/%d" % [clamped, GameConfig.STARTING_HP]
	var fill := _hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		if clamped > 50:
			fill.bg_color = Color(0.20, 0.85, 0.45)
		elif clamped > 25:
			fill.bg_color = Color(0.95, 0.72, 0.18)
		else:
			fill.bg_color = Color(0.92, 0.24, 0.24)

func update_tennis_score(games_won: int, point_index: int) -> void:
	var pts: int = GameConfig.TENNIS_POINTS[mini(point_index, 3)]
	_score_label.text = "GAMES: %d/%d • PTS: %d" % [games_won, GameConfig.GAMES_TO_WIN_MATCH, pts]

func set_opponent_status(status_text: String, color: Color = Color(0.75, 0.90, 1.0)) -> void:
	_status_label.text = status_text
	_status_label.add_theme_color_override("font_color", color)

func show_toast(msg: String, color: Color = Color(1.0, 0.95, 0.45)) -> void:
	_toast_label.text = msg
	_toast_label.add_theme_color_override("font_color", color)
	_toast_label.visible = true
	_toast_label.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.3)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(func(): _toast_label.visible = false)
