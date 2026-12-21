extends Control
# Circular weekly medallion with an arch-bridge motif.

const Palette = preload("res://scripts/palette.gd")

var index: int = 0
var hc: bool = false
var locked: bool = false


func set_medallion(idx: int, high_contrast: bool = false, is_locked: bool = false) -> void:
	index = idx
	hc = high_contrast
	locked = is_locked
	queue_redraw()


func _draw() -> void:
	var d: float = minf(size.x, size.y)
	if d < 8:
		return
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	var r: float = d * 0.42
	if hc:
		draw_circle(c, r, Color("#000000"))
		draw_arc(c, r, 0, TAU, 36, Palette.HC_ACCENT if not locked else Color("#666666"), 3.0, true)
		draw_arc(c, r * 0.76, 0, TAU, 36, Palette.HC_CYAN if not locked else Color("#444444"), 2.0, true)
		if not locked:
			draw_arc(c + Vector2(0, r * 0.2), r * 0.42, PI, TAU, 16, Palette.HC_ACCENT, 3.0, true)
			draw_line(c + Vector2(-r * 0.55, r * 0.2), c + Vector2(r * 0.55, r * 0.2), Palette.HC_ACCENT, 3.0, true)
		return
	var disc: Color = Color("#2B5D63") if index % 2 == 0 else Color("#3A4F68")
	if locked:
		disc = Color("#202B3A")
	draw_circle(c, r, Color("#0B1524"))
	draw_circle(c, r * 0.94, disc)
	draw_arc(c, r * 0.94, 0, TAU, 36, Color("#D6B27A") if not locked else Color("#3A4A5C"), 2.4, true)
	draw_arc(c, r * 0.78, 0, TAU, 36, Color(0.94, 0.7, 0.29, 0.55) if not locked else Color("#334354"), 1.2, true)
	# Inner arch bridge motif
	var ink: Color = Color("#F3E2BD") if not locked else Color("#526274")
	var cy: float = c.y + r * 0.22
	draw_arc(Vector2(c.x, cy), r * 0.44, PI, TAU, 20, ink, 3.2, true)
	draw_line(Vector2(c.x - r * 0.6, cy - r * 0.22), Vector2(c.x + r * 0.6, cy - r * 0.22), ink, 2.6, true)
	for k in range(-2, 3):
		var px: float = c.x + float(k) * r * 0.24
		draw_line(Vector2(px, cy - r * 0.22), Vector2(px, cy - r * 0.36), ink, 1.8, true)
	draw_line(Vector2(c.x - r * 0.6, cy - r * 0.36), Vector2(c.x + r * 0.6, cy - r * 0.36), ink, 1.8, true)
	# Stars around top rim (index encoding)
	if not locked:
		for k in range(3):
			var ang: float = -PI * 0.5 + float(k - 1) * 0.28
			draw_circle(c + Vector2(cos(ang), sin(ang)) * r * 0.78, 2.6, Palette.AMBER)
	# Index pips at bottom
	for k in range(8):
		var ang2: float = PI * 0.5 + (float(k) - 3.5) * 0.14
		var pos: Vector2 = c + Vector2(cos(ang2), sin(ang2)) * r * 0.62
		draw_circle(pos, 2.0 if k == index else 1.2, Palette.AMBER if (k == index and not locked) else ink)
