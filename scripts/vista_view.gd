extends Control
# Procedural illustrated postcard for cairns and ridge plates.

const Palette = preload("res://scripts/palette.gd")

var scene_index: int = 0
var kind: String = "cairn"
var hc: bool = false
var locked: bool = false
var winter: bool = false

const SKIES := [
	["#274565", "#4B7390", "#E7B25C"], ["#223D5A", "#3F647F", "#D7944C"],
	["#1E3552", "#385A78", "#F0C06A"], ["#2B4760", "#527B8F", "#E4A653"],
	["#172A47", "#31506F", "#C7D3DD"], ["#121F3A", "#2B4567", "#F2D18A"],
]

const WINTER_SKIES := [
	["#162B45", "#3F6C8D", "#EBD9A8"], ["#13253F", "#315D80", "#BFE6F2"],
	["#1B3152", "#4B7A99", "#F4D489"], ["#0F1F38", "#28506F", "#7FE3C4"],
]


func set_scene(idx: int, high_contrast: bool = false, is_locked: bool = false, scene_kind: String = "cairn", is_winter: bool = false) -> void:
	scene_index = idx
	hc = high_contrast
	locked = is_locked
	kind = scene_kind
	winter = is_winter or scene_kind == "wcairn" or scene_kind == "wplate"
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 6 or h < 6:
		return
	if hc:
		draw_rect(Rect2(0, 0, w, h), Color("#000000"), true)
		draw_rect(Rect2(1, 1, w - 2, h - 2), Palette.HC_ACCENT, false, 2.0)
		if locked:
			draw_line(Vector2(w * 0.2, h * 0.8), Vector2(w * 0.8, h * 0.2), Color("#555555"), 2.0)
			return
		draw_circle(Vector2(w * 0.76, h * 0.26), minf(w, h) * 0.11, Palette.HC_CYAN)
		var ridge := PackedVector2Array([Vector2(0, h * 0.78), Vector2(w * 0.22, h * 0.55), Vector2(w * 0.42, h * 0.7), Vector2(w * 0.64, h * 0.52), Vector2(w, h * 0.75)])
		draw_polyline(ridge, Palette.HC_ACCENT, 2.2, true)
		draw_arc(Vector2(w * 0.5, h * 0.95), w * 0.28, PI, TAU, 20, Palette.HC_ACCENT, 2.5, true)
		for i in range(3):
			draw_rect(Rect2(w * 0.18 + float(i) * 4.0, h * 0.84 - float(i) * 8.0, w * 0.2 - float(i) * 8.0, 10.0), Palette.HC_CYAN, false, 1.8)
		return
	var is_plate: bool = kind == "plate" or kind == "wplate"
	var rng := RandomNumberGenerator.new()
	rng.seed = scene_index * 7919 + (11 if is_plate else 3) + (23 if winter else 17)
	var sky: Array = SKIES[posmod(scene_index + (2 if is_plate else 0), SKIES.size())]
	if winter:
		sky = WINTER_SKIES[posmod(scene_index + (1 if is_plate else 0), WINTER_SKIES.size())]
	if locked:
		sky = ["#1A2638", "#24344A", "#687B8B"]
	# Sky bands
	var top := Color(sky[0])
	var bot := Color(sky[1])
	for i in range(6):
		var t: float = float(i) / 5.0
		draw_rect(Rect2(0, h * t / 6.0 * 6.0 / 6.0, w, h / 6.0 + 1.0), top.lerp(bot, t), true)
	# Stars
	for i in range(18):
		var sx: float = rng.randf_range(0.04, 0.96) * w
		var sy: float = rng.randf_range(0.05, 0.5) * h
		draw_circle(Vector2(sx, sy), 1.0, Color(1, 0.94, 0.8, 0.35 if locked else 0.65))
	# Moon / sun
	var moon_pos := Vector2(w * rng.randf_range(0.68, 0.84), h * rng.randf_range(0.2, 0.3))
	var moon_col := Color(sky[2]) if not locked else Color("#8A97A3")
	draw_circle(moon_pos, minf(w, h) * 0.26, Color(moon_col.r, moon_col.g, moon_col.b, 0.10))
	draw_circle(moon_pos, minf(w, h) * 0.12, moon_col)
	# Aurora ribbons for Winter Survey scenes
	if winter and not locked:
		for k in range(3):
			var pts_aur := PackedVector2Array()
			var base_y: float = h * (0.16 + float(k) * 0.07)
			var col_aur: Color = [Color(0.36, 0.92, 0.72, 0.24), Color(0.45, 0.78, 0.96, 0.18), Color(0.66, 0.54, 0.92, 0.14)][k]
			for j in range(9):
				var x: float = w * float(j) / 8.0
				var yy: float = base_y + sin(float(j) * 0.9 + float(scene_index) * 1.3 + float(k)) * h * 0.035
				pts_aur.append(Vector2(x, yy))
			draw_polyline(pts_aur, col_aur, maxf(4.0, h * 0.035), true)
	# Mountain layers
	var layer_cols: Array = [Color("#2A4159"), Color("#20354C"), Color("#182A3E")]
	if winter:
		layer_cols = [Color("#345973"), Color("#264762"), Color("#1A344C")]
		if locked:
			layer_cols = [Color("#26364A"), Color("#1D2B3C"), Color("#162230")]
	if locked:
		layer_cols = [Color("#26364A"), Color("#1D2B3C"), Color("#162230")]
	for layer in range(3):
		var base_y: float = h * (0.58 + float(layer) * 0.11)
		var pts := PackedVector2Array()
		pts.append(Vector2(0, h))
		pts.append(Vector2(0, base_y + rng.randf_range(-8, 8)))
		var peaks: int = 4 + layer
		for k in range(peaks + 1):
			var x: float = w * float(k) / float(peaks)
			var peak: bool = k % 2 == 1
			var yy: float = base_y - (rng.randf_range(18, 42) if peak else rng.randf_range(-4, 10))
			pts.append(Vector2(x, yy))
		pts.append(Vector2(w, h))
		draw_colored_polygon(pts, layer_cols[layer])
	# Mist band
	draw_rect(Rect2(0, h * 0.66, w, h * 0.08), Color(0.85, 0.9, 0.93, 0.13), true)
	# Feature: cairn vs plate scene
	if is_plate:
		_draw_plate_feature(w, h, sky, locked, rng)
	else:
		_draw_cairn(w, h, locked, rng)
	# Snow cap / falling snow for Winter Survey
	if winter and not locked:
		for k in range(26):
			var sx: float = rng.randf_range(0.02, 0.98) * w
			var sy: float = rng.randf_range(0.06, 0.96) * h
			draw_circle(Vector2(sx, sy), rng.randf_range(0.8, 1.8), Color(0.95, 0.99, 1.0, 0.68))
		draw_rect(Rect2(0, h * 0.88, w, h * 0.12), Color(0.86, 0.94, 0.98, 0.34), true)
	# Foreground pines
	for k in range(3):
		_draw_pine(Vector2(w * rng.randf_range(0.06, 0.94), h * rng.randf_range(0.86, 0.95)), rng.randf_range(22, 38), Color("#102032") if not locked else Color("#0B131E"))
	# Soft vignette bottom
	draw_rect(Rect2(0, h - 16.0, w, 16.0), Color(0.05, 0.09, 0.14, 0.28), true)


