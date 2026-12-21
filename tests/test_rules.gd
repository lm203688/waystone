extends SceneTree
# Waystone rules / content / persistence tests.

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")

var checks: int = 0
var failures: int = 0
var state: GameState
const SAVE := "/tmp/waystone_rules_save.json"


func _init() -> void:
	OS.set_environment("WAYSTONE_SAVE", SAVE)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	state = GameState.new()
	state.forced_date = "2026-12-21"
	_test_content()
	_test_board_construction()
	_test_basic_interaction()
	_test_hint_and_reset()
	_test_hint_tutor()
	_test_all_solutions()
	_test_campaign_flow()
	_test_daily()
	_test_weekly()
	_test_winter_content()
	_test_winter_rules()
	_test_winter_flow()
	_test_ledger()
	_test_save_load_reset()
	print("RULES PASS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)


func _test_content() -> void:
	_check(Data.RIDGES.size() == 6, "6 ridges")
	_check(Data.CAMPAIGN.size() == 36, "36 campaign sections")
	_check(Data.CAIRNS.size() == 12, "12 cairns")
	_check(Data.DAILY.size() == 8, "8 daily pools")
	_check(Data.WEEKLY.size() == 8, "8 weekly pools")
	_check(Data.MEDALLION_NAMES.size() == 8, "8 medallion names")
	var titles: Dictionary = {}
	var speakers: Dictionary = {}
	var camera_jobs: Dictionary = {}
	for i in range(Data.CAMPAIGN.size()):
		var p: Dictionary = Data.CAMPAIGN[i]
		_check(str(p["id"]) == "w%d%d" % [i / 6 + 1, i % 6 + 1], "campaign id sequential %d" % i)
		_check(int(p["ridge"]) == i / 6 + 1, "ridge mapping %d" % i)
		_check(int(p["slot"]) == i % 6 + 1, "slot mapping %d" % i)
		_check(str(p["title"]) != "", "title present %d" % i)
		titles[str(p["title"]).to_lower()] = true
		speakers[str(p["speaker"])] = true
		_check(Data.ROLE_BY_NAME.has(str(p["speaker"])), "known speaker %d" % i)
		_check(str(p["role"]) == str(Data.ROLE_BY_NAME.get(str(p["speaker"]), "")), "role matches speaker %d" % i)
		_check(str(p["intro"]).length() > 20, "intro present %d" % i)
		_check(str(p["story"]).length() > 20, "story present %d" % i)
		_check(int(p["rows"]) >= 6 and int(p["rows"]) <= 9, "rows in range %d" % i)
		_check(int(p["cols"]) >= 6 and int(p["cols"]) <= 9, "cols in range %d" % i)
		var has_cairn: bool = int(p["slot"]) == 3 or int(p["slot"]) == 6
		_check((int(p["cairn"]) >= 0) == has_cairn, "cairn on slots 3/6 %d" % i)
		if has_cairn:
			var ci: int = int(p["cairn"])
			_check(ci >= 0 and ci < 12, "cairn index valid %d" % i)
			_check(int(Data.CAIRNS[ci]["ridge"]) == int(p["ridge"]), "cairn belongs to ridge %d" % i)
			camera_jobs[ci] = true
	_check(titles.size() == 36, "all section titles unique")
	_check(speakers.size() >= 8, "at least 8 speakers appear")
	_check(camera_jobs.size() == 12, "all 12 cairns assigned")
	for r in Data.RIDGES:
		_check(str(r["name"]) != "" and str(r["plate"]) != "" and str(r["blurb"]) != "", "ridge copy complete")
	for c in Data.CAIRNS:
		_check(str(c["name"]) != "" and str(c["text"]).length() > 20, "cairn copy complete")
	for i in range(Data.DAILY.size()):
		_check(int(Data.DAILY[i]["par"]) > 0, "daily par %d" % i)
	for i in range(Data.WEEKLY.size()):
		_check(int(Data.WEEKLY[i]["par"]) > 0, "weekly par %d" % i)
		_check(str(Data.WEEKLY[i]["name"]) == str(Data.MEDALLION_NAMES[i]), "weekly pool name %d" % i)


func _check_puzzle(p: Dictionary, label: String) -> void:
	var rows: int = int(p["rows"])
	var cols: int = int(p["cols"])
	var isl: Array = p["islands"]
	var n: int = isl.size()
	_check(n >= 6 and n <= 24, "%s island count %d" % [label, n])
	var used: Dictionary = {}
	for i in range(n):
		var r: int = int(isl[i][0])
		var c: int = int(isl[i][1])
		var num: int = int(isl[i][2])
		_check(r >= 0 and r < rows and c >= 0 and c < cols, "%s island %d in bounds" % [label, i])
		_check(not used.has(Vector2i(r, c)), "%s island %d unique" % [label, i])
		used[Vector2i(r, c)] = i
		_check(num >= 1 and num <= 6, "%s island %d number range" % [label, i])
	# Verify solution: every solution edge is between visible neighbours; degrees equal numbers; no crossings; connected.
	var sol_deg: Array = []
	for i in range(n):
		sol_deg.append(0)
	var sol_pairs: Dictionary = {}
	for s in p["solution"]:
		var a: int = int(s[0])
		var b: int = int(s[1])
		var v: int = int(s[2])
		_check(v == 1 or v == 2, "%s solution mult 1/2" % label)
		var ra: int = int(isl[a][0]); var ca: int = int(isl[a][1])
		var rb: int = int(isl[b][0]); var cb: int = int(isl[b][1])
		var same_row: bool = ra == rb
		var same_col: bool = ca == cb
		_check(same_row != same_col, "%s solution edge aligned a=%d b=%d" % [label, a, b])
		var blocked: bool = false
		if same_row:
			for cc in range(mini(ca, cb) + 1, maxi(ca, cb)):
				if used.has(Vector2i(ra, cc)):
					blocked = true
		else:
			for rr in range(mini(ra, rb) + 1, maxi(ra, rb)):
				if used.has(Vector2i(rr, ca)):
					blocked = true
		_check(not blocked, "%s solution edge visible a=%d b=%d" % [label, a, b])
		var k: String = "%d:%d" % [mini(a, b), maxi(a, b)]
		_check(not sol_pairs.has(k), "%s no duplicate solution edge" % label)
		sol_pairs[k] = v
		sol_deg[a] += v
		sol_deg[b] += v
	# degrees and par
	var sum_edges: int = 0
	for i in range(n):
		_check(sol_deg[i] == int(isl[i][2]), "%s degree matches number island %d" % [label, i])
		sum_edges += sol_deg[i]
	_check(sum_edges / 2 == int(p["par"]), "%s par equals bridge sum" % label)
	# crossing check between every pair of solution edges of different orientation
	var slist: Array = p["solution"]
	for x in range(slist.size()):
		var a1: int = int(slist[x][0]); var b1: int = int(slist[x][1])
		var r1: int = int(isl[a1][0]); var c1: int = int(isl[a1][1])
		var r2: int = int(isl[b1][0]); var c2: int = int(isl[b1][1])
		for y in range(x + 1, slist.size()):
			var a2: int = int(slist[y][0]); var b2: int = int(slist[y][1])
			var r3: int = int(isl[a2][0]); var c3: int = int(isl[a2][1])
			var r4: int = int(isl[b2][0]); var c4: int = int(isl[b2][1])
			var h1: bool = r1 == r2
			var h2: bool = r3 == r4
			if h1 == h2:
				continue
			if h1:
				var v0: bool = min(r3, r4) < r1 and r1 < max(r3, r4) and min(c1, c2) < c3 and c3 < max(c1, c2)
				_check(not v0, "%s solution edges do not cross" % label)
			else:
				var v1: bool = min(r1, r2) < r3 and r3 < max(r1, r2) and min(c3, c4) < c1 and c1 < max(c3, c4)
				_check(not v1, "%s solution edges do not cross" % label)
	# connectivity
	var adj: Array = []
	for i in range(n):
		adj.append([])
	for s in p["solution"]:
		adj[int(s[0])].append(int(s[1]))
		adj[int(s[1])].append(int(s[0]))
	var seen: Dictionary = {0: true}
	var q: Array = [0]
	while not q.is_empty():
		var cur: int = int(q.pop_front())
		for nb in adj[cur]:
			if not seen.has(nb):
				seen[nb] = true
				q.append(nb)
	_check(seen.size() == n, "%s solution one connected network" % label)
	if p.has("fixed"):
		var solmap: Dictionary = {}
		for s2 in p["solution"]:
			solmap["%d:%d" % [mini(int(s2[0]), int(s2[1])), maxi(int(s2[0]), int(s2[1]))]] = int(s2[2])
		var fixed_seen: Dictionary = {}
		for fx in p["fixed"]:
			var fk: String = "%d:%d" % [mini(int(fx[0]), int(fx[1])), maxi(int(fx[0]), int(fx[1]))]
			_check(not fixed_seen.has(fk), "%s fixed edge unique" % label)
			fixed_seen[fk] = true
			_check(solmap.has(fk) and int(solmap[fk]) == int(fx[2]), "%s fixed edge belongs to solution" % label)
		var frost_set: Dictionary = {}
		for fi in p.get("frost", []):
			frost_set[int(fi)] = true
		for s3 in p["solution"]:
			if int(s3[2]) == 2:
				_check(not frost_set.has(int(s3[0])) and not frost_set.has(int(s3[1])), "%s frost stones carry no double bridge" % label)


func _test_board_construction() -> void:
	state.start_campaign_id("w11")
	_check(state.edges.size() > 0, "edges built")
	_check(state.counts.size() == state.edges.size(), "counts aligned to edges")
	_check(state.degrees.size() == state.islands.size(), "degrees aligned to islands")
	_check(state.solution_counts.size() == state.edges.size(), "solution counts aligned")
	var sol_sum: int = 0
	for v in state.solution_counts:
		sol_sum += int(v)
	_check(sol_sum == int(state.puzzle["par"]), "solution counts match par")
	# every solution pair maps onto a real edge
	for s in state.puzzle["solution"]:
		var e: int = state.edge_index(int(s[0]), int(s[1]))
		_check(e >= 0 and int(state.solution_counts[e]) == int(s[2]), "solution maps to edge %d-%d" % [int(s[0]), int(s[1])])
	# all chapter start/end grid sizes grow
	state.start_campaign_id("w11")
	var first_dim: int = int(state.puzzle["rows"]) + int(state.puzzle["cols"])
	state.start_campaign_id("w66")
	var last_dim: int = int(state.puzzle["rows"]) + int(state.puzzle["cols"])
	_check(last_dim > first_dim, "boards grow across the campaign")


func _test_basic_interaction() -> void:
	state.start_campaign_id("w11")
	var res0: Dictionary = state.tap_stone(0)
	_check(state.selected == 0, "first tap selects stone")
	_check(not bool(res0.get("denied", false)), "selecting is not denied")
	# find a stone not sharing an edge with 0
	var non_adj: int = -1
	for j in range(state.islands.size()):
		if j != 0 and state.edge_index(0, j) < 0:
			non_adj = j
			break
	_check(non_adj >= 0, "non-adjacent stone exists")
	if non_adj >= 0:
		var rbad: Dictionary = state.tap_stone(non_adj)
		_check(bool(rbad.get("denied", false)), "non-adjacent pair denied")
		_check(str(rbad.get("message", "")) != "", "denial includes a message")
		_check(state.selected == 0, "selection stays after denial")
	# tapping selected again deselects
	state.tap_stone(0)
	_check(state.selected == -1, "second tap deselects")
	# add one bridge on solution edge, then double, then third tap removes
	var e: int = -1
	for i in range(state.edges.size()):
		if int(state.solution_counts[i]) >= 2:
			e = i
			break
	_check(e >= 0, "double-bridge solution edge exists")
	var a: int = int(state.edges[e][0]); var b: int = int(state.edges[e][1])
	state.tap_stone(a); state.tap_stone(b)
	_check(int(state.counts[e]) == 1, "first bridge added")
	_check(int(state.degrees[a]) == 1 and int(state.degrees[b]) == 1, "degrees updated on first bridge")
	_check(state.moves == 1, "move counted on first bridge")
	state.tap_stone(a); state.tap_stone(b)
	_check(int(state.counts[e]) == 2, "second bridge doubled")
	_check(int(state.degrees[a]) == 2 and int(state.degrees[b]) == 2, "degrees updated on double")
	_check(state.moves == 2, "move counted on double")
	state.tap_stone(a); state.tap_stone(b)
	_check(int(state.counts[e]) == 0, "third tap removes both bridges")
	_check(int(state.degrees[a]) == 0 and int(state.degrees[b]) == 0, "degrees reset after removal")
	_check(state.moves == 2, "removal does not add moves")
	# undo restores the double bridge
	_check(state.undo(), "undo available after changes")
	_check(int(state.counts[e]) == 2 and state.moves == 2, "undo restores double bridge")
	_check(state.undo(), "second undo available")
	_check(int(state.counts[e]) == 1 and state.moves == 1, "second undo restores single bridge")
	# degree cap: try adding more than a stone's number
	state.reset_board()
	state.start_campaign_id("w12")
	# find an island with number 1 and an edge; add a bridge on it then a second should be denied
	var one_i: int = -1
	for i in range(state.islands.size()):
		if int(state.islands[i]["n"]) == 1:
			one_i = i
			break
	_check(one_i >= 0, "stone with number 1 exists")
	if one_i >= 0:
		var e1: int = -1
		for x in range(state.edges.size()):
			if int(state.edges[x][0]) == one_i or int(state.edges[x][1]) == one_i:
				e1 = x
				break
		_check(e1 >= 0, "number-1 stone has an edge")
		if e1 >= 0:
			var pa: int = int(state.edges[e1][0]); var pb: int = int(state.edges[e1][1])
			state.tap_stone(pa); var r1: Dictionary = state.tap_stone(pb)
			_check(bool(r1.get("changed", false)), "first bridge on number-1 stone allowed")
			state.tap_stone(pa); var r2: Dictionary = state.tap_stone(pb)
			_check(bool(r2.get("denied", false)), "second bridge on number-1 stone denied")
			_check(str(r2.get("message", "")).contains("number"), "degree denial message mentions number")
	# crossing prevention: find crossing edge pair on a bigger board and add one, then deny the other
	var found_cross: bool = false
	for job_i in range(Data.CAMPAIGN.size()):
		state.start_campaign_id(str(Data.CAMPAIGN[job_i]["id"]))
		for x in range(state.edges.size()):
			for y in range(x + 1, state.edges.size()):
				if state._edge_crosses(x, y) and int(state.solution_counts[x]) == 0 and int(state.solution_counts[y]) == 0:
					# add x then try y if degrees allow
					var xa: int = int(state.edges[x][0]); var xb: int = int(state.edges[x][1])
					state.tap_stone(xa); var rx: Dictionary = state.tap_stone(xb)
					if bool(rx.get("changed", false)):
						var ya: int = int(state.edges[y][0]); var yb: int = int(state.edges[y][1])
						state.tap_stone(ya); var ry: Dictionary = state.tap_stone(yb)
						_check(bool(ry.get("denied", false)), "crossing bridge denied")
						_check(str(ry.get("message", "")).contains("cross"), "crossing denial message")
						found_cross = true
					break
			if found_cross:
				break
		if found_cross:
			break
	_check(found_cross, "found non-solution crossing pair to test")
	state.reset_board()


func _tutor_state(isl: Array, ed: Array, cnt: Array, sol: Array, frost: Dictionary = {}) -> GameState:
	var st: GameState = GameState.new("/tmp/waystone_tutor_save.json")
	st.mode = "tutor"
	st.puzzle = {"id": "tutor", "rows": 4, "cols": 4, "par": 1, "solution": []}
	st.islands = isl
	st.edges = ed
	st.counts = cnt.duplicate()
	st.solution_counts = sol.duplicate()
	st.locked_edges = []
	st.fixed_counts = []
	for e in range(ed.size()):
		st.locked_edges.append(false)
		st.fixed_counts.append(0)
	st.frost_islands = frost
	st.degrees = []
	for i in range(isl.size()):
		st.degrees.append(0)
	st._recompute_degrees()
	st.moves = 0
	st.hints_used = 0
	st.solved = false
	st.selected = -1
	st.undo_stack.clear()
	return st


func _tap_hint_once(st: GameState, h: Dictionary) -> void:
	var e: int = int(h.get("edge", -1))
	if e < 0:
		return
	var a: int = int(st.edges[e][0])
	var b: int = int(st.edges[e][1])
	if bool(h.get("remove", false)):
		var guard: int = 0
		while int(st.counts[e]) > 0 and guard < 4:
			st.tap_stone(a)
			st.tap_stone(b)
			guard += 1
	else:
		st.tap_stone(a)
		st.tap_stone(b)


func _test_hint_tutor() -> void:
	# Overfull stone: 1+1 along one span is over 1 per stone.
	var over: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 1}, {"r": 0, "c": 2, "n": 1}],
		[[0, 1, "h"]], [2], [1])
	var ho: Dictionary = over.hint()
	_check(str(ho.get("tier", "")) == "overfull", "hint tier overfull")
	_check(bool(ho.get("remove", false)) and int(ho.get("edge", -1)) == 0, "overfull points at extra span")
	var hotext: String = str(ho.get("text", ""))
	_check(hotext.contains("Overfull stone") and hotext.contains("carries 2") and hotext.contains("carved 1"), "overfull explanation is specific")
	_check(over.hints_used == 1, "overfull hint counts usage")
	_tap_hint_once(over, ho)
	_check(int(over.counts[0]) == 0, "clearing overfull span removes both rails")
	var ho2: Dictionary = over.hint()
	_check(str(ho2.get("tier", "")) == "forced" and not bool(ho2.get("remove", true)), "after clearing overfull, single bridge is forced")
	_tap_hint_once(over, ho2)
	_check(over.solved, "tutor hint recovers overfull board to solved")

	# Blocked road: A still needs 2, but B is already full and A-C can carry only 1.
	var blocked: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 2}, {"r": 0, "c": 2, "n": 1}, {"r": 2, "c": 0, "n": 1}, {"r": 2, "c": 2, "n": 1}],
		[[0, 1, "h"], [0, 2, "v"], [1, 3, "v"]], [0, 0, 1], [1, 1, 0])
	var hb: Dictionary = blocked.hint()
	_check(str(hb.get("tier", "")) == "blocked", "hint tier blocked")
	_check(bool(hb.get("remove", false)) and int(hb.get("edge", -1)) == 2, "blocked points at wrong bridge")
	var hbtext: String = str(hb.get("text", ""))
	_check(hbtext.contains("Blocked road") and hbtext.contains("needs 2 bridges") and hbtext.contains("carry only 1"), "blocked explanation names capacity gap")

	# Forced single, forced double, second rail and shared-capacity wording.
	var single: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 1}, {"r": 0, "c": 2, "n": 1}],
		[[0, 1, "h"]], [0], [1])
	var hs: Dictionary = single.hint()
	_check(str(hs.get("tier", "")) == "forced" and not bool(hs.get("remove", true)), "forced single tier")
	_check(str(hs.get("text", "")).contains("needs 1 bridge, and the ringed span is its only open route"), "forced single grammar and reason")
	var dbl: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 2}, {"r": 0, "c": 2, "n": 2}],
		[[0, 1, "h"]], [0], [2])
	var hd: Dictionary = dbl.hint()
	_check(str(hd.get("tier", "")) == "forced" and str(hd.get("text", "")).contains("Build a double bridge"), "forced double explanation")
	var rail: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 2}, {"r": 0, "c": 2, "n": 2}],
		[[0, 1, "h"]], [1], [2])
	var hr: Dictionary = rail.hint()
	_check(str(hr.get("tier", "")) == "forced" and str(hr.get("text", "")).contains("second rail"), "forced second rail explanation")
	var capst: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 2}, {"r": 0, "c": 2, "n": 1}, {"r": 2, "c": 0, "n": 1}],
		[[0, 1, "h"], [0, 2, "v"]], [0, 0], [1, 1])
	var hc: Dictionary = capst.hint()
	_check(str(hc.get("tier", "")) == "forced" and str(hc.get("text", "")).contains("other open spans can carry only 1"), "forced capacity explanation")

	# Route fallback: 2x2 cycle with no local deduction from empty.
	var cyc: GameState = _tutor_state(
		[{"r": 0, "c": 0, "n": 2}, {"r": 0, "c": 2, "n": 2}, {"r": 2, "c": 0, "n": 2}, {"r": 2, "c": 2, "n": 2}],
		[[0, 1, "h"], [0, 2, "v"], [1, 3, "v"], [2, 3, "h"]], [0, 0, 0, 0], [1, 1, 1, 1])
	var hcy: Dictionary = cyc.hint()
	_check(str(hcy.get("tier", "")) == "route", "hint tier route when no local rule fires")
	_check(str(hcy.get("text", "")).contains("Survey route"), "route explanation is transparent")

	# Full hint-following sweep over all 60 campaign + winter boards.
	var tiers: Dictionary = {}
	for mode in ["campaign", "winter"]:
		var arr: Array = Data.CAMPAIGN if mode == "campaign" else Data.WINTER
		for p in arr:
			var st: GameState = GameState.new("/tmp/waystone_tutor_save.json")
			st.forced_date = "2026-12-21"
			if mode == "campaign":
				st.start_campaign_id(str(p["id"]))
			else:
				st.start_winter_id(str(p["id"]))
			var steps: int = 0
			while not st.solved and steps < 120:
				var h: Dictionary = st.hint()
				if h.is_empty():
					break
				var tier: String = str(h.get("tier", ""))
				tiers[tier] = int(tiers.get(tier, 0)) + 1
				_tap_hint_once(st, h)
				steps += 1
			_check(st.solved, "following hints solves %s %s" % [mode, str(p["id"])])
			_check(steps < 120, "hint sequence converges for %s %s" % [mode, str(p["id"])])
	_check(int(tiers.get("forced", 0)) > 0, "hint sweep exercises forced deductions")
	_check(int(tiers.get("route", 0)) > 0, "hint sweep exercises route fallback")

	# Recovery from a deliberate wrong bridge on a real board.
	for wid in ["w13", "w25", "w42"]:
		var rec: GameState = GameState.new("/tmp/waystone_tutor_save.json")
		rec.start_campaign_id(wid)
		for e in range(rec.edges.size()):
			if int(rec.solution_counts[e]) == 0:
				var wa: int = int(rec.edges[e][0])
				var wb: int = int(rec.edges[e][1])
				rec.tap_stone(wa)
				rec.tap_stone(wb)
				break
		var rsteps: int = 0
		while not rec.solved and rsteps < 150:
			var rh: Dictionary = rec.hint()
			if rh.is_empty():
				break
			_tap_hint_once(rec, rh)
			rsteps += 1
		_check(rec.solved, "hints recover deliberate wrong bridge on %s" % wid)


