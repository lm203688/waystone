extends Control
# Night-mountain paper-cut backdrop behind all Waystone screens.

const Palette = preload("res://scripts/palette.gd")

var hc: bool = false


func set_hc(high_contrast: bool) -> void:
	hc = high_contrast
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 4 or h < 4:
		return
	if hc:
		draw_rect(Rect2(0, 0, w, h), Palette.HC_BG, true)
		for i in range(4):
			var y: float = h * (0.24 + float(i) * 0.2)
			draw_polyline(PackedVector2Array([Vector2(0, y), Vector2(w * 0.25, y - 12), Vector2(w * 0.5, y), Vector2(w * 0.75, y + 12), Vector2(w, y)]), Color("#333333"), 1.5, true)
		return
	# Sky bands
	draw_rect(Rect2(0, 0, w, h), Palette.SKY, true)
	var bands: Array = [Color("#17253D"), Color("#1B2A44"), Color("#223653"), Color("#2B4462")]
	for i in range(bands.size()):
		draw_rect(Rect2(0, h * float(i) / float(bands.size()), w, h / float(bands.size()) + 1.0), bands[i], true)
	# Stars
	for i in range(46):
		var px: float = fposmod(float(i) * 83.7 + 11.0, w)
		var py: float = fposmod(float(i) * 47.3 + 9.0, h * 0.62)
		var rad: float = 0.8 if i % 5 != 0 else 1.4
		draw_circle(Vector2(px, py), rad, Color(0.96, 0.89, 0.71, 0.32 if i % 3 != 0 else 0.55))
	# Moon and halo
	var moon_c := Vector2(w * 0.82, h * 0.11)
	for i in range(4):
		draw_circle(moon_c, 34.0 + float(i) * 15.0, Color(0.96, 0.89, 0.71, 0.035))
	draw_circle(moon_c, 25.0, Color("#F3E2BD"))
	draw_circle(moon_c + Vector2(-8, -4), 21.0, Color("#F8ECCF"))
	# Far ridges
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.64), Vector2(w * 0.18, h * 0.57), Vector2(w * 0.36, h * 0.63), Vector2(w * 0.58, h * 0.54), Vector2(w * 0.8, h * 0.62), Vector2(w, h * 0.56), Vector2(w, h), Vector2(0, h)]), Color("#2A4059"))
	# Mist between ridges
	draw_rect(Rect2(0, h * 0.68, w, 26.0), Color(0.72, 0.8, 0.85, 0.12), true)
	# Near ridges
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.8), Vector2(w * 0.16, h * 0.72), Vector2(w * 0.34, h * 0.78), Vector2(w * 0.52, h * 0.69), Vector2(w * 0.72, h * 0.78), Vector2(w * 0.88, h * 0.73), Vector2(w, h * 0.79), Vector2(w, h), Vector2(0, h)]), Color("#21354C"))
	# Foreground pines
	var pines: Array = [[0.06, 0.86, 26.0], [0.13, 0.9, 20.0], [0.9, 0.87, 24.0], [0.96, 0.92, 18.0], [0.72, 0.93, 16.0]]
	for p in pines:
		var bx: float = w * float(p[0])
		var by: float = h * float(p[1])
		var ph: float = float(p[2])
		for layer in range(3):
			var ly: float = by - float(layer) * ph * 0.3
			var half: float = ph * (0.48 - float(layer) * 0.11)
			draw_colored_polygon(PackedVector2Array([Vector2(bx, ly - ph * 0.72), Vector2(bx - half, ly), Vector2(bx + half, ly)]), Color("#16273A"))
		draw_rect(Rect2(bx - 1.6, by - 2.0, 3.2, ph * 0.26), Color("#132235"), true)
	# Ground fog
	draw_rect(Rect2(0, h - 76.0, w, 76.0), Color(0.78, 0.85, 0.89, 0.06), true)
