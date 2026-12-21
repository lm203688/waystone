extends Control
# Paper-cut night mountain hero: moon, stone arch bridge, amber waystones, pines.

const Palette = preload("res://scripts/palette.gd")

var hc: bool = false


func set_hc(high_contrast: bool) -> void:
	hc = high_contrast
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 8 or h < 8:
		return
	if hc:
		draw_rect(Rect2(0, 0, w, h), Color("#000000"), true)
		var c := Vector2(w * 0.5, h * 0.56)
		draw_arc(c + Vector2(0, h * 0.16), w * 0.28, PI, TAU, 24, Palette.HC_ACCENT, 4.0, true)
		draw_rect(Rect2(w * 0.2, h * 0.72, w * 0.6, 6.0), Palette.HC_ACCENT, true)
		for sx in [0.2, 0.8]:
			draw_rect(Rect2(w * sx - 14.0, h * 0.54, 28.0, 38.0), Palette.HC_CYAN, true)
		return
	# Sky gradient bands
	var bands: Array = [Color("#131F35"), Color("#1B2D4A"), Color("#27425F"), Color("#395C79")]
	for i in range(bands.size()):
		draw_rect(Rect2(0, h * float(i) / float(bands.size()), w, h / float(bands.size()) + 1.0), bands[i], true)
	# Stars
	for i in range(36):
		var sx: float = fposmod(float(i) * 137.1 + 23.0, w)
		var sy: float = fposmod(float(i) * 59.3 + 8.0, h * 0.62)
		draw_circle(Vector2(sx, sy), 1.2 if i % 4 == 0 else 0.8, Color(1.0, 0.93, 0.75, 0.55))
	# Moon
	var mc := Vector2(w * 0.76, h * 0.24)
	for i in range(3):
		draw_circle(mc, 28.0 + float(i) * 12.0, Color(0.97, 0.89, 0.72, 0.06))
	draw_circle(mc, 24.0, Color("#F5E5BF"))
	draw_circle(mc + Vector2(-7, -3), 20.0, Color("#FBF0D6"))
	# Far ridge
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.7), Vector2(w * 0.16, h * 0.55), Vector2(w * 0.31, h * 0.65), Vector2(w * 0.48, h * 0.5), Vector2(w * 0.65, h * 0.62), Vector2(w * 0.83, h * 0.5), Vector2(w, h * 0.62), Vector2(w, h), Vector2(0, h)]), Color("#2B4763"))
	# Mist strip
	draw_rect(Rect2(0, h * 0.68, w, 18.0), Color(0.8, 0.87, 0.9, 0.13), true)
	# Mid ridges left/right with gap
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.62), Vector2(w * 0.1, h * 0.52), Vector2(w * 0.24, h * 0.6), Vector2(w * 0.38, h * 0.68), Vector2(w * 0.42, h), Vector2(0, h)]), Color("#243C56"))
	draw_colored_polygon(PackedVector2Array([Vector2(w, h * 0.64), Vector2(w * 0.9, h * 0.54), Vector2(w * 0.74, h * 0.63), Vector2(w * 0.58, h * 0.7), Vector2(w * 0.55, h), Vector2(w, h)]), Color("#243C56"))
	# Stone arch bridge across the gap
	var by: float = h * 0.78
	var x1: float = w * 0.34
	var x2: float = w * 0.66
	var arch_r: float = (x2 - x1) * 0.5
	var arch_cx: float = (x1 + x2) * 0.5
	# shadow
	draw_arc(Vector2(arch_cx, by), arch_r, PI, TAU, 32, Color("#17283D"), 14.0, true)
	# deck
	draw_line(Vector2(x1, by - arch_r * 0.55), Vector2(x2, by - arch_r * 0.55), Color("#D6B58A"), 5.0, true)
	draw_line(Vector2(x1, by - arch_r * 0.55), Vector2(x2, by - arch_r * 0.55), Color("#8C6D4A"), 1.5, true)
	# arch ring
	draw_arc(Vector2(arch_cx, by), arch_r * 0.96, PI, TAU, 32, Color("#B8A283"), 6.0, true)
	draw_arc(Vector2(arch_cx, by), arch_r * 0.96, PI, TAU, 32, Color("#6D7F90"), 1.6, true)
	# arch voussoirs ticks
	for k in range(1, 8):
		var ang: float = PI + float(k) * PI / 8.0
		var p1: Vector2 = Vector2(arch_cx, by) + Vector2(cos(ang), sin(ang)) * (arch_r * 0.88)
		var p2: Vector2 = Vector2(arch_cx, by) + Vector2(cos(ang), sin(ang)) * (arch_r * 1.04)
		draw_line(p1, p2, Color("#6D7F90"), 1.4, true)
	# Bridge rails
	for k in range(1, 8):
		var px: float = x1 + (x2 - x1) * float(k) / 8.0
		draw_line(Vector2(px, by - arch_r * 0.55), Vector2(px, by - arch_r * 0.55 - 9.0), Color("#C9A77A"), 2.0, true)
	draw_line(Vector2(x1, by - arch_r * 0.55 - 9.0), Vector2(x2, by - arch_r * 0.55 - 9.0), Color("#C9A77A"), 2.0, true)
	# Glowing waystones at both ends
	for sx in [x1, x2]:
		var base_y: float = by + 6.0
		draw_rect(Rect2(sx - 10.0, base_y - 38.0, 20.0, 42.0), Color("#3B5268"), true)
		draw_rect(Rect2(sx - 7.0, base_y - 35.0, 14.0, 36.0), Color("#54708A"), true)
		draw_circle(Vector2(sx, base_y - 46.0), 16.0, Color(0.94, 0.65, 0.23, 0.15))
		draw_circle(Vector2(sx, base_y - 46.0), 6.0, Palette.AMBER)
	# Pines on ledges
	for p in [[0.12, 0.78, 30.0], [0.2, 0.84, 22.0], [0.86, 0.8, 28.0], [0.93, 0.86, 20.0], [0.28, 0.9, 18.0], [0.74, 0.92, 16.0]]:
		var px2: float = w * float(p[0])
		var py2: float = h * float(p[1])
		var ph: float = float(p[2])
		for layer in range(3):
			var ly: float = py2 - float(layer) * ph * 0.3
			var half: float = ph * (0.46 - float(layer) * 0.11)
			draw_colored_polygon(PackedVector2Array([Vector2(px2, ly - ph * 0.72), Vector2(px2 - half, ly), Vector2(px2 + half, ly)]), Color("#12253A"))
		draw_rect(Rect2(px2 - 2.0, py2 - 4.0, 4.0, ph * 0.28), Color("#0F1F31"), true)
	# Foreground mist wedges
	draw_colored_polygon(PackedVector2Array([Vector2(0, h), Vector2(0, h * 0.9), Vector2(w * 0.25, h * 0.94), Vector2(w * 0.5, h * 0.91), Vector2(w * 0.75, h * 0.95), Vector2(w, h * 0.9), Vector2(w, h)]), Color(0.1, 0.16, 0.24, 0.55))