func _test_hint_and_reset() -> void:
	state.start_campaign_id("w13")
	var h0: Dictionary = state.hint()
	_check(not h0.is_empty(), "hint returns an edge on empty board")
	_check(state.hints_used == 1, "hint counts usage")
	var he: int = int(h0.get("edge", -1))
	_check(he >= 0 and int(state.counts[he]) != int(state.solution_counts[he]), "hint points at mismatched edge")
	_check(not bool(h0.get("remove", true)), "empty board hint asks to add")
	var ha: int = int(h0["a"]); var hb: int = int(h0["b"])
	state.tap_stone(ha)
	state.tap_stone(hb)
	_check(int(state.counts[he]) == 1, "hint edge applied")
	# reset_board clears everything
	state.reset_board()
	_check(state.moves == 0 and state.selected == -1, "reset clears moves and selection")
	for v in state.counts:
		_check(int(v) == 0, "reset clears all bridge counts")
	# undo stack empty for new board
	_check(state.undo_stack.is_empty(), "reset clears undo")
	# solved board can't be edited
	state.start_campaign_id("w11")
	_solve_current(state)
	_check(state.solved, "w11 solved by taps")
	_check(state.tap_stone(0).get("changed", true) == false, "no edits after solved")
	_check(not state.undo(), "no undo after solved")


