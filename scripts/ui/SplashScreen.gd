extends Control
## Startup/loading screen for Tennis Challenge.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.12)
	add_child(bg)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.position = Vector2(-220, -90)
	center.custom_minimum_size = Vector2(440, 180)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 14)
	add_child(center)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(72, 72)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/sprites/icon.png"):
		icon.texture = load("res://assets/sprites/icon.png")
	center.add_child(icon)

	var title := Label.new()
	title.text = "TENNIS CHALLENGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	center.add_child(title)

	var sub := Label.new()
	sub.text = "LOADING COURT & CHAMPION..."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.70, 0.85, 0.95))
	center.add_child(sub)

	await get_tree().create_timer(0.85).timeout
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
