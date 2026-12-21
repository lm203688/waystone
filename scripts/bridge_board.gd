extends Control
# Interactive bridge board: draws waystones and bridges, with transparent
# Buttons over each stone for reliable touch/mouse and UI-test input.

signal stone_pressed(index: int)

const Palette = preload("res://scripts/palette.gd")
const FontBold = preload("res://assets/fonts/Lato-Bold.ttf")

var state: RefCounted = null
var hc: bool = false
var hint_a: int = -1
var hint_b: int = -1
var hint_remove: bool = false
var _buttons: Array = []


func _ready() -> void:
	clip_contents = true
	resized.connect(_on_resized)


func setup(game_state: RefCounted) -> void:
	state = game_state
	for b in _buttons:
		if is_instance_valid(b):
			b.queue_free()
	_buttons.clear()
	for i in range(state.islands.size()):
		var btn := Button.new()
		btn.name = "Stone%d" % i
		btn.flat = true
		btn.text = ""
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tip: String = "Waystone %d" % int(state.islands[i]["n"])
		if state.frost_islands.has(i):
			tip += " (frostbound: single bridges only)"
		btn.tooltip_text = tip
		var empty := StyleBoxEmpty.new()
		for sname in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(sname, empty)
		btn.pressed.connect(_on_stone_button.bind(i))
		add_child(btn)
		_buttons.append(btn)
	_layout_buttons()
	queue_redraw()


func _on_stone_button(i: int) -> void:
	stone_pressed.emit(i)


func _on_resized() -> void:
	_layout_buttons()
	queue_redraw()


func refresh() -> void:
	queue_redraw()


func clear_hint() -> void:
	hint_a = -1
	hint_b = -1
	hint_remove = false
	queue_redraw()


func show_hint(h: Dictionary) -> void:
	hint_a = int(h.get("a", -1))
	hint_b = int(h.get("b", -1))
	hint_remove = bool(h.get("remove", false))
	queue_redraw()


func set_hc(high_contrast: bool) -> void:
	hc = high_contrast
	queue_redraw()


func _metrics() -> Dictionary:
	if state == null or state.puzzle.is_empty():
		return {"cell": 24.0, "ox": 0.0, "oy": 0.0}
	var w: float = size.x
	var h: float = size.y
	var rows: int = int(state.puzzle["rows"])
	var cols: int = int(state.puzzle["cols"])
	var pad: float = 12.0
	var cell: float = minf((w - 2.0 * pad) / float(cols), (h - 2.0 * pad) / float(rows))
	cell = maxf(cell, 8.0)
	var gw: float = cell * float(cols)
	var gh: float = cell * float(rows)
	return {"cell": cell, "ox": (w - gw) * 0.5, "oy": (h - gh) * 0.5}


func _center(i: int) -> Vector2:
	var m: Dictionary = _metrics()
	var cell: float = float(m["cell"])
	var isl: Dictionary = state.islands[i]
	return Vector2(float(m["ox"]) + (float(isl["c"]) + 0.5) * cell, float(m["oy"]) + (float(isl["r"]) + 0.5) * cell)


func _layout_buttons() -> void:
	if state == null or state.islands.is_empty():
		return
	var m: Dictionary = _metrics()
	var cell: float = float(m["cell"])
	var side: float = maxf(cell * 0.94, 18.0)
	for i in range(_buttons.size()):
		if i >= state.islands.size():
			break
		var btn: Button = _buttons[i]
		if not is_instance_valid(btn):
			continue
		var c: Vector2 = _center(i)
		btn.position = c - Vector2(side * 0.5, side * 0.5)
		btn.size = Vector2(side, side)


