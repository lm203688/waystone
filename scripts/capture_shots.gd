extends SceneTree
# Deterministic screenshot driver for Waystone: A Bridge Puzzle.
# Run with xvfb-run; set WAYSTONE_SHOT_DIR and window resolution per tier.

const Data = preload("res://scripts/data.gd")

var main: Control
var out_dir: String = ""
var shot_count: int = 0
var save_path: String = "/tmp/waystone_capture_save.json"
var date_str: String = "2026-12-21"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(filename: String, keep_toast: bool = false) -> void:
	if not keep_toast:
		main._toast_panel.visible = false
		main._toast_left = 0.0
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir.path_join(filename)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("failed to save " + path)
	else:
		shot_count += 1
		print("shot ", filename, " ", img.get_width(), "x", img.get_height())


func _find(node: Node, target: String) -> Node:
	if node == null:
		return null
	if node.name == target:
		return node
	for c in node.get_children():
		var f: Node = _find(c, target)
		if f != null:
			return f
	return null


func _press(target: String) -> void:
	var b: Button = _find(main, target) as Button
	if b != null:
		b.pressed.emit()
	else:
		push_error("missing button: " + target)


func _apply_units(solution: Array, max_units: int) -> int:
	var done: int = 0
	var st = main.state
	for mv in solution:
		if done >= max_units:
			break
		var a: int = int(mv[0]); var b: int = int(mv[1]); var mult: int = int(mv[2])
		var e_skip: int = st.edge_index(a, b)
		if e_skip >= 0 and e_skip < st.locked_edges.size() and bool(st.locked_edges[e_skip]):
			continue
		for k in range(mult):
			if done >= max_units:
				break
			_press("Stone%d" % a)
			_press("Stone%d" % b)
			done += 1
	return done


func _sync_solution(solution: Array) -> void:
	var s = main.state
	for mv in solution:
		var a: int = int(mv[0]); var b: int = int(mv[1]); var target: int = int(mv[2])
		var e: int = s.edge_index(a, b)
		if e < 0:
			push_error("missing edge in sync %d-%d" % [a, b])
			continue
		var cur: int = int(s.counts[e])
		if cur < target:
			for k in range(target - cur):
				_press("Stone%d" % a)
				_press("Stone%d" % b)
		elif cur > target:
			# cur==2, target==0: a third tap clears both bridges
			_press("Stone%d" % a)
			_press("Stone%d" % b)


func _jump_to_idx(idx: int, units_done: int = 0, hc: bool = false, larger: bool = false) -> void:
	main._close_modal()
	var s = main.state
	s.larger_text = larger
	s.high_contrast = hc
	s.reduce_motion = false
	s.sound_on = true
	var p: Dictionary = Data.CAMPAIGN[idx]
	main._show_game("campaign", str(p["id"]))
	await _frames(2)
	if units_done > 0:
		_apply_units(p["solution"], units_done)
	await _frames(1)


func _advance_story_to_board() -> void:
	var guard: int = 0
	while main._screen == "game" and main._modal_kind != "" and guard < 8:
		guard += 1
		match main._modal_kind:
			"story":
				_press("StoryContinueButton")
			"cairn":
				_press("CairnContinueButton")
			"plate":
				_press("PlateContinueButton")
			"ridge_intro":
				_press("RidgeStartButton")
			_:
				break
		await _frames(2)