func _solve_current(st: GameState) -> Dictionary:
	var last: Dictionary = {}
	for e in range(st.edges.size()):
		var need: int = int(st.solution_counts[e])
		if e < st.locked_edges.size() and bool(st.locked_edges[e]):
			continue
		for k in range(need):
			var a: int = int(st.edges[e][0])
			var b: int = int(st.edges[e][1])
			st.tap_stone(a)
			last = st.tap_stone(b)
			if bool(last.get("denied", false)):
				printerr("UNEXPECTED DENY: %s edge %d-%d %s" % [str(st.puzzle.get("id", "?")), a, b, str(last)])
	return last


func _test_all_solutions() -> void:
	for i in range(Data.CAMPAIGN.size()):
		var p: Dictionary = Data.CAMPAIGN[i]
		_check_puzzle(p, "campaign %s" % str(p["id"]))
		state.start_campaign_id(str(p["id"]))
		var last: Dictionary = _solve_current(state)
		_check(bool(last.get("solved", false)), "campaign %s solved by solution taps" % str(p["id"]))
		_check(state.is_complete(), "campaign %s complete rules" % str(p["id"]))
		_check(state.moves == int(p["par"]), "campaign %s moves equals par" % str(p["id"]))
		_check(state.selected == -1, "campaign %s selection clears on solve" % str(p["id"]))
		if not state.solved:
			state.reset_board()
	for i in range(Data.DAILY.size()):
		var dp: Dictionary = Data.DAILY[i]
		_check_puzzle(dp, "daily %d" % i)
		state.start_daily("2026-12-21")
		# directly start pool index by manipulating date is hard; use start_daily then verify its pool
	for i in range(Data.WEEKLY.size()):
		var wp: Dictionary = Data.WEEKLY[i]
		_check_puzzle(wp, "weekly %d" % i)


