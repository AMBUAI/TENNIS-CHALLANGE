extends Control
## Clean semi-pixelated arcade Main Menu titled Tennis Challenge.

var _sfx_btn: Button
var _bgm_btn: Button

func _ready() -> void:
	_build_ui()
	AudioManager.settings_changed.connect(_sync_audio)
	_sync_audio()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.14, 0.11)
	add_child(bg)

	# Decorative court stripe
	var stripe := ColorRect.new()
	stripe.set_anchors_preset(Control.PRESET_CENTER)
	stripe.position = Vector2(-560, -260)
	stripe.custom_minimum_size = Vector2(1120, 520)
	stripe.color = Color(0.10, 0.28, 0.18, 0.85)
	add_child(stripe)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.position = Vector2(-300, -220)
	root.custom_minimum_size = Vector2(600, 440)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 18)
	add_child(root)

	var title := Label.new()
	title.text = "TENNIS CHALLENGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.10))
	title.add_theme_constant_override("outline_size", 6)
	root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "DODGE VOLLEYS • UNLOCK 7 SPECIAL BALLS • BEAT THE CHAMPION (7 PTS)"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.80, 0.94, 0.86))
	root.add_child(subtitle)

	var play_btn := Button.new()
	play_btn.text = "PLAY MATCH"
	play_btn.custom_minimum_size = Vector2(280, 68)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.add_theme_font_size_override("font_size", 26)
	var play_sb := StyleBoxFlat.new()
	play_sb.bg_color = Color(0.16, 0.68, 0.36)
	play_sb.border_color = Color(0.65, 1.0, 0.72)
	play_sb.set_border_width_all(3)
	play_sb.set_corner_radius_all(10)
	play_btn.add_theme_stylebox_override("normal", play_sb)
	play_btn.add_theme_stylebox_override("hover", play_sb)
	play_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MatchScene.tscn"))
	root.add_child(play_btn)

	var audio_row := HBoxContainer.new()
	audio_row.alignment = BoxContainer.ALIGNMENT_CENTER
	audio_row.add_theme_constant_override("separation", 16)
	root.add_child(audio_row)

	_sfx_btn = Button.new()
	_sfx_btn.custom_minimum_size = Vector2(140, 44)
	_sfx_btn.pressed.connect(func(): AudioManager.toggle_sfx())
	audio_row.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.custom_minimum_size = Vector2(140, 44)
	_bgm_btn.pressed.connect(func(): AudioManager.toggle_music())
	audio_row.add_child(_bgm_btn)

	var info := Label.new()
	info.text = "Controls: Left-thumb Joystick to Move & Aim  |  THROW to Fire  |  Right Bar to Switch Balls"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", Color(0.70, 0.80, 0.88))
	root.add_child(info)

func _sync_audio() -> void:
	if _sfx_btn:
		_sfx_btn.text = "SOUND: ON" if AudioManager.sfx_enabled else "SOUND: OFF"
	if _bgm_btn:
		_bgm_btn.text = "MUSIC: ON" if AudioManager.music_enabled else "MUSIC: OFF"
