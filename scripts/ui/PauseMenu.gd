extends Control
class_name PauseMenu
## Pause overlay allowing Resume, Restart Match, Return to Main Menu, and Audio toggles.

signal resume_requested
signal restart_requested
signal main_menu_requested

var _sfx_btn: Button
var _bgm_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	AudioManager.settings_changed.connect(_sync_audio)
	_sync_audio()

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.07, 0.72)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-190, -185)
	panel.custom_minimum_size = Vector2(380, 370)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.18, 0.96)
	sb.border_color = Color(0.40, 0.65, 0.90)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "MATCH PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(0, 50)
	resume_btn.pressed.connect(func(): resume_requested.emit())
	vbox.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RESTART MATCH"
	restart_btn.custom_minimum_size = Vector2(0, 50)
	restart_btn.pressed.connect(func(): restart_requested.emit())
	vbox.add_child(restart_btn)

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 12)
	vbox.add_child(audio_row)

	_sfx_btn = Button.new()
	_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_btn.custom_minimum_size = Vector2(0, 44)
	_sfx_btn.pressed.connect(func(): AudioManager.toggle_sfx())
	audio_row.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_btn.custom_minimum_size = Vector2(0, 44)
	_bgm_btn.pressed.connect(func(): AudioManager.toggle_music())
	audio_row.add_child(_bgm_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.custom_minimum_size = Vector2(0, 50)
	menu_btn.pressed.connect(func(): main_menu_requested.emit())
	vbox.add_child(menu_btn)

func _sync_audio() -> void:
	if _sfx_btn:
		_sfx_btn.text = "SFX: ON" if AudioManager.sfx_enabled else "SFX: OFF"
	if _bgm_btn:
		_bgm_btn.text = "BGM: ON" if AudioManager.music_enabled else "BGM: OFF"