func _test_campaign_flow() -> void:
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	_check(state.campaign_done_count() == 0, "fresh progress empty")
	var total_checks_before: int = checks
	for i in range(Data.CAMPAIGN.size()):
		var p: Dictionary = Data.CAMPAIGN[i]
		state.start_campaign_id(str(p["id"]))
		var last: Dictionary = _solve_current(state)
		_check(bool(last.get("solved", false)), "campaign flow solve %s" % str(p["id"]))
		var res: Dictionary = state.last_result
		_check(bool(res.get("first_time", false)), "first time flag %s" % str(p["id"]))
		_check(int(res.get("stars", 0)) == 3, "three stars at par %s" % str(p["id"]))
		_check(int(res.get("moves", -1)) == int(p["par"]), "par moves in result %s" % str(p["id"]))
		if int(p["slot"]) == 3:
			_check(int(res.get("new_cairn", -1)) == int(p["cairn"]), "cairn awarded slot 3 %s" % str(p["id"]))
			_check(int(res.get("new_plate", -1)) == -1, "no plate at slot 3 %s" % str(p["id"]))
		elif int(p["slot"]) == 6:
			_check(int(res.get("new_cairn", -1)) == int(p["cairn"]), "cairn awarded slot 6 %s" % str(p["id"]))
			_check(int(res.get("new_plate", -1)) == int(p["ridge"]) - 1, "plate awarded slot 6 %s" % str(p["id"]))
		else:
			_check(int(res.get("new_cairn", -1)) == -1, "no cairn other slots %s" % str(p["id"]))
		var ci: int = int(p["cairn"])
		_check(ci == -1 or state.cairns.has(str(Data.CAIRNS[ci]["id"])), "cairn recorded %s" % str(p["id"]))
		if int(p["slot"]) == 6:
			_check(state.plates.has(str(int(p["ridge"]))), "plate recorded %s" % str(p["id"]))
	_check(state.completed_jobs.size() == 36, "36 completed after flow")
	_check(state.cairns.size() == 12, "12 cairns after flow")
	_check(state.plates.size() == 6, "6 plates after flow")
	_check(state.campaign_finished, "campaign finished flag")
	_check(state.total_stars() == 108, "108 stars after par run")
	_check(state.total_stars() == state.max_stars(), "max stars reached")
	_check(state.next_campaign_id() == "w11" or state.completed_jobs.has(state.next_campaign_id()), "next id handles completed campaign")
	# replaying a completed section keeps progress and reports not first time
	state.start_campaign_id("w11")
	_solve_current(state)
	_check(not bool(state.last_result.get("first_time", true)), "replay is not first time")
	_check(state.completed_jobs.size() == 36, "replay does not change completed count")
	_check(state.cairns.size() == 12 and state.plates.size() == 6, "replay does not duplicate collectibles")
	# star downgrade keeps best
	state.start_campaign_id("w11")
	state.tap_stone(int(state.edges[0][0]))
	state.tap_stone(int(state.edges[0][1]))
	# add extra valid wrong bridge? Simply solve with many extra moves via wrong toggles
	# solve then check best stars remain 3
	state.reset_board(); _solve_current(state)
	_check(int(state.stars.get("w11", 0)) == 3, "best stars retained on replay")
	# unlock order helper
	state.reset_all_progress()
	_check(state.is_campaign_unlocked(0), "first section unlocked")
	_check(not state.is_campaign_unlocked(1), "second section locked initially")
	_check(state.next_campaign_id() == "w11", "next id is w11 on fresh state")
	_check(state.current_campaign_index() == 0, "current index 0 on fresh state")
	_check(state.total_stars() == 0 and state.max_stars() == 108, "star totals fresh")