func _draw() -> void:
	if state == null or state.islands.is_empty():
		return
	var w: float = size.x
	var h: float = size.y
	var m: Dictionary = _metrics()
	var cell: float = float(m["cell"])
	# Faint topographic contours
	var contour_col: Color = Color("#3A3A3A") if hc else Color(0.75, 0.85, 0.92, 0.075)
	for k in range(3):
		var cc := Vector2(w * 0.22 + float(k) * w * 0.28, h * (0.3 + float(k) * 0.2))
		draw_arc(cc, w * (0.2 + float(k) * 0.1), 0.2, PI * 1.7, 28, contour_col, 1.4, true)
	# Hint guide line under bridges/stones
	if hint_a >= 0 and hint_b >= 0 and hint_a < state.islands.size() and hint_b < state.islands.size():
		var ca: Vector2 = _center(hint_a)
		var cb: Vector2 = _center(hint_b)
		var hc_col: Color = (Palette.HC_EMBER if hint_remove else Palette.HC_CYAN) if hc else (Palette.EMBER if hint_remove else Color("#2A7F99"))
		draw_dashed_line(ca, cb, hc_col, 3.2, 8.0, true)
	# Bridges
	for e in range(state.edges.size()):
		var cnt: int = int(state.counts[e])
		if cnt > 0:
			_draw_bridge(e, cnt, float(cell))
	# Stones
	for i in range(state.islands.size()):
		_draw_stone(i, float(cell))


func _draw_bridge(e: int, cnt: int, cell: float) -> void:
	var ca: Vector2 = _center(int(state.edges[e][0]))
	var cb: Vector2 = _center(int(state.edges[e][1]))
	var dirv: Vector2 = (cb - ca).normalized()
	var perp := Vector2(-dirv.y, dirv.x)
	var r: float = cell * 0.31
	var s: Vector2 = ca + dirv * r * 0.86
	var en: Vector2 = cb - dirv * r * 0.86
	var span: float = (en - s).length()
	if span <= 2.0:
		return
	var locked: bool = bool(state.locked_edges[e]) if e < state.locked_edges.size() else false
	var rail_col: Color = Palette.bridge_color(hc)
	var shadow: Color = Palette.bridge_shadow(hc)
	var plank_col: Color = Color("#3B2A1B") if hc else Color("#8C6239")
	if locked:
		rail_col = Palette.HC_CYAN if hc else Color("#9BDCF0")
		shadow = Color("#000000") if hc else Color("#25506A")
		plank_col = Palette.HC_CYAN if hc else Color("#5FB3D1")
	var offsets: Array = [0.0] if cnt == 1 else [-3.2, 3.2]
	# Planks first
	var step: float = maxf(cell * 0.21, 6.0)
	var n_planks: int = maxi(2, int(floor(span / step)))
	var plank_half: float = 3.2 if cnt == 1 else 7.0
	for k in range(1, n_planks):
		var p: Vector2 = s.lerp(en, float(k) / float(n_planks))
		draw_line(p - perp * plank_half, p + perp * plank_half, plank_col, 2.0, true)
	# Rails
	for off in offsets:
		var a: Vector2 = s + perp * float(off)
		var b: Vector2 = en + perp * float(off)
		if not hc:
			if locked:
				draw_line(a, b, Color(rail_col.r, rail_col.g, rail_col.b, 0.24), 8.0, true)
			draw_line(a + Vector2(0, 1.6), b + Vector2(0, 1.6), shadow, 4.6, true)
			draw_line(a, b, rail_col, 2.2 if not locked else 2.8, true)
		else:
			draw_line(a, b, rail_col, 3.0 if not locked else 3.6, true)
	if locked:
		# Small ice diamond at the middle of a sealed span.
		var mid: Vector2 = (s + en) * 0.5
		var ds: float = maxf(4.0, cell * 0.075)
		draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -ds), mid + Vector2(ds, 0), mid + Vector2(0, ds), mid + Vector2(-ds, 0)]), Palette.HC_CYAN if hc else Color("#E8FAFF"))


