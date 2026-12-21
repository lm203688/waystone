extends RefCounted
# Waystone rules and persistent progress.
# Hashiwokakero rules: join adjacent visible stones in a row or column with
# one or two bridges; bridges cannot cross; each stone's bridge count must
# equal its number; all stones must form one connected network.

const Data = preload("res://scripts/data.gd")
const SAVE_VERSION := 2
const DEFAULT_SAVE := "user://waystone_save.json"

const DAILY_POOLS := 8
const WEEKLY_POOLS := 8

# ── Persisted progress ────────────────────────────────────────────────
var stars: Dictionary = {}
var completed_jobs: Dictionary = {}
var cairns: Dictionary = {}
var plates: Dictionary = {}
var medallions: Dictionary = {}
var daily_done: Dictionary = {}
var weekly_done: Dictionary = {}
var campaign_finished: bool = false
# Winter Survey progress (M2)
var winter_completed: Dictionary = {}
var winter_stars: Dictionary = {}
var winter_cairns: Dictionary = {}
var winter_plates: Dictionary = {}
var winter_finished: bool = false

# ── Preferences ───────────────────────────────────────────────────────
var larger_text: bool = false
var high_contrast: bool = false
var reduce_motion: bool = false
var sound_on: bool = true

# ── Session ───────────────────────────────────────────────────────────
var save_path: String = DEFAULT_SAVE
var forced_date: String = ""
var mode: String = "campaign"
var puzzle: Dictionary = {}
var puzzle_index: int = -1
var islands: Array = []
var edges: Array = []
var solution_counts: Array = []
var counts: Array = []
var degrees: Array = []
var locked_edges: Array = []
var frost_islands: Dictionary = {}
var fixed_counts: Array = []
var moves: int = 0
var hints_used: int = 0
var selected: int = -1
var undo_stack: Array = []
var solved: bool = false
var last_result: Dictionary = {}
var last_hint: Dictionary = {}


func _init(path_override: String = "") -> void:
	if path_override != "":
		save_path = path_override
	else:
		var env_path: String = OS.get_environment("WAYSTONE_SAVE")
		if env_path != "":
			save_path = env_path


# ── Save / load ───────────────────────────────────────────────────────

func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var raw: String = f.get_as_text()
	f.close()
	var stripped: String = raw.strip_edges()
	if not stripped.begins_with("{"):
		return false
	var parsed: Variant = JSON.parse_string(stripped)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	stars = _sanitize_dict(d.get("stars", {}))
	completed_jobs = _sanitize_dict(d.get("completed_jobs", {}))
	cairns = _sanitize_dict(d.get("cairns", {}))
	plates = _sanitize_dict(d.get("plates", {}))
	medallions = _sanitize_dict(d.get("medallions", {}))
	daily_done = _sanitize_dict(d.get("daily_done", {}))
	weekly_done = _sanitize_dict(d.get("weekly_done", {}))
	campaign_finished = bool(d.get("campaign_finished", false))
	winter_completed = _sanitize_dict(d.get("winter_completed", {}))
	winter_stars = _sanitize_dict(d.get("winter_stars", {}))
	winter_cairns = _sanitize_dict(d.get("winter_cairns", {}))
	winter_plates = _sanitize_dict(d.get("winter_plates", {}))
	winter_finished = bool(d.get("winter_finished", false))
	larger_text = bool(d.get("larger_text", false))
	high_contrast = bool(d.get("high_contrast", false))
	reduce_motion = bool(d.get("reduce_motion", false))
	sound_on = bool(d.get("sound_on", true))
	return true