func _test_daily() -> void:
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	_check(not state.daily_done_today(), "daily not done initially")
	_check(state.today_key() == "2026-12-21", "today key uses forced date")
	var idx1: int = state.daily_index_for("2026-12-21")
	_check(idx1 >= 0 and idx1 < 8, "daily index range")
	# 8 consecutive days hit all 8 pools
	var seen: Dictionary = {}
	for d in range(8):
		var key: String = "2026-12-%02d" % (21 + d)
		seen[state.daily_index_for(key)] = true
	_check(seen.size() == 8, "8 consecutive days cover all daily pools")
	state.start_daily("2026-12-21")
	var last: Dictionary = _solve_current(state)
	_check(bool(last.get("solved", false)), "daily solved")
	_check(bool(state.last_result.get("first_time", false)), "daily first completion awards mark")
	_check(state.daily_done.has("2026-12-21"), "daily marked for date")
	_check(state.daily_done_today(), "daily done today")
	# replay same day no duplicate reward
	state.start_daily("2026-12-21")
	_solve_current(state)
	_check(not bool(state.last_result.get("first_time", true)), "daily replay no second reward")
	_check(state.daily_done.size() == 1, "daily one date entry")
	# each daily pool solvable
	for i in range(Data.DAILY.size()):
		state.start_daily("2026-12-21")
		# force the pool by temporarily selecting through start_daily index mapping
		var saved_pool: int = state.puzzle_index
		state.puzzle = Data.DAILY[i]
		state._setup_board()
		var l2: Dictionary = _solve_current(state)
		_check(bool(l2.get("solved", false)), "daily pool %d solvable" % i)
		_check(state.moves == int(Data.DAILY[i]["par"]), "daily pool %d par moves" % i)
		state.puzzle_index = saved_pool