func _run() -> void:
	out_dir = OS.get_environment("WAYSTONE_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	OS.set_environment("WAYSTONE_SAVE", save_path)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene: PackedScene = load("res://scenes/Waystone.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _frames(4)
	main.forced_date = date_str
	main.state.reset_all_progress()
	main._show_title()
	await _frames(2)

	# 01 Title
	await _shot("01_title.png")

	# 02 How to play
	_press("HowToPlayButton"); await _frames(2)
	await _shot("02_how_to_play.png")
	_press("HowToCloseButton"); await _frames(1)

	# 03 Campaign w11 fresh board
	_press("StartButton"); await _frames(2)
	await _shot("03_campaign_start.png")

	# 04 Selected stone with ringed neighbours
	var p0: Dictionary = Data.CAMPAIGN[0]
	var e0a: int = int(p0["solution"][0][0])
	_press("Stone%d" % e0a); await _frames(1)
	await _shot("04_stone_selected.png")
	_press("Stone%d" % e0a); await _frames(1)

	# 05 A few bridges plus hint rings on w11
	_apply_units(p0["solution"], 3); await _frames(1)
	_press("HintButton"); await _frames(2)
	await _shot("05_hint_and_bridges.png")
	_sync_solution(p0["solution"]); await _frames(1)

	# 06 Section clear story modal
	await _shot("06_story_section_clear.png")
	_press("StoryContinueButton"); await _frames(2)

	# Solve w12 -> w13 partial board
	_sync_solution(Data.CAMPAIGN[1]["solution"]); await _frames(1)
	await _advance_story_to_board(); await _frames(1)
	_apply_units(Data.CAMPAIGN[2]["solution"], 4); await _frames(1)
	await _shot("07_mid_board_w13.png")

	# 08 Cairn restored modal on w13
	_sync_solution(Data.CAMPAIGN[2]["solution"]); await _frames(1)
	_press("StoryContinueButton"); await _frames(2)
	await _shot("08_cairn_restored.png")
	_press("CairnContinueButton"); await _frames(2)

	# w14, w15 then w16 -> plate modal
	for idx in [3, 4]:
		_sync_solution(Data.CAMPAIGN[idx]["solution"]); await _frames(1)
		await _advance_story_to_board(); await _frames(1)
	_sync_solution(Data.CAMPAIGN[5]["solution"]); await _frames(1)
	_press("StoryContinueButton"); await _frames(2)
	_press("CairnContinueButton"); await _frames(2)
	await _shot("09_ridge_plate.png")
	_press("PlateContinueButton"); await _frames(2)
	await _shot("10_ridge_intro.png")
	_press("RidgeStartButton"); await _frames(2)
	await _shot("11_ridge2_board.png")

	# 12 Mid-board w24 (index 23) with some bridges laid
	await _jump_to_idx(23, 7)
	await _shot("12_mid_board_w24.png")

	# 13 Denied non-collinear tap with toast
	var s = main.state
	var non_col: int = -1
	for j in range(1, s.islands.size()):
		var a: Dictionary = s.islands[0]; var b: Dictionary = s.islands[j]
		if int(a["r"]) != int(b["r"]) and int(a["c"]) != int(b["c"]):
			non_col = j
			break
	main._close_modal()
	await _jump_to_idx(8, 3)
	# select stone 0 if not selected, then tap the non-collinear stone
	_press("Stone0"); await _frames(1)
	_press("Stone%d" % non_col); await _frames(2)
	await _shot("13_denied_tap.png", true)

	# 14 Late ridge board w62 (index 31)
	await _jump_to_idx(31, 9)
	await _shot("14_late_board_w62.png")

	# 15 Daily Cairn board
	main._show_title(); await _frames(2)
	_press("DailyButton"); await _frames(2)
	await _shot("15_daily_cairn_board.png")

	# 16 Daily Cairn result
	_sync_solution(main.state.puzzle["solution"]); await _frames(2)
	await _shot("16_daily_cairn_result.png")
	_press("ModeResultButton"); await _frames(2)

	# 17 Weekly Trail board
	_press("WeeklyButton"); await _frames(2)
	await _shot("17_weekly_trail_board.png")

	# 18 Weekly medallion result
	_sync_solution(main.state.puzzle["solution"]); await _frames(2)
	await _shot("18_weekly_medallion_result.png")
	_press("ModeResultButton"); await _frames(2)

	# 19 High contrast board with hint
	await _jump_to_idx(7, 5, true, false)
	_press("HintButton"); await _frames(2)
	await _shot("19_high_contrast_board.png")
	main.state.high_contrast = false
	main.state.save_game()

	# 20 Settings
	main._show_title(); await _frames(2)
	_press("SettingsButton"); await _frames(2)
	await _shot("20_settings.png")
	_press("SettingsCloseButton"); await _frames(1)

	# 21 Larger text board
	await _jump_to_idx(14, 4, false, true)
	await _shot("21_larger_text_board.png")
	main.state.larger_text = false
	main.state.save_game()

	# Seed near-complete progress so the true final solve unlocks last cairn, plate and ending
	s = main.state
	s.larger_text = false
	s.high_contrast = false
	s.reduce_motion = false
	s.sound_on = true
	s.completed_jobs = {}
	s.stars = {}
	for i in range(35):
		var pj: Dictionary = Data.CAMPAIGN[i]
		s.completed_jobs[str(pj["id"])] = true
		s.stars[str(pj["id"])] = 3
	s.cairns = {}
	for ci in range(11):
		s.cairns[str(Data.CAIRNS[ci]["id"])] = true
	s.plates = {"1": true, "2": true, "3": true, "4": true, "5": true}
	s.campaign_finished = false
	s.save_game()
	await _jump_to_idx(35, 0)
	# 22 Ending summit modal after final solve
	_sync_solution(main.state.puzzle["solution"]); await _frames(2)
	if main._modal_kind == "story":
		_press("StoryContinueButton"); await _frames(2)
	if main._modal_kind == "cairn":
		_press("CairnContinueButton"); await _frames(2)
	if main._modal_kind == "plate":
		_press("PlateContinueButton"); await _frames(2)
	if main._modal_kind != "ending":
		push_error("expected ending modal, got: " + main._modal_kind)
	await _shot("22_ending_summit.png")
	_press("EndingReturnButton"); await _frames(2)

	# 23 Field Atlas with full campaign + medallion collection
	s = main.state
	for mi in range(Data.MEDALLION_NAMES.size()):
		s.medallions[str(mi)] = true
	s.save_game()
	main._show_title(); await _frames(2)
	_press("AlbumButton"); await _frames(2)
	await _shot("23_field_atlas.png")
	_press("AlbumCloseButton"); await _frames(1)

	# 24 Ridge 5 board (w55 index 28) partial
	await _jump_to_idx(28, 10)
	await _shot("24_ridge5_board.png")

	# 25 Completed title
	main._show_title(); await _frames(2)
	await _shot("25_title_complete.png")

	# ── Winter Survey showcase (M2) ─────────────────────────────────────
	s = main.state
	s.larger_text = false
	s.high_contrast = false
	s.reduce_motion = false
	s.sound_on = true
	# 26 Fresh winter board with sealed span and frostbound stone
	_press("WinterButton"); await _frames(2)
	await _shot("26_winter_board.png")
	# 27 Sealed span denial toast
	var w11: Dictionary = Data.WINTER[0]
	var wfx: Array = w11["fixed"][0]
	_press("Stone%d" % int(wfx[0])); await _frames(1)
	_press("Stone%d" % int(wfx[1])); await _frames(2)
	await _shot("27_winter_sealed.png", true)
	_press("Stone%d" % int(wfx[0])); await _frames(1)
	# 28 Winter bridges plus hint
	_apply_units(w11["solution"], 4); await _frames(1)
	_press("HintButton"); await _frames(2)
	await _shot("28_winter_bridges.png")

	# 29 Winter cairn modal on win13
	s.winter_completed = {"win11": true, "win12": true}
	s.winter_stars = {"win11": 3, "win12": 3}
	s.winter_cairns = {}
	s.winter_plates = {}
	s.winter_finished = false
	main._show_game("winter", "win13"); await _frames(2)
	_sync_solution(Data.WINTER[2]["solution"]); await _frames(2)
	_press("StoryContinueButton"); await _frames(2)
	await _shot("29_winter_cairn.png")
	_press("CairnContinueButton"); await _frames(2)

	# 30 Winter pass plate + 31 pass intro on win16
	s.winter_completed = {}
	s.winter_stars = {}
	for wi in range(5):
		s.winter_completed[str(Data.WINTER[wi]["id"])] = true
		s.winter_stars[str(Data.WINTER[wi]["id"])] = 3
	s.winter_cairns = {"wc1": true}
	s.winter_plates = {}
	s.winter_finished = false
	s.save_game()
	main._show_game("winter", "win16"); await _frames(2)
	_sync_solution(Data.WINTER[5]["solution"]); await _frames(2)
	_press("StoryContinueButton"); await _frames(2)
	_press("CairnContinueButton"); await _frames(2)
	await _shot("30_winter_pass_plate.png")
	_press("PlateContinueButton"); await _frames(2)
	await _shot("31_winter_pass_intro.png")
	_press("RidgeStartButton"); await _frames(2)

	# 32 Winter ending after final section win46
	s.winter_completed = {}
	s.winter_stars = {}
	for wi2 in range(23):
		s.winter_completed[str(Data.WINTER[wi2]["id"])] = true
		s.winter_stars[str(Data.WINTER[wi2]["id"])] = 3
	s.winter_cairns = {}
	for ci2 in range(7):
		s.winter_cairns[str(Data.WINTER_CAIRNS[ci2]["id"])] = true
	s.winter_plates = {"1": true, "2": true, "3": true}
	s.winter_finished = false
	s.save_game()
	main._show_game("winter", "win46"); await _frames(2)
	_sync_solution(Data.WINTER[23]["solution"]); await _frames(2)
	_press("StoryContinueButton"); await _frames(2)
	_press("CairnContinueButton"); await _frames(2)
	_press("PlateContinueButton"); await _frames(2)
	await _shot("32_winter_ending.png")
	_press("EndingReturnButton"); await _frames(2)

	# 33 Both surveys complete on title
	await _shot("33_title_both_complete.png")

	# ── Survey Ledger & shareable results (M3) ──────────────────────────
	s = main.state
	# 34 Ledger at a mid-survey snapshot with a live daily streak
	s.completed_jobs = {}
	s.stars = {}
	for i3 in range(18):
		var cj: Dictionary = Data.CAMPAIGN[i3]
		s.completed_jobs[str(cj["id"])] = true
		s.stars[str(cj["id"])] = 2 if i3 in [4, 11, 15, 17] else 3
	s.cairns = {}
	for ci3 in range(6):
		s.cairns[str(Data.CAIRNS[ci3]["id"])] = true
	s.plates = {"1": true, "2": true, "3": true}
	s.campaign_finished = false
	s.winter_completed = {}
	s.winter_stars = {}
	for wi3 in range(9):
		var wj: Dictionary = Data.WINTER[wi3]
		s.winter_completed[str(wj["id"])] = true
		s.winter_stars[str(wj["id"])] = 2 if wi3 in [2, 8] else 3
	s.winter_cairns = {"wc1": true, "wc2": true, "wc3": true}
	s.winter_plates = {"1": true}
	s.winter_finished = false
	s.daily_done = {"2026-12-18": 3, "2026-12-19": 2, "2026-12-20": 3, "2026-12-21": 3}
	s.weekly_done = {"2910": 1, "2911": 2}
	s.medallions = {"1": true, "2": true}
	s.save_game()
	main._show_title(); await _frames(2)
	_press("LedgerButton"); await _frames(2)
	await _shot("34_survey_ledger.png")
	_press("LedgerCloseButton"); await _frames(1)

	# 35 Ledger at full mastery with a 12-day best streak
	s.completed_jobs = {}
	s.stars = {}
	for i4 in range(Data.CAMPAIGN.size()):
		var cj2: Dictionary = Data.CAMPAIGN[i4]
		s.completed_jobs[str(cj2["id"])] = true
		s.stars[str(cj2["id"])] = 3
	s.cairns = {}
	for ci4 in range(Data.CAIRNS.size()):
		s.cairns[str(Data.CAIRNS[ci4]["id"])] = true
	s.plates = {"1": true, "2": true, "3": true, "4": true, "5": true, "6": true}
	s.campaign_finished = true
	s.winter_completed = {}
	s.winter_stars = {}
	for wi4 in range(Data.WINTER.size()):
		var wj2: Dictionary = Data.WINTER[wi4]
		s.winter_completed[str(wj2["id"])] = true
		s.winter_stars[str(wj2["id"])] = 3
	s.winter_cairns = {}
	for wci4 in range(Data.WINTER_CAIRNS.size()):
		s.winter_cairns[str(Data.WINTER_CAIRNS[wci4]["id"])] = true
	s.winter_plates = {"1": true, "2": true, "3": true, "4": true}
	s.winter_finished = true
	s.daily_done = {}
	for d4 in range(7):
		var dk: String = "2026-12-%02d" % (15 + d4)
		s.daily_done[dk] = 3
	for d5 in range(12):
		var oldk: String = "2026-11-%02d" % (1 + d5)
		s.daily_done[oldk] = 3
	s.weekly_done = {"2908": 1, "2909": 2, "2910": 3, "2911": 4, "2912": 5}
	s.medallions = {"0": true, "1": true, "2": true, "3": true, "4": true}
	s.save_game()
	main._show_title(); await _frames(2)
	_press("LedgerButton"); await _frames(2)
	await _shot("35_ledger_master.png")
	_press("LedgerCloseButton"); await _frames(1)

	# ── Surveyor's Tutor hint explanation (M4) ──────────────────────────
	s = main.state
	s.completed_jobs = {}
	s.stars = {}
	s.cairns = {}
	s.plates = {}
	s.campaign_finished = false
	s.winter_completed = {}
	s.winter_stars = {}
	s.winter_cairns = {}
	s.winter_plates = {}
	s.winter_finished = false
	s.larger_text = false
	s.high_contrast = false
	s.reduce_motion = false
	s.sound_on = true
	s.save_game()
	main._show_title(); await _frames(2)
	_press("StartButton"); await _frames(2)
	_apply_units(Data.CAMPAIGN[0]["solution"], 1); await _frames(1)
	_press("HintButton"); await _frames(2)
	await _shot("36_hint_tutor.png")
	print("tutor capture hint: ", str(main.state.last_hint.get("text", "")))

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	main.queue_free()
	await _frames(2)
	print("SHOTS DONE: %d" % shot_count)
	quit(0)
