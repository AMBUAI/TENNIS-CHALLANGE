extends PanelContainer
class_name BallSidebar
## Vertically scrollable right-side ball selection bar.
## Displays Standard + all 7 special balls, enforces lock state, and updates immediately on unlock.

signal ball_selected(ball_type: int)

var _selected_ball: int = GameConfig.BallType.STANDARD
var _unlock_manager: UnlockManager
var _cooldowns: Dictionary = {} # ball_type -> int
var _buttons: Dictionary = {} # ball_type -> Button
var _lock_tex: Texture2D
var _scroll: ScrollContainer
var _vbox: VBoxContainer

const DISPLAY_ORDER := [
	GameConfig.BallType.STANDARD,
	GameConfig.BallType.CURVE,
	GameConfig.BallType.SLOW,
	GameConfig.BallType.FAST,
	GameConfig.BallType.SPLIT,
	GameConfig.BallType.GHOST,
	GameConfig.BallType.THUNDER,
	GameConfig.BallType.RIPPER,
]

func _ready() -> void:
	if ResourceLoader.exists("res://assets/sprites/lock_icon.png"):
		_lock_tex = load("res://assets/sprites/lock_icon.png")
	_build_ui()

func setup(unlock_mgr: UnlockManager) -> void:
	_unlock_manager = unlock_mgr
	if not _unlock_manager.ball_unlocked.is_connected(_on_ball_unlocked):
		_unlock_manager.ball_unlocked.connect(_on_ball_unlocked)
	refresh()

func _build_ui() -> void:
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.09, 0.14, 0.90)
	panel_sb.border_color = Color(0.25, 0.36, 0.50, 0.9)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", panel_sb)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	margin.add_child(root_vbox)

	var header := Label.new()
	header.text = "BALLS"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 15)
	header.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	root_vbox.add_child(header)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(_scroll)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 6)
	_scroll.add_child(_vbox)

	for bt in DISPLAY_ORDER:
		var data: Dictionary = GameConfig.BALL_DATA[bt]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 66)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = false
		btn.pressed.connect(_on_ball_button_pressed.bind(bt))

		var hbox := HBoxContainer.new()
		hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 6)
		btn.add_child(hbox)

		var pad := Control.new()
		pad.custom_minimum_size = Vector2(4, 0)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(pad)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(30, 30)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(data["icon"]):
			icon.texture = load(data["icon"])
		hbox.add_child(icon)

		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.alignment = BoxContainer.ALIGNMENT_CENTER
		text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(text_box)

		var name_lbl := Label.new()
		name_lbl.name = "NameLbl"
		name_lbl.text = str(data["name"])
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_box.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.name = "SubLbl"
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_box.add_child(sub_lbl)

		var lock_rect := TextureRect.new()
		lock_rect.name = "LockIcon"
		lock_rect.custom_minimum_size = Vector2(20, 20)
		lock_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_rect.texture = _lock_tex
		lock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(lock_rect)

		_vbox.add_child(btn)
		_buttons[bt] = btn

	refresh()

func set_cooldowns(cd_map: Dictionary) -> void:
	_cooldowns = cd_map.duplicate()
	refresh()

func _on_ball_button_pressed(ball_type: int) -> void:
	if _unlock_manager != null and not _unlock_manager.is_unlocked(ball_type):
		return
	if int(_cooldowns.get(ball_type, 0)) > 0:
		return
	select_ball(ball_type)

func select_ball(ball_type: int) -> void:
	if _unlock_manager != null and not _unlock_manager.is_unlocked(ball_type):
		return
	if int(_cooldowns.get(ball_type, 0)) > 0:
		return
	_selected_ball = ball_type
	refresh()
	ball_selected.emit(ball_type)

func get_selected_ball() -> int:
	return _selected_ball

func _on_ball_unlocked(_ball_type: int, _ball_name: String) -> void:
	refresh()

func refresh() -> void:
	for bt in DISPLAY_ORDER:
		var btn: Button = _buttons.get(bt, null)
		if btn == null:
			continue
		var data: Dictionary = GameConfig.BALL_DATA[bt]
		var unlocked := true if _unlock_manager == null else _unlock_manager.is_unlocked(bt)
		var cd := int(_cooldowns.get(bt, 0))
		var usable := unlocked and cd == 0
		var is_selected := (bt == _selected_ball) and usable
		btn.disabled = not usable

		var sub_lbl: Label = btn.find_child("SubLbl", true, false)
		var name_lbl: Label = btn.find_child("NameLbl", true, false)
		var lock_rect: TextureRect = btn.find_child("LockIcon", true, false)
		var icon: TextureRect = btn.find_child("Icon", true, false)

		var chance_pct := int(round(float(data["score_chance"]) * 100.0))
		if usable:
			if sub_lbl:
				sub_lbl.text = "%s • %d%%" % [data["abbrev"], chance_pct]
				sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 0.80))
			if name_lbl:
				name_lbl.add_theme_color_override("font_color", Color.WHITE)
			if lock_rect:
				lock_rect.visible = false
			if icon:
				icon.modulate = Color.WHITE
		elif unlocked and cd > 0:
			if sub_lbl:
				sub_lbl.text = "Cooldown: %d" % cd
				sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.40))
			if name_lbl:
				name_lbl.add_theme_color_override("font_color", Color(0.65, 0.68, 0.75))
			if lock_rect:
				lock_rect.visible = false
			if icon:
				icon.modulate = Color(0.45, 0.45, 0.50, 0.75)
		else:
			if sub_lbl:
				sub_lbl.text = "Dodge %d" % int(data["unlock_req"])
				sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.55, 0.45))
			if name_lbl:
				name_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
			if lock_rect:
				lock_rect.visible = true
			if icon:
				icon.modulate = Color(0.35, 0.35, 0.40, 0.7)

		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		if is_selected:
			sb.bg_color = data["color"].darkened(0.55)
			sb.border_color = data["color"]
			sb.set_border_width_all(3)
		elif unlocked:
			sb.bg_color = Color(0.14, 0.19, 0.27, 0.95)
			sb.border_color = Color(0.32, 0.42, 0.56, 0.8)
			sb.set_border_width_all(1)
		else:
			sb.bg_color = Color(0.08, 0.10, 0.14, 0.75)
			sb.border_color = Color(0.18, 0.20, 0.26, 0.7)
			sb.set_border_width_all(1)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("disabled", sb)