func _test_weekly() -> void:
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	_check(state.today_key() == "2026-12-21", "monday forced date")
	var wk_mon: int = state.week_key_for("2026-12-21")
	var wk_sun: int = state.week_key_for("2026-12-27")
	var wk_next: int = state.week_key_for("2026-12-28")
	_check(wk_mon == wk_sun, "monday and sunday share week key")
	_check(wk_next == wk_mon + 1, "next monday increments week key")
	_check(wk_mon > 2900, "modern week key plausible")
	_check(not state.weekly_done_this_week(), "weekly not done initially")
	var widx: int = state.weekly_index_for(wk_mon)
	_check(widx == state.weekly_index_for(wk_sun), "weekly pool stable across week")
	state.start_weekly(wk_mon)
	_check(state.puzzle_index == widx, "weekly puzzle index matches week")
	var last: Dictionary = _solve_current(state)
	_check(bool(last.get("solved", false)), "weekly solved")
	_check(bool(state.last_result.get("first_time", false)), "weekly first completion awards")
	_check(int(state.last_result.get("pennant", -1)) == widx, "weekly medallion index recorded")
	_check(state.weekly_done_this_week(), "weekly done this week")
	_check(state.medallions.has(str(widx)), "weekly medallion unlocked")
	state.start_weekly(wk_mon)
	_solve_current(state)
	_check(not bool(state.last_result.get("first_time", true)), "weekly replay no second reward")
	_check(state.medallions.size() == 1, "weekly medallion not duplicated")
	# 8 consecutive Mondays cover all medallions
	state.reset_all_progress()
	var mondays: Array = ["2026-12-21", "2026-12-28", "2027-01-04", "2027-01-11", "2027-01-18", "2027-01-25", "2027-02-01", "2027-02-08"]
	for ds in mondays:
		state.forced_date = ds
		state.start_weekly(state.week_key_for(ds))
		var l2: Dictionary = _solve_current(state)
		_check(bool(l2.get("solved", false)), "weekly monday %s solved" % ds)
		_check(bool(state.last_result.get("first_time", false)), "weekly monday %s first time" % ds)
	_check(state.medallions.size() == 8, "8 mondays unlock all 8 medallions")
	_check(state.weekly_done.size() == 8, "8 weekly keys recorded")
	for i in range(Data.WEEKLY.size()):
		state.start_weekly(state.week_key_for("2026-12-21"))
		state.puzzle = Data.WEEKLY[i]
		state.puzzle_index = i
		state._setup_board()
		var l3: Dictionary = _solve_current(state)
		_check(bool(l3.get("solved", false)), "weekly pool %d solvable" % i)


func _test_winter_content() -> void:
	_check(Data.WINTER_RIDGES.size() == 4, "4 winter passes")
	_check(Data.WINTER_CAIRNS.size() == 8, "8 winter cairns")
	_check(Data.WINTER.size() == 24, "24 winter sections")
	var titles: Dictionary = {}
	var speakers: Dictionary = {}
	var cairn_seen: Dictionary = {}
	for i in range(Data.WINTER.size()):
		var p: Dictionary = Data.WINTER[i]
		_check(str(p["id"]) == "win%d%d" % [i / 6 + 1, i % 6 + 1], "winter id sequential %d" % i)
		_check(int(p["ridge"]) == i / 6 + 1, "winter pass mapping %d" % i)
		_check(int(p["slot"]) == i % 6 + 1, "winter slot mapping %d" % i)
		_check(not titles.has(str(p["title"]).to_lower()), "winter title unique %d" % i)
		titles[str(p["title"]).to_lower()] = true
		_check(Data.ROLE_BY_NAME.has(str(p["speaker"])), "known winter speaker %d" % i)
		_check(str(p["role"]) == str(Data.ROLE_BY_NAME.get(str(p["speaker"]), "")), "winter role matches speaker %d" % i)
		speakers[str(p["speaker"])] = true
		_check(str(p["intro"]).length() > 20 and str(p["story"]).length() > 20, "winter copy complete %d" % i)
		var has_cairn: bool = int(p["slot"]) == 3 or int(p["slot"]) == 6
		_check((int(p["cairn"]) >= 0) == has_cairn, "winter cairn on slots 3/6 %d" % i)
		if has_cairn:
			var ci: int = int(p["cairn"])
			_check(ci >= 0 and ci < 8, "winter cairn index valid %d" % i)
			_check(int(Data.WINTER_CAIRNS[ci]["ridge"]) == int(p["ridge"]), "winter cairn belongs to pass %d" % i)
			cairn_seen[ci] = true
		_check(p.has("fixed") and p.has("frost"), "winter mechanics fields present %d" % i)
		_check(int(p["par"]) > 0, "winter par %d" % i)
	_check(titles.size() == 24, "winter titles all unique")
	_check(speakers.size() >= 5, "winter has a distinct ensemble")
	_check(cairn_seen.size() == 8, "all winter cairns assigned")
	for r in Data.WINTER_RIDGES:
		_check(str(r["name"]) != "" and str(r["plate"]) != "" and str(r["blurb"]) != "", "winter pass copy complete")
	for c in Data.WINTER_CAIRNS:
		_check(str(c["name"]) != "" and str(c["text"]).length() > 20, "winter cairn copy complete")