func _sanitize_dict(v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(v) == TYPE_DICTIONARY:
		for k in v.keys():
			out[str(k)] = v[k]
	return out


func save_game() -> bool:
	var d: Dictionary = {
		"version": SAVE_VERSION,
		"stars": stars,
		"completed_jobs": completed_jobs,
		"cairns": cairns,
		"plates": plates,
		"medallions": medallions,
		"daily_done": daily_done,
		"weekly_done": weekly_done,
		"campaign_finished": campaign_finished,
		"winter_completed": winter_completed,
		"winter_stars": winter_stars,
		"winter_cairns": winter_cairns,
		"winter_plates": winter_plates,
		"winter_finished": winter_finished,
		"larger_text": larger_text,
		"high_contrast": high_contrast,
		"reduce_motion": reduce_motion,
		"sound_on": sound_on,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	return true


func reset_all_progress() -> void:
	stars.clear()
	completed_jobs.clear()
	cairns.clear()
	plates.clear()
	medallions.clear()
	daily_done.clear()
	weekly_done.clear()
	campaign_finished = false
	winter_completed.clear()
	winter_stars.clear()
	winter_cairns.clear()
	winter_plates.clear()
	winter_finished = false
	puzzle = {}
	puzzle_index = -1
	islands = []
	edges = []
	counts = []
	degrees = []
	locked_edges = []
	frost_islands = {}
	fixed_counts = []
	selected = -1
	moves = 0
	hints_used = 0
	undo_stack.clear()
	solved = false
	last_result = {}
	last_hint = {}
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	save_game()


# ── Dates and pools ───────────────────────────────────────────────────

static func _days_from_civil(y: int, m: int, d: int) -> int:
	var yy: int = y
	if m <= 2:
		yy -= 1
	var era: int = int(floor(float(yy) / 400.0))
	var yoe: int = yy - era * 400
	var mp: int = m - 3 if m > 2 else m + 9
	var doy: int = int((153 * mp + 2) / 5.0) + d - 1
	var doe: int = yoe * 365 + int(yoe / 4.0) - int(yoe / 100.0) + doy
	return era * 146097 + doe - 719468


func today_key() -> String:
	if forced_date != "":
		return forced_date
	var dt: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]


func _parse_date(date_str: String) -> Dictionary:
	var parts: PackedStringArray = date_str.split("-")
	if parts.size() != 3:
		return {"y": 2026, "m": 1, "d": 1}
	return {"y": int(parts[0]), "m": int(parts[1]), "d": int(parts[2])}


func week_key_for(date_str: String) -> int:
	var p: Dictionary = _parse_date(date_str)
	var days: int = _days_from_civil(int(p["y"]), int(p["m"]), int(p["d"]))
	return int(floor(float(days + 3) / 7.0))


func daily_index_for(date_str: String) -> int:
	var p: Dictionary = _parse_date(date_str)
	var days: int = _days_from_civil(int(p["y"]), int(p["m"]), int(p["d"]))
	return posmod(days * 7 + 3, DAILY_POOLS)


func weekly_index_for(week_key: int) -> int:
	return posmod(week_key, WEEKLY_POOLS)


func daily_done_today() -> bool:
	return daily_done.has(today_key())


func weekly_done_this_week() -> bool:
	return weekly_done.has(str(week_key_for(today_key())))


# ── Survey Ledger: streaks, totals, rank, share text (M3) ─────────────

static func _date_key_from_days(days: int) -> String:
	var z: int = days + 719468
	var era: int = int(floor(float(z) / 146097.0))
	var doe: int = z - era * 146097
	var yoe: int = int(floor(float(doe - int(doe / 1460.0) + int(doe / 36524.0) - int(doe / 146096.0)) / 365.0))
	var y: int = yoe + era * 400
	var doy: int = doe - (365 * yoe + int(yoe / 4.0) - int(yoe / 100.0))
	var mp: int = int(floor(float(5 * doy + 2) / 153.0))
	var d: int = doy - int(floor(float(153 * mp + 2) / 5.0)) + 1
	var m: int = mp + 3 if mp < 10 else mp - 9
	if m <= 2:
		y += 1
	return "%04d-%02d-%02d" % [y, m, d]


func _day_number_for_key(key: String) -> int:
	var p: Dictionary = _parse_date(key)
	return _days_from_civil(int(p["y"]), int(p["m"]), int(p["d"]))


func daily_streak_ending(date_str: String) -> int:
	var cur: int = _day_number_for_key(date_str)
	var streak: int = 0
	while streak < 100000:
		if daily_done.has(_date_key_from_days(cur)):
			streak += 1
			cur -= 1
		else:
			break
	return streak


func current_daily_streak() -> int:
	var today: String = today_key()
	if daily_done.has(today):
		return daily_streak_ending(today)
	var yesterday: String = _date_key_from_days(_day_number_for_key(today) - 1)
	return daily_streak_ending(yesterday)


func best_daily_streak() -> int:
	var days: Array = []
	for k in daily_done.keys():
		var key: String = str(k)
		if key.length() == 10 and key.count("-") == 2:
			days.append(_day_number_for_key(key))
	days.sort()
	var best: int = 0
	var run: int = 0
	var prev: int = -99999999
	for d in days:
		var day: int = int(d)
		if day == prev:
			continue
		if day == prev + 1:
			run += 1
		else:
			run = 1
		best = maxi(best, run)
		prev = day
	return best


func daily_days_done() -> int:
	var n: int = 0
	for k in daily_done.keys():
		var key: String = str(k)
		if key.length() == 10 and key.count("-") == 2:
			n += 1
	return n


func weekly_weeks_done() -> int:
	return weekly_done.size()


func perfect_campaign_count() -> int:
	var n: int = 0
	for i in range(Data.CAMPAIGN.size()):
		if int(stars.get(str(Data.CAMPAIGN[i]["id"]), 0)) >= 3:
			n += 1
	return n


func perfect_winter_count() -> int:
	var n: int = 0
	for i in range(Data.WINTER.size()):
		if int(winter_stars.get(str(Data.WINTER[i]["id"]), 0)) >= 3:
			n += 1
	return n


func total_all_stars() -> int:
	return total_stars() + winter_total_stars()


func max_all_stars() -> int:
	return (Data.CAMPAIGN.size() + Data.WINTER.size()) * 3


func ledger_rank() -> Dictionary:
	var all_done: bool = completed_jobs.size() >= Data.CAMPAIGN.size() and winter_completed.size() >= Data.WINTER.size()
	var all_perfect: bool = all_done and perfect_campaign_count() == Data.CAMPAIGN.size() and perfect_winter_count() == Data.WINTER.size()
	if all_perfect:
		return {"name": "MASTER SURVEYOR", "note": "Every road walked, every stone at three stars."}
	if all_done:
		return {"name": "GRAND SURVEYOR", "note": "Both the old road and the winter road are open."}
	if campaign_finished and winter_finished:
		return {"name": "GRAND SURVEYOR", "note": "Both the old road and the winter road are open."}
	if winter_finished:
		return {"name": "WINTER CARTOGRAPHER", "note": "The long night road is open beneath the aurora."}
	if campaign_finished:
		return {"name": "FIELD SURVEYOR", "note": "The old survey road is open from Mossgate to Skyroot."}
	if completed_jobs.size() > 0 or winter_completed.size() > 0:
		return {"name": "APPRENTICE CARTOGRAPHER", "note": "Every stone you join makes the road clearer."}
	return {"name": "NEW RECRUIT", "note": "Tap BEGIN THE SURVEY to take up the map."}


func star_string(n: int) -> String:
	var got: int = clampi(n, 0, 3)
	var out: String = ""
	for i in range(3):
		out += "★" if i < got else "☆"
	return out


func share_text_daily(date_key: String, res: Dictionary) -> String:
	return "Waystone: A Bridge Puzzle — Daily Cairn %s\n%s  ·  %d moves (par %d)  ·  streak %d\n%s" % [
		date_key,
		star_string(int(res.get("stars", 1))),
		int(res.get("moves", 0)),
		int(res.get("par", 0)),
		current_daily_streak(),
		ledger_rank()["name"],
	]


func share_text_weekly(week_key: int, res: Dictionary) -> String:
	return "Waystone: A Bridge Puzzle — Weekly Trail, Week %d\n%s  ·  %d moves (par %d)  ·  %d/8 medallions\n%s" % [
		week_key,
		star_string(int(res.get("stars", 1))),
		int(res.get("moves", 0)),
		int(res.get("par", 0)),
		medallions.size(),
		ledger_rank()["name"],
	]


func share_text_ledger() -> String:
	return "Waystone: A Bridge Puzzle — Survey Ledger\n%s\nCampaign %d/36  ·  Winter %d/24  ·  Stars %d/%d\nDaily streak %d (best %d)  ·  Weekly trails %d" % [
		ledger_rank()["name"],
		completed_jobs.size(),
		winter_completed.size(),
		total_all_stars(),
		max_all_stars(),
		current_daily_streak(),
		best_daily_streak(),
		weekly_weeks_done(),
	]


func share_text_campaign() -> String:
	return "Waystone: A Bridge Puzzle — THE ROAD IS OPEN\n36/36 sections  ·  12/12 cairns  ·  6/6 ridge plates  ·  %d/108 stars\nDaily streak %d  ·  %d weekly trails\n%s" % [
		total_stars(),
		current_daily_streak(),
		weekly_weeks_done(),
		ledger_rank()["name"],
	]


func share_text_winter() -> String:
	return "Waystone: A Bridge Puzzle — THE WINTER ROAD\n24/24 winter sections  ·  8/8 winter cairns  ·  4/4 pass plates  ·  %d/72 stars\nCampaign %d/36  ·  Daily streak %d\n%s" % [
		winter_total_stars(),
		completed_jobs.size(),
		current_daily_streak(),
		ledger_rank()["name"],
	]


# ── Campaign queries ──────────────────────────────────────────────────

func total_campaign() -> int:
	return Data.CAMPAIGN.size()


func campaign_done_count() -> int:
	return completed_jobs.size()


func total_stars() -> int:
	var total: int = 0
	for k in stars.keys():
		total += int(stars[k])
	return total


func max_stars() -> int:
	return total_campaign() * 3


func current_campaign_index() -> int:
	# First incomplete section, or the last section if everything is done.
	for i in range(Data.CAMPAIGN.size()):
		if not completed_jobs.has(Data.CAMPAIGN[i]["id"]):
			return i
	return Data.CAMPAIGN.size() - 1


func is_campaign_unlocked(index: int) -> bool:
	if index <= 0:
		return true
	# Sections unlock linearly within a ridge and ridge by ridge.
	return completed_jobs.has(Data.CAMPAIGN[index - 1]["id"])


func next_campaign_id() -> String:
	var idx: int = current_campaign_index()
	for i in range(Data.CAMPAIGN.size()):
		if not completed_jobs.has(Data.CAMPAIGN[i]["id"]):
			return Data.CAMPAIGN[i]["id"]
	return Data.CAMPAIGN[idx]["id"]


func cairn_for_job(job: Dictionary) -> int:
	return int(job.get("cairn", -1))


# ── Board construction ────────────────────────────────────────────────

func start_campaign_index(index: int) -> bool:
	if index < 0 or index >= Data.CAMPAIGN.size():
		return false
	mode = "campaign"
	puzzle_index = index
	puzzle = Data.CAMPAIGN[index]
	_setup_board()
	return true


func start_campaign_id(job_id: String) -> bool:
	for i in range(Data.CAMPAIGN.size()):
		if Data.CAMPAIGN[i]["id"] == job_id:
			return start_campaign_index(i)
	return false


func start_daily(date_override: String = "") -> bool:
	var key: String = date_override if date_override != "" else today_key()
	mode = "daily"
	puzzle_index = daily_index_for(key)
	puzzle = Data.DAILY[puzzle_index]
	_setup_board()
	return true


func start_weekly(week_override: int = -999999) -> bool:
	var wk: int = week_override
	if wk == -999999:
		wk = week_key_for(today_key())
	mode = "weekly"
	puzzle_index = weekly_index_for(wk)
	puzzle = Data.WEEKLY[puzzle_index]
	_setup_board()
	return true


func _setup_board() -> void:
	selected = -1
	moves = 0
	hints_used = 0
	undo_stack.clear()
	solved = false
	last_result = {}
	last_hint = {}
	counts = []
	degrees = []
	edges = []
	solution_counts = []
	islands = []
	locked_edges = []
	frost_islands = {}
	fixed_counts = []
	for isl in puzzle.get("islands", []):
		islands.append({"r": int(isl[0]), "c": int(isl[1]), "n": int(isl[2])})
	var rows: int = int(puzzle["rows"])
	var cols: int = int(puzzle["cols"])
	var pos: Dictionary = {}
	for i in range(islands.size()):
		pos[Vector2i(int(islands[i]["r"]), int(islands[i]["c"]))] = i
	for i in range(islands.size()):
		var r: int = int(islands[i]["r"])
		var c: int = int(islands[i]["c"])
		for cc in range(c + 1, cols):
			if pos.has(Vector2i(r, cc)):
				edges.append([i, int(pos[Vector2i(r, cc)]), "h"])
				break
		for rr in range(r + 1, rows):
			if pos.has(Vector2i(rr, c)):
				edges.append([i, int(pos[Vector2i(rr, c)]), "v"])
				break
	var lookup: Dictionary = {}
	for e in range(edges.size()):
		lookup[_pair_key(int(edges[e][0]), int(edges[e][1]))] = e
		counts.append(0)
		solution_counts.append(0)
	for isl in islands:
		degrees.append(0)
	for e in range(edges.size()):
		locked_edges.append(false)
	for fi in puzzle.get("frost", []):
		var fidx: int = int(fi)
		if fidx >= 0 and fidx < islands.size():
			frost_islands[fidx] = true
	# Sealed spans: pre-built, immutable bridges that count from the start.
	for fx in puzzle.get("fixed", []):
		var fk: String = _pair_key(int(fx[0]), int(fx[1]))
		if lookup.has(fk):
			var fe: int = int(lookup[fk])
			var fv: int = int(fx[2])
			locked_edges[fe] = true
			counts[fe] = fv
			degrees[int(edges[fe][0])] = int(degrees[int(edges[fe][0])]) + fv
			degrees[int(edges[fe][1])] = int(degrees[int(edges[fe][1])]) + fv
	fixed_counts = counts.duplicate()
	for sol in puzzle.get("solution", []):
		var k: String = _pair_key(int(sol[0]), int(sol[1]))
		if lookup.has(k):
			solution_counts[int(lookup[k])] = int(sol[2])


func _pair_key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


func edge_index(a: int, b: int) -> int:
	for e in range(edges.size()):
		var ea: int = int(edges[e][0])
		var eb: int = int(edges[e][1])
		if (ea == a and eb == b) or (ea == b and eb == a):
			return e
	return -1


func _edge_crosses(e1: int, e2: int) -> bool:
	if e1 == e2:
		return false
	var d1: String = edges[e1][2]
	var d2: String = edges[e2][2]
	if d1 == d2:
		return false
	var hi: int = e1 if d1 == "h" else e2
	var vi: int = e2 if d1 == "h" else e1
	var ha: Dictionary = islands[int(edges[hi][0])]
	var hb: Dictionary = islands[int(edges[hi][1])]
	var va: Dictionary = islands[int(edges[vi][0])]
	var vb: Dictionary = islands[int(edges[vi][1])]
	var h_row: int = int(ha["r"])
	var h_c1: int = mini(int(ha["c"]), int(hb["c"]))
	var h_c2: int = maxi(int(ha["c"]), int(hb["c"]))
	var v_col: int = int(va["c"])
	var v_r1: int = mini(int(va["r"]), int(vb["r"]))
	var v_r2: int = maxi(int(va["r"]), int(vb["r"]))
	return v_r1 < h_row and h_row < v_r2 and h_c1 < v_col and v_col < h_c2


func edge_would_cross(e: int) -> bool:
	for other in range(edges.size()):
		if other != e and int(counts[other]) > 0 and _edge_crosses(e, other):
			return true
	return false


func edge_endpoints(e: int) -> Array:
	return [int(edges[e][0]), int(edges[e][1])]


func bridge_count(e: int) -> int:
	if e < 0 or e >= counts.size():
		return 0
	return int(counts[e])


func can_add_bridge(e: int) -> bool:
	if e < 0 or e >= edges.size():
		return false
	if bool(locked_edges[e]):
		return false
	if int(counts[e]) >= 2:
		return false
	var a: int = int(edges[e][0])
	var b: int = int(edges[e][1])
	if int(counts[e]) >= 1 and (frost_islands.has(a) or frost_islands.has(b)):
		return false
	if int(degrees[a]) >= int(islands[a]["n"]) or int(degrees[b]) >= int(islands[b]["n"]):
		return false
	if edge_would_cross(e):
		return false
	return true


# ── Player actions ────────────────────────────────────────────────────

func tap_stone(i: int) -> Dictionary:
	# Returns {"changed": bool, "message": String, "solved": bool}
	last_hint = {}
	if solved:
		return {"changed": false, "message": "", "solved": true}
	if i < 0 or i >= islands.size():
		return {"changed": false, "message": "", "solved": false}
	if selected == -1:
		selected = i
		return {"changed": false, "message": "", "solved": false, "selected": i}
	if selected == i:
		selected = -1
		return {"changed": false, "message": "", "solved": false, "deselected": true}
	var e: int = edge_index(selected, i)
	if e < 0:
		# Distinguish blocked sightline from non-collinear stones.
		var a: Dictionary = islands[selected]
		var b: Dictionary = islands[i]
		if int(a["r"]) == int(b["r"]) or int(a["c"]) == int(b["c"]):
			return {"changed": false, "message": "Another waystone blocks that line.", "solved": false, "denied": true}
		return {"changed": false, "message": "Waystones must share a row or column.", "solved": false, "denied": true}
	var cur: int = int(counts[e])
	if bool(locked_edges[e]):
		return {"changed": false, "message": "That span is sealed by winter ice.", "solved": false, "denied": true}
	if cur == 2:
		_push_undo()
		var ea: int = int(edges[e][0])
		var eb: int = int(edges[e][1])
		counts[e] = 0
		degrees[ea] = int(degrees[ea]) - 2
		degrees[eb] = int(degrees[eb]) - 2
		return _after_change()
	if not can_add_bridge(e):
		var msg: String = "That waystone is already at its number."
		var fa: int = int(edges[e][0])
		var fb: int = int(edges[e][1])
		if edge_would_cross(e):
			msg = "Bridges cannot cross."
		elif cur >= 1 and (frost_islands.has(fa) or frost_islands.has(fb)):
			msg = "Frostbound waystones take single bridges only."
		return {"changed": false, "message": msg, "solved": false, "denied": true}
	_push_undo()
	var a2: int = int(edges[e][0])
	var b2: int = int(edges[e][1])
	counts[e] = cur + 1
	degrees[a2] = int(degrees[a2]) + 1
	degrees[b2] = int(degrees[b2]) + 1
	moves += 1
	return _after_change()


func _push_undo() -> void:
	undo_stack.append({"counts": counts.duplicate(), "moves": moves, "selected": selected})


func undo() -> bool:
	if undo_stack.is_empty() or solved:
		return false
	var snap: Dictionary = undo_stack.pop_back()
	counts = snap["counts"]
	moves = int(snap["moves"])
	selected = -1
	_recompute_degrees()
	last_hint = {}
	return true


func reset_board() -> void:
	if solved:
		return
	counts = fixed_counts.duplicate()
	degrees = []
	for i in range(islands.size()):
		degrees.append(0)
	_recompute_degrees()
	moves = 0
	selected = -1
	undo_stack.clear()
	last_hint = {}


func _recompute_degrees() -> void:
	for i in range(degrees.size()):
		degrees[i] = 0
	for e in range(edges.size()):
		var v: int = int(counts[e])
		if v > 0:
			degrees[int(edges[e][0])] = int(degrees[int(edges[e][0])]) + v
			degrees[int(edges[e][1])] = int(degrees[int(edges[e][1])]) + v


func all_numbers_met() -> bool:
	if islands.is_empty():
		return false
	for i in range(islands.size()):
		if int(degrees[i]) != int(islands[i]["n"]):
			return false
	return true


func is_fully_connected() -> bool:
	if islands.is_empty():
		return false
	var adj: Array = []
	for i in range(islands.size()):
		adj.append([])
	for e in range(edges.size()):
		if int(counts[e]) > 0:
			var a: int = int(edges[e][0])
			var b: int = int(edges[e][1])
			adj[a].append(b)
			adj[b].append(a)
	var seen: Dictionary = {0: true}
	var q: Array = [0]
	while not q.is_empty():
		var cur: int = int(q.pop_front())
		for nb in adj[cur]:
			if not seen.has(nb):
				seen[nb] = true
				q.append(nb)
	return seen.size() == islands.size()


func is_complete() -> bool:
	return all_numbers_met() and is_fully_connected()


func _after_change() -> Dictionary:
	selected = -1
	if is_complete():
		solved = true
		last_result = _finish_current()
		return {"changed": true, "message": "", "solved": true, "result": last_result}
	var msg: String = ""
	if all_numbers_met() and not is_fully_connected():
		msg = "Every number matches, but the road is still in two pieces."
	return {"changed": true, "message": msg, "solved": false}


# ── Hint / Surveyor's Tutor ────────────────────────────────────────────
# Hints explain themselves. Local deductions run first (overfull stone,
# blocked crossing, forced bridge), then the completed survey is used as
# a transparent route hint when the local rules do not force a move yet.

func hint() -> Dictionary:
	if solved or islands.is_empty():
		return {}
	var h: Dictionary = _hint_overfull()
	if h.is_empty():
		h = _hint_blocked()
	if h.is_empty():
		h = _hint_forced()
	if h.is_empty():
		h = _hint_route()
	if h.is_empty():
		return {}
	hints_used += 1
	last_hint = h
	return h


func _hint_payload(e: int, remove: bool, tier: String, text: String) -> Dictionary:
	var a: int = int(edges[e][0])
	var b: int = int(edges[e][1])
	return {"edge": e, "a": a, "b": b, "remove": remove, "tier": tier, "text": text}


func _hint_wrong_edge(only_island: int = -1) -> int:
	for e in range(edges.size()):
		if bool(locked_edges[e]) or int(counts[e]) <= 0:
			continue
		if only_island >= 0 and int(edges[e][0]) != only_island and int(edges[e][1]) != only_island:
			continue
		if int(counts[e]) > int(solution_counts[e]):
			return e
	return -1


# Additional bridge capacity still available on edge e, assuming both
# endpoints stay within their carved numbers (and frost / crossing rules).
func _hint_edge_capacity(e: int) -> int:
	if e < 0 or e >= edges.size() or bool(locked_edges[e]):
		return 0
	var cur: int = int(counts[e])
	if cur >= 2:
		return 0
	var a: int = int(edges[e][0])
	var b: int = int(edges[e][1])
	var ra: int = int(islands[a]["n"]) - int(degrees[a])
	var rb: int = int(islands[b]["n"]) - int(degrees[b])
	if ra <= 0 or rb <= 0:
		return 0
	if cur == 0 and edge_would_cross(e):
		return 0
	var cap: int = mini(2 - cur, mini(ra, rb))
	if frost_islands.has(a) or frost_islands.has(b):
		cap = mini(cap, 1 - cur)
	return maxi(cap, 0)


func _hint_overfull() -> Dictionary:
	for i in range(islands.size()):
		var n: int = int(islands[i]["n"])
		var d: int = int(degrees[i])
		if d <= n:
			continue
		var e: int = _hint_wrong_edge(i)
		if e >= 0:
			var text: String = "Overfull stone — it carries %d bridges but is carved %d. Tap the ringed span until it clears, then rebuild only what the stone allows." % [d, n]
			return _hint_payload(e, true, "overfull", text)
	return {}


func _hint_blocked() -> Dictionary:
	for i in range(islands.size()):
		var n: int = int(islands[i]["n"])
		var d: int = int(degrees[i])
		if d > n:
			continue
		var rem: int = n - d
		if rem <= 0:
			continue
		var total_cap: int = 0
		for e in range(edges.size()):
			if int(edges[e][0]) == i or int(edges[e][1]) == i:
				total_cap += _hint_edge_capacity(e)
		if rem > total_cap:
			var we: int = _hint_wrong_edge(-1)
			if we >= 0:
				var bw: String = "bridge" if rem == 1 else "bridges"
				var text: String = "Blocked road — this stone still needs %d %s, but its open spans can carry only %d. Tap the ringed span until it clears to reopen the crossing." % [rem, bw, total_cap]
				return _hint_payload(we, true, "blocked", text)
	return {}


func _hint_forced() -> Dictionary:
	for i in range(islands.size()):
		var n: int = int(islands[i]["n"])
		var rem: int = n - int(degrees[i])
		if rem <= 0:
			continue
		var candidates: Array = []
		var total_cap: int = 0
		for e in range(edges.size()):
			if int(edges[e][0]) != i and int(edges[e][1]) != i:
				continue
			var cap: int = _hint_edge_capacity(e)
			if cap > 0:
				candidates.append([e, cap])
				total_cap += cap
		if candidates.is_empty() or rem > total_cap:
			continue
		for pair in candidates:
			var e: int = int(pair[0])
			var cap: int = int(pair[1])
			var required: int = rem - (total_cap - cap)
			if required <= 0:
				continue
			var cur: int = int(counts[e])
			var other_cap: int = total_cap - cap
			var bw: String = "bridge" if rem == 1 else "bridges"
			var text: String = ""
			if required >= 2:
				text = "Forced move — this stone still needs %d %s, and the ringed span is the only place for them. Build a double bridge." % [rem, bw]
			elif cur == 1:
				text = "Forced move — this stone still needs %d %s, and the ringed span must take the second rail." % [rem, bw]
			elif other_cap <= 0:
				text = "Forced move — this stone still needs %d %s, and the ringed span is its only open route. Join the ringed waystones." % [rem, bw]
			else:
				text = "Forced move — this stone still needs %d %s, but its other open spans can carry only %d. Join the ringed span." % [rem, bw, other_cap]
			return _hint_payload(e, false, "forced", text)
	return {}


func _hint_route() -> Dictionary:
	var e: int = -1
	for k in range(edges.size()):
		if int(counts[k]) != int(solution_counts[k]):
			e = k
			break
	if e < 0:
		return {}
	var cur: int = int(counts[e])
	var sol: int = int(solution_counts[e])
	var remove: bool = cur > sol
	var text: String = ""
	if remove:
		if sol == 0:
			text = "Survey route — the ringed span is not part of the finished road. Clear it."
		else:
			text = "Survey route — the ringed span carries only a single bridge in the finished road. Clear it and rebuild just one rail."
	elif sol == 2 and cur == 1:
		text = "Survey route — the ringed span is a double bridge. Add the second rail."
	elif sol == 2:
		text = "Survey route — the ringed span is a double bridge. Join the ringed waystones twice."
	else:
		text = "Survey route — the ringed span carries a single bridge. Join the ringed waystones."
	return _hint_payload(e, remove, "route", text)


# ── Completion and rewards ────────────────────────────────────────────

func stars_for_moves(par: int, m: int) -> int:
	if m <= par + 4:
		return 3
	if m <= par + 10:
		return 2
	return 1


func _finish_current() -> Dictionary:
	var par: int = int(puzzle.get("par", 0))
	var got_stars: int = stars_for_moves(par, moves)
	var res: Dictionary = {
		"mode": mode,
		"stars": got_stars,
		"moves": moves,
		"par": par,
		"hints": hints_used,
		"first_time": false,
		"new_cairn": -1,
		"new_plate": -1,
		"pennant": -1,
	}
	if mode == "campaign":
		var job_id: String = str(puzzle["id"])
		res["first_time"] = not completed_jobs.has(job_id)
		if not completed_jobs.has(job_id):
			completed_jobs[job_id] = true
		var prev: int = int(stars.get(job_id, 0))
		if got_stars > prev:
			stars[job_id] = got_stars
		var ci: int = int(puzzle.get("cairn", -1))
		if ci >= 0 and ci < Data.CAIRNS.size():
			var cairn_id: String = str(Data.CAIRNS[ci]["id"])
			if not cairns.has(cairn_id):
				cairns[cairn_id] = true
				res["new_cairn"] = ci
		if int(puzzle["slot"]) == 6:
			var ridge: int = int(puzzle["ridge"])
			var pkey: String = str(ridge)
			if not plates.has(pkey):
				plates[pkey] = true
				res["new_plate"] = ridge - 1
		# campaign finished when all 36 are completed
		var all_done: bool = completed_jobs.size() >= Data.CAMPAIGN.size()
		res["campaign_finished"] = all_done
		if all_done:
			campaign_finished = true
		save_game()
	elif mode == "daily":
		var key: String = today_key()
		if not daily_done.has(key):
			daily_done[key] = got_stars
			res["first_time"] = true
			save_game()
	elif mode == "weekly":
		var wk: String = str(week_key_for(today_key()))
		var pool_i: int = int(puzzle_index)
		if not weekly_done.has(wk):
			weekly_done[wk] = pool_i
			medallions[str(pool_i)] = true
			res["first_time"] = true
			res["pennant"] = pool_i
			save_game()
	elif mode == "winter":
		var wjob: String = str(puzzle["id"])
		res["first_time"] = not winter_completed.has(wjob)
		if not winter_completed.has(wjob):
			winter_completed[wjob] = true
		var wprev: int = int(winter_stars.get(wjob, 0))
		if got_stars > wprev:
			winter_stars[wjob] = got_stars
		var wci: int = int(puzzle.get("cairn", -1))
		if wci >= 0 and wci < Data.WINTER_CAIRNS.size():
			var wcid: String = str(Data.WINTER_CAIRNS[wci]["id"])
			if not winter_cairns.has(wcid):
				winter_cairns[wcid] = true
				res["new_cairn"] = wci
		if int(puzzle["slot"]) == 6:
			var wridge: int = int(puzzle["ridge"])
			var wpkey: String = str(wridge)
			if not winter_plates.has(wpkey):
				winter_plates[wpkey] = true
				res["new_plate"] = wridge - 1
		var wall_done: bool = winter_completed.size() >= Data.WINTER.size()
		res["campaign_finished"] = wall_done
		res["winter"] = true
		if wall_done:
			winter_finished = true
		save_game()
	last_result = res
	return res


func current_ridge() -> Dictionary:
	if mode == "winter" and not puzzle.is_empty():
		return Data.WINTER_RIDGES[clampi(int(puzzle["ridge"]) - 1, 0, Data.WINTER_RIDGES.size() - 1)]
	if mode == "campaign" and not puzzle.is_empty():
		return Data.RIDGES[clampi(int(puzzle["ridge"]) - 1, 0, Data.RIDGES.size() - 1)]
	return {}


func next_job_exists() -> bool:
	if mode != "campaign":
		return false
	return puzzle_index + 1 < Data.CAMPAIGN.size()


# ── Winter Survey queries (M2) ────────────────────────────────────────

func total_winter() -> int:
	return Data.WINTER.size()


func winter_done_count() -> int:
	return winter_completed.size()


func winter_total_stars() -> int:
	var total: int = 0
	for k in winter_stars.keys():
		total += int(winter_stars[k])
	return total


func winter_max_stars() -> int:
	return total_winter() * 3


func current_winter_index() -> int:
	for i in range(Data.WINTER.size()):
		if not winter_completed.has(Data.WINTER[i]["id"]):
			return i
	return Data.WINTER.size() - 1


func is_winter_unlocked(index: int) -> bool:
	if index <= 0:
		return true
	return winter_completed.has(Data.WINTER[index - 1]["id"])


func next_winter_id() -> String:
	var idx: int = current_winter_index()
	for i in range(Data.WINTER.size()):
		if not winter_completed.has(Data.WINTER[i]["id"]):
			return Data.WINTER[i]["id"]
	return Data.WINTER[idx]["id"]


func start_winter_index(index: int) -> bool:
	if index < 0 or index >= Data.WINTER.size():
		return false
	mode = "winter"
	puzzle_index = index
	puzzle = Data.WINTER[index]
	_setup_board()
	return true


func start_winter_id(job_id: String) -> bool:
	for i in range(Data.WINTER.size()):
		if Data.WINTER[i]["id"] == job_id:
			return start_winter_index(i)
	return false
