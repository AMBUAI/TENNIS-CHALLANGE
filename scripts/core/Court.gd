extends Node2D
class_name Court
## Renders the semi-pixelated green arcade tennis court, white markings,
## doubles alleys, service boxes, center net, and subtle court shading.

func _draw() -> void:
	var left := GameConfig.COURT_LEFT
	var right := GameConfig.COURT_RIGHT
	var top := GameConfig.COURT_TOP
	var bottom := GameConfig.COURT_BOTTOM
	var net_y := GameConfig.NET_Y
	var w := right - left
	var h := bottom - top

	# Outer stadium apron
	draw_rect(Rect2(left - 34, top - 28, w + 68, h + 56), Color(0.08, 0.24, 0.16))
	# Crisp dark pixel border around court
	draw_rect(Rect2(left - 6, top - 6, w + 12, h + 12), Color(0.05, 0.11, 0.08))

	# Main court surface with alternating mowed turf bands
	var band_count := 10
	var band_h := h / float(band_count)
	for i in range(band_count):
		var col := Color(0.16, 0.54, 0.30) if i % 2 == 0 else Color(0.14, 0.49, 0.27)
		draw_rect(Rect2(left, top + i * band_h, w, band_h + 1.0), col)

	# Slight far-side vs near-side tint so both halves remain visually distinguishable
	draw_rect(Rect2(left, top, w, net_y - top), Color(0.04, 0.10, 0.18, 0.14))
	draw_rect(Rect2(left, net_y, w, bottom - net_y), Color(0.18, 0.24, 0.04, 0.08))

	# White court markings
	var line_col := Color(0.95, 0.97, 0.95, 0.95)
	var lw := 4.0

	# Outer perimeter
	draw_rect(Rect2(left, top, w, h), line_col, false, lw)

	# Singles sidelines (inset 75px)
	var alley := 75.0
	draw_line(Vector2(left + alley, top), Vector2(left + alley, bottom), line_col, lw)
	draw_line(Vector2(right - alley, top), Vector2(right - alley, bottom), line_col, lw)

	# Service lines
	var svc_offset := (net_y - top) * 0.52
	var far_svc_y := net_y - svc_offset
	var near_svc_y := net_y + svc_offset
	draw_line(Vector2(left + alley, far_svc_y), Vector2(right - alley, far_svc_y), line_col, lw)
	draw_line(Vector2(left + alley, near_svc_y), Vector2(right - alley, near_svc_y), line_col, lw)

	# Center service line & center marks
	var cx := (left + right) * 0.5
	draw_line(Vector2(cx, far_svc_y), Vector2(cx, near_svc_y), line_col, lw)
	draw_line(Vector2(cx, top), Vector2(cx, top + 14), line_col, lw)
	draw_line(Vector2(cx, bottom - 14), Vector2(cx, bottom), line_col, lw)

	# Net shadow & net
	draw_rect(Rect2(left - 12, net_y + 4, w + 24, 10), Color(0.03, 0.07, 0.04, 0.45))
	draw_rect(Rect2(left - 14, net_y - 4, w + 28, 8), Color(0.18, 0.22, 0.26))
	# Net mesh ticks
	for x in range(int(left - 8), int(right + 8), 16):
		draw_line(Vector2(x, net_y - 3), Vector2(x, net_y + 3), Color(0.65, 0.70, 0.75), 2.0)
	# Top net tape
	draw_line(Vector2(left - 14, net_y - 4), Vector2(right + 14, net_y - 4), Color(0.96, 0.98, 1.0), 3.0)
	# Net posts
	draw_rect(Rect2(left - 18, net_y - 8, 10, 16), Color(0.14, 0.16, 0.20))
	draw_rect(Rect2(right + 8, net_y - 8, 10, 16), Color(0.14, 0.16, 0.20))