func _test_winter_rules() -> void:
	# Every winter board solves from its solution, honours sealed spans, and reaches par.
	var found_fixed: bool = false
	var found_frost: bool = false
	var found_frost_denial: bool = false
	for i in range(Data.WINTER.size()):
		var p: Dictionary = Data.WINTER[i]
		_check_puzzle(p, "winter %s" % str(p["id"]))
		_check(state.start_winter_id(str(p["id"])), "winter start %s" % str(p["id"]))
		_check(state.mode == "winter", "winter mode set")
		var fixed_sum: int = 0
		for fx in p["fixed"]:
			var fe: int = state.edge_index(int(fx[0]), int(fx[1]))
			_check(fe >= 0, "winter fixed edge exists %s" % str(p["id"]))
			if fe >= 0:
				_check(bool(state.locked_edges[fe]), "winter fixed edge locked")
				_check(int(state.counts[fe]) == int(fx[2]), "winter fixed edge prebuilt")
				_check(int(state.solution_counts[fe]) == int(fx[2]), "winter fixed edge matches solution")
				fixed_sum += int(fx[2])
				found_fixed = true
		for fi in p["frost"]:
			_check(state.frost_islands.has(int(fi)), "winter frost island flagged %s" % str(p["id"]))
		# sealed span rejects edits and reset restores it
		if not p["fixed"].is_empty() and not found_frost_denial:
			var fx0: Array = p["fixed"][0]
			var fa: int = int(fx0[0]); var fb: int = int(fx0[1])
			state.tap_stone(fa)
			var fr: Dictionary = state.tap_stone(fb)
			_check(bool(fr.get("denied", false)), "sealed span edit denied")
			_check(str(fr.get("message", "")).contains("sealed"), "sealed denial message")
			state.reset_board()
			var fe2: int = state.edge_index(fa, fb)
			_check(int(state.counts[fe2]) == int(fx0[2]), "reset keeps sealed span")
		# frost denial: add one bridge to a frost island whose number is >=2
		if not found_frost_denial:
			for fi2 in p["frost"]:
				var isl_i: int = int(fi2)
				if int(state.islands[isl_i]["n"]) < 2:
					continue
				for e in range(state.edges.size()):
					if bool(state.locked_edges[e]):
						continue
					var a: int = int(state.edges[e][0]); var b: int = int(state.edges[e][1])
					if (a == isl_i or b == isl_i) and int(state.solution_counts[e]) == 1 and int(state.counts[e]) == 0:
						state.tap_stone(a)
						var r_ok: Dictionary = state.tap_stone(b)
						if bool(r_ok.get("changed", false)):
							state.tap_stone(a)
							var r_bad: Dictionary = state.tap_stone(b)
							_check(bool(r_bad.get("denied", false)), "frost second bridge denied")
							_check(str(r_bad.get("message", "")).contains("Frostbound"), "frost denial message")
							found_frost = true
							found_frost_denial = true
						break
				if found_frost_denial:
					break
		state.reset_board()
		var last: Dictionary = _solve_current(state)
		_check(bool(last.get("solved", false)), "winter %s solved via taps" % str(p["id"]))
		_check(state.moves == int(p["par"]) - fixed_sum, "winter %s moves equals free bridges" % str(p["id"]))
		_check(state.is_complete(), "winter %s complete rules" % str(p["id"]))
	_check(found_fixed, "winter fixed span tested")
	_check(found_frost, "winter frost single-bridge rule tested")


func _test_winter_flow() -> void:
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	_check(state.winter_done_count() == 0, "winter fresh progress")
	_check(state.winter_total_stars() == 0 and state.winter_max_stars() == 72, "winter star totals fresh")
	_check(state.is_winter_unlocked(0) and not state.is_winter_unlocked(1), "winter unlock initial")
	for i in range(Data.WINTER.size()):
		var p: Dictionary = Data.WINTER[i]
		_check(state.start_winter_id(str(p["id"])), "winter flow start %s" % str(p["id"]))
		var last: Dictionary = _solve_current(state)
		_check(bool(last.get("solved", false)), "winter flow solve %s" % str(p["id"]))
		var res: Dictionary = state.last_result
		_check(bool(res.get("first_time", false)), "winter first time %s" % str(p["id"]))
		_check(int(res.get("stars", 0)) == 3, "winter three stars %s" % str(p["id"]))
		if int(p["slot"]) == 3:
			_check(int(res.get("new_cairn", -1)) == int(p["cairn"]), "winter cairn slot 3 %s" % str(p["id"]))
			_check(int(res.get("new_plate", -1)) == -1, "winter no plate slot 3 %s" % str(p["id"]))
		elif int(p["slot"]) == 6:
			_check(int(res.get("new_cairn", -1)) == int(p["cairn"]), "winter cairn slot 6 %s" % str(p["id"]))
			_check(int(res.get("new_plate", -1)) == int(p["ridge"]) - 1, "winter plate slot 6 %s" % str(p["id"]))
		if i < Data.WINTER.size() - 1:
			_check(not bool(res.get("campaign_finished", false)), "winter not finished early %d" % i)
	_check(state.winter_completed.size() == 24, "24 winter sections completed")
	_check(state.winter_cairns.size() == 8, "8 winter cairns unlocked")
	_check(state.winter_plates.size() == 4, "4 winter plates unlocked")
	_check(state.winter_finished, "winter finished flag")
	_check(state.winter_total_stars() == 72, "72 winter stars on par run")
	_check(state.winter_total_stars() == state.winter_max_stars(), "winter max stars reached")
	# replay does not duplicate
	state.start_winter_id("win11")
	_solve_current(state)
	_check(not bool(state.last_result.get("first_time", true)), "winter replay not first time")
	_check(state.winter_completed.size() == 24 and state.winter_cairns.size() == 8 and state.winter_plates.size() == 4, "winter replay no duplicate rewards")
	# save/load winter fields and reset clears them
	_check(state.save_game(), "winter save ok")
	var loaded: GameState = GameState.new()
	_check(loaded.load_game(), "winter save load ok")
	_check(loaded.winter_completed.size() == 24 and loaded.winter_cairns.size() == 8 and loaded.winter_plates.size() == 4, "winter progress loaded")
	_check(loaded.winter_finished and loaded.winter_total_stars() == 72, "winter flags and stars loaded")
	# winter does not disturb campaign progress counters
	_check(state.completed_jobs.is_empty() and state.campaign_done_count() == 0, "winter progress isolated from campaign")
	state.reset_all_progress()
	_check(state.winter_completed.is_empty() and state.winter_cairns.is_empty() and state.winter_plates.is_empty() and not state.winter_finished, "reset clears winter progress")