func _draw_stone(i: int, cell: float) -> void:
	var c: Vector2 = _center(i)
	var r: float = cell * 0.31
	var num: int = int(state.islands[i]["n"])
	var deg: int = int(state.degrees[i])
	var complete: bool = deg == num
	var is_sel: bool = int(state.selected) == i
	var is_target: bool = false
	if int(state.selected) >= 0 and int(state.selected) != i:
		var e: int = state.edge_index(int(state.selected), i)
		if e >= 0 and (state.locked_edges[e] or int(state.counts[e]) == 2 or state.can_add_bridge(e)):
			is_target = true
	var is_hint: bool = i == hint_a or i == hint_b
	# Shadow
	draw_circle(c + Vector2(0, r * 0.16), r * 1.06, Color(0, 0, 0, 0.28))
	# Glow for satisfied stones
	if complete and not hc:
		draw_circle(c, r * 1.36, Color(0.94, 0.65, 0.23, 0.14))
	# Body polygon (chiselled monolith)
	var fill: Color = Palette.stone_fill(hc)
	if not hc:
		fill = Palette.STONE if not complete else Palette.STONE_LIGHT
	var body := PackedVector2Array([
		c + Vector2(-0.70, -0.86) * r, c + Vector2(0.70, -0.86) * r,
		c + Vector2(0.90, -0.26) * r, c + Vector2(0.80, 0.80) * r,
		c + Vector2(-0.80, 0.80) * r, c + Vector2(-0.90, -0.26) * r,
	])
	draw_colored_polygon(body, fill)
	# Top bevel
	var top := PackedVector2Array([
		c + Vector2(-0.70, -0.86) * r, c + Vector2(0.70, -0.86) * r,
		c + Vector2(0.86, -0.42) * r, c + Vector2(-0.86, -0.42) * r,
	])
	draw_colored_polygon(top, fill.lightened(0.14) if not hc else Color("#262626"))
	# Edge
	body.append(body[0])
	var edge_col: Color = Palette.stone_edge(hc)
	if hc:
		edge_col = Color("#FFFFFF")
	draw_polyline(body, edge_col, 1.7, true)
	# Number
	var txt: String = str(num)
	var fs: int = int(round(r * 1.18))
	var ts: Vector2 = FontBold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var num_col: Color = Palette.HC_TEXT if hc else (Color("#FFF8E8") if not complete else Color("#FFF4D8"))
	draw_string(FontBold, Vector2(c.x - ts.x * 0.5, c.y + fs * 0.34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, num_col)
	# Frostbound halo: these stones accept single bridges only.
	if state.frost_islands.has(i):
		var ice_col: Color = Palette.HC_CYAN if hc else Color("#A9E4F5")
		draw_arc(c, r * 1.07, 0, TAU, 28, Color(ice_col.r, ice_col.g, ice_col.b, 0.55), 2.2, true)
		for k in range(5):
			var ang: float = -PI * 0.5 + (float(k) - 2.0) * 0.44
			var p1: Vector2 = c + Vector2(cos(ang), sin(ang)) * r * 1.04
			var p2: Vector2 = c + Vector2(cos(ang), sin(ang)) * r * 1.24
			draw_line(p1, p2, ice_col, 1.8, true)
	# Satisfied marker ring
	if complete:
		draw_arc(c, r * 0.64, 0, TAU, 24, Palette.HC_CYAN if hc else Palette.AMBER, 2.0, true)
	# Selection / target / hint rings
	if is_target:
		draw_arc(c, r * 1.26, 0, TAU, 28, Palette.highlight(hc), 2.4, true)
	if is_sel:
		draw_arc(c, r * 1.36, 0, TAU, 30, Palette.accent(hc), 3.2, true)
		draw_arc(c, r * 1.54, 0, TAU, 30, Color(Palette.accent(hc).r, Palette.accent(hc).g, Palette.accent(hc).b, 0.45), 1.4, true)
	if is_hint:
		var hcol: Color = (Palette.HC_EMBER if hint_remove else Palette.HC_CYAN) if hc else (Palette.EMBER if hint_remove else Color("#2A7F99"))
		draw_arc(c, r * 1.48, 0, TAU, 30, hcol, 2.8, true)
