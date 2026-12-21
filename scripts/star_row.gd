extends Control
# Row of drawn stars for the result modal.

const Palette = preload("res://scripts/palette.gd")

var stars: int = 3
var total: int = 3
var hc: bool = false
var star_radius: float = 11.0


func set_stars(filled_stars: int, total_stars: int = 3, high_contrast: bool = false, radius: float = 11.0) -> void:
	stars = clampi(filled_stars, 0, total_stars)
	total = total_stars
	hc = high_contrast
	star_radius = radius
	queue_redraw()


func _star_points(c: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		var rad: float = outer if i % 2 == 0 else inner
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	return pts


func _draw() -> void:
	var gap: float = star_radius * 2.5
	var total_w: float = gap * float(total - 1)
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	for i in range(total):
		var x: float = cx - total_w * 0.5 + float(i) * gap
		var center := Vector2(x, cy)
		var filled: bool = i < stars
		var col: Color = (Palette.HC_ACCENT if hc else Palette.AMBER) if filled else Color(0, 0, 0, 0)
		var outl: Color = Palette.HC_ACCENT if hc else Color("#9C7A4A")
		var pts: PackedVector2Array = _star_points(center, star_radius, star_radius * 0.46)
		if filled:
			draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, outl, 1.6, true)