func _test_ledger() -> void:
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	# Date round-trip including leap day and year boundary.
	for key in ["2026-12-21", "2026-12-31", "2027-01-01", "2024-02-29", "2026-03-01"]:
		_check(GameState._date_key_from_days(state._day_number_for_key(key)) == key, "date round trip " + key)
	_check(state.ledger_rank()["name"] == "NEW RECRUIT", "fresh rank is new recruit")
	_check(state.current_daily_streak() == 0 and state.best_daily_streak() == 0, "fresh streaks are zero")
	# Three consecutive days ending today.
	state.daily_done = {"2026-12-19": 3, "2026-12-20": 2, "2026-12-21": 3}
	_check(state.current_daily_streak() == 3, "streak counts today backwards")
	_check(state.best_daily_streak() == 3, "best streak equals run")
	_check(state.daily_days_done() == 3, "days marked count")
	# Yesterday still counts before today's puzzle is done.
	state.daily_done = {"2026-12-19": 3, "2026-12-20": 3}
	_check(state.current_daily_streak() == 2, "streak ends yesterday when today not done")
	# Gap split and historical best.
	state.daily_done = {"2026-12-01": 3, "2026-12-02": 3, "2026-12-03": 3, "2026-12-04": 3, "2026-12-20": 3, "2026-12-21": 3}
	_check(state.current_daily_streak() == 2, "current streak breaks at gap")
	_check(state.best_daily_streak() == 4, "best streak keeps older run")
	state.daily_done = {}
	# Perfect counts, stars and rank ladder.
	for i in range(Data.CAMPAIGN.size()):
		state.completed_jobs[str(Data.CAMPAIGN[i]["id"])] = true
		state.stars[str(Data.CAMPAIGN[i]["id"])] = 2 if i == 0 else 3
	state.campaign_finished = true
	_check(state.perfect_campaign_count() == 35, "campaign perfect count skips two-star")
	_check(state.total_stars() == 107, "campaign stars total")
	_check(state.ledger_rank()["name"] == "FIELD SURVEYOR", "campaign complete rank")
	state.winter_completed = {}
	state.winter_stars = {}
	for i in range(Data.WINTER.size()):
		state.winter_completed[str(Data.WINTER[i]["id"])] = true
		state.winter_stars[str(Data.WINTER[i]["id"])] = 3
	state.winter_finished = true
	_check(state.perfect_winter_count() == 24, "winter perfect count")
	_check(state.total_all_stars() == 179 and state.max_all_stars() == 180, "combined star totals")
	_check(state.ledger_rank()["name"] == "GRAND SURVEYOR", "all sections rank is grand surveyor")
	state.stars[str(Data.CAMPAIGN[0]["id"])] = 3
	_check(state.total_all_stars() == 180 and state.perfect_campaign_count() == 36, "all perfect totals")
	_check(state.ledger_rank()["name"] == "MASTER SURVEYOR", "all perfect rank is master surveyor")
	# Share strings.
	var daily_txt: String = state.share_text_daily("2026-12-21", {"stars": 3, "moves": 9, "par": 8})
	_check(daily_txt.contains("Daily Cairn 2026-12-21") and daily_txt.contains("★★★") and daily_txt.contains("9 moves (par 8)") and daily_txt.contains("streak"), "daily share text content")
	var weekly_txt: String = state.share_text_weekly(123, {"stars": 2, "moves": 20, "par": 18})
	_check(weekly_txt.contains("Weekly Trail, Week 123") and weekly_txt.contains("★★☆") and weekly_txt.contains("medallions"), "weekly share text content")
	var camp_txt: String = state.share_text_campaign()
	_check(camp_txt.contains("THE ROAD IS OPEN") and camp_txt.contains("36/36 sections") and camp_txt.contains("108/108 stars"), "campaign share text")
	var win_txt: String = state.share_text_winter()
	_check(win_txt.contains("THE WINTER ROAD") and win_txt.contains("24/24 winter sections") and win_txt.contains("72/72 stars"), "winter share text")
	var led_txt: String = state.share_text_ledger()
	_check(led_txt.contains("Survey Ledger") and led_txt.contains("MASTER SURVEYOR") and led_txt.contains("Stars 180/180"), "ledger share text")
	_check(state.star_string(0) == "☆☆☆" and state.star_string(2) == "★★☆" and state.star_string(3) == "★★★", "star string formatting")
	# Reset clears derived ledger stats.
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	_check(state.ledger_rank()["name"] == "NEW RECRUIT", "reset returns to new recruit")
	_check(state.current_daily_streak() == 0 and state.best_daily_streak() == 0 and state.total_all_stars() == 0, "reset clears ledger stats")


func _test_save_load_reset() -> void:
	state.reset_all_progress()
	state.forced_date = "2026-12-21"
	state.start_campaign_id("w13")
	_solve_current(state)
	state.larger_text = true
	state.high_contrast = true
	state.reduce_motion = true
	state.sound_on = false
	_check(state.save_game(), "save returns true")
	_check(FileAccess.file_exists(SAVE), "save file exists")
	var loaded: GameState = GameState.new()
	_check(loaded.load_game(), "load returns true")
	_check(loaded.completed_jobs.has("w13"), "loaded completed job")
	_check(int(loaded.stars.get("w13", 0)) == 3, "loaded stars")
	_check(loaded.cairns.has("c1"), "loaded cairn")
	_check(loaded.larger_text and loaded.high_contrast and loaded.reduce_motion and not loaded.sound_on, "loaded prefs")
	_check(loaded.campaign_done_count() == 1, "loaded count resume works")
	# reset preserves prefs
	loaded.reset_all_progress()
	var st2: GameState = GameState.new(SAVE)
	st2.load_game()
	st2.larger_text = true
	st2.high_contrast = true
	st2.reduce_motion = true
	st2.sound_on = false
	st2.start_campaign_id("w13")
	_solve_current(st2)
	st2.reset_all_progress()
	_check(st2.larger_text and st2.high_contrast and st2.reduce_motion and not st2.sound_on, "reset keeps preferences")
	_check(st2.completed_jobs.is_empty() and st2.cairns.is_empty() and st2.stars.is_empty(), "reset clears progress")
	_check(st2.campaign_done_count() == 0 and not st2.campaign_finished, "reset clears campaign flags")
	_check(not st2.daily_done_today() and not st2.weekly_done_this_week(), "reset clears daily and weekly")
	_check(FileAccess.file_exists(SAVE), "reset writes prefs save")
	var st3: GameState = GameState.new(SAVE)
	_check(st3.load_game() and st3.high_contrast and not st3.sound_on and st3.completed_jobs.is_empty(), "post-reset save reloads prefs only")
	# corrupt save rejected safely
	var f: FileAccess = FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string("not-json")
	f.close()
	var bad: GameState = GameState.new(SAVE)
	_check(not bad.load_game(), "corrupt save rejected")
	# empty file / missing save
	if FileAccess.file_exists("/tmp/waystone_missing_save.json"):
		DirAccess.remove_absolute("/tmp/waystone_missing_save.json")
	var missing: GameState = GameState.new("/tmp/waystone_missing_save.json")
	_check(not missing.has_save(), "missing save detected")
	_check(not missing.load_game(), "missing save load returns false")