func _draw_cairn(w: float, h: float, is_locked: bool, rng: RandomNumberGenerator) -> void:
	var cx: float = w * rng.randf_range(0.4, 0.6)
	var base: float = h * 0.86
	var sw: float = w * 0.22
	var sh: float = h * 0.12
	var cols: Array = [Color("#4B6276"), Color("#5C7488"), Color("#6E8496"), Color("#7F94A5")]
	if is_locked:
		cols = [Color("#32465A"), Color("#3A5065"), Color("#435A6F"), Color("#4A6175")]
	# glow behind top stone
	if not is_locked:
		draw_circle(Vector2(cx, base - sh * 2.6), sw * 0.9, Color(0.94, 0.65, 0.23, 0.14))
	for i in range(4):
		var rw: float = sw * (1.0 - float(i) * 0.2)
		var rh: float = sh * (0.85 - float(i) * 0.06)
		var cy: float = base - float(i) * sh * 0.72
		var rect := Rect2(cx - rw * 0.5, cy - rh, rw, rh)
		draw_rect(rect, cols[i], true)
		draw_rect(Rect2(cx - rw * 0.5, cy - rh, rw, rh * 0.28), cols[i].lightened(0.10), true)
		draw_line(Vector2(cx - rw * 0.5, cy), Vector2(cx + rw * 0.5, cy), Color("#24364A"), 1.4, true)
	if not is_locked:
		draw_circle(Vector2(cx, base - sh * 3.0), sw * 0.14, Palette.AMBER)


func _draw_plate_feature(w: float, h: float, sky: Array, is_locked: bool, rng: RandomNumberGenerator) -> void:
	# An arched stone bridge spanning two cliffs.
	var x1: float = w * 0.14
	var x2: float = w * 0.86
	var deck_y: float = h * 0.68
	var arch_r: float = (x2 - x1) * 0.26
	var acx: float = (x1 + x2) * 0.5
	var col := Color("#C7B08A") if not is_locked else Color("#4A6175")
	draw_line(Vector2(x1, deck_y), Vector2(x2, deck_y), col, 5.0, true)
	draw_arc(Vector2(acx, deck_y + 2.0), arch_r, PI, TAU, 24, col, 6.0, true)
	draw_arc(Vector2(acx, deck_y + 2.0), arch_r, PI, TAU, 24, Color("#6D7F90"), 1.4, true)
	for k in range(7):
		var px: float = x1 + (x2 - x1) * float(k) / 6.0
		draw_line(Vector2(px, deck_y), Vector2(px, deck_y - 10.0), col, 2.0, true)
	draw_line(Vector2(x1, deck_y - 10.0), Vector2(x2, deck_y - 10.0), col, 2.0, true)
	if not is_locked:
		for sx in [x1, x2]:
			draw_rect(Rect2(sx - 7.0, deck_y - 28.0, 14.0, 30.0), Color("#496177"), true)
			draw_circle(Vector2(sx, deck_y - 34.0), 9.0, Color(0.94, 0.65, 0.23, 0.18))
			draw_circle(Vector2(sx, deck_y - 34.0), 4.0, Palette.AMBER)


func _draw_pine(base: Vector2, ph: float, col: Color) -> void:
	for layer in range(3):
		var ly: float = base.y - float(layer) * ph * 0.28
		var half: float = ph * (0.42 - float(layer) * 0.10)
		draw_colored_polygon(PackedVector2Array([Vector2(base.x, ly - ph * 0.66), Vector2(base.x - half, ly), Vector2(base.x + half, ly)]), col)
	draw_rect(Rect2(base.x - 1.4, base.y - 2.0, 2.8, ph * 0.22), col.darkened(0.25), true)
