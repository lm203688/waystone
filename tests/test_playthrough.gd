extends SceneTree
# Full UI playthrough for Waystone: A Bridge Puzzle.
# Drives real board Stone buttons, modal buttons, Daily, Weekly, Field Atlas, Settings and the 36-section campaign.

const Data = preload("res://scripts/data.gd")

var main: Control
var checks: int = 0
var failures: int = 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)


func _frames(n: int = 1) -> void:
	for i in range(n):
		await process_frame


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


func _press_button(target: String) -> Button:
	var b: Button = _find(main, target) as Button
	check(b != null, "button exists: " + target)
	if b != null:
		b.pressed.emit()
	return b


func _has_label_containing(text: String) -> bool:
	return _find_label_containing(main, text)


func _find_label_containing(node: Node, text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text.contains(text):
		return true
	for c in node.get_children():
		if _find_label_containing(c, text):
			return true
	return false


func _button_has_text(target: String, text: String) -> bool:
	var b: Button = _find(main, target) as Button
	return b != null and b.text.contains(text)


func _solve_with_buttons(solution: Array) -> void:
	for mv in solution:
		var a: int = int(mv[0])
		var b: int = int(mv[1])
		var mult: int = int(mv[2])
		var e_check: int = main.state.edge_index(a, b)
		if e_check >= 0 and e_check < main.state.locked_edges.size() and bool(main.state.locked_edges[e_check]):
			continue
		for k in range(mult):
			var ba: Button = _find(main, "Stone%d" % a) as Button
			var bb: Button = _find(main, "Stone%d" % b) as Button
			if ba == null or bb == null:
				check(false, "stone buttons exist for %d-%d" % [a, b])
				return
			ba.pressed.emit()
			bb.pressed.emit()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save_path: String = "/tmp/waystone_playthrough_save.json"
	OS.set_environment("WAYSTONE_SAVE", save_path)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene: PackedScene = load("res://scenes/Waystone.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _frames(3)
	main.forced_date = "2026-12-21"

	# ── Title screen
	check(main._screen == "title", "boots to title")
	var title_lbl: Label = _find(main, "TitleLabel") as Label
	check(title_lbl != null and title_lbl.text == "WAYSTONE", "title label text")
	var sub_lbl: Label = _find(main, "SubtitleLabel") as Label
	check(sub_lbl != null and sub_lbl.text.replace(" ", "").contains("BRIDGEPUZZLE"), "subtitle spells A BRIDGE PUZZLE")
	check(_button_has_text("StartButton", "BEGIN THE SURVEY"), "fresh start button says BEGIN THE SURVEY")
	check(_button_has_text("WinterButton", "THE WINTER SURVEY"), "fresh winter button says THE WINTER SURVEY")
	check(_find(main, "DailyButton") != null and _find(main, "WeeklyButton") != null, "daily and weekly buttons exist")
	check(_find(main, "AlbumButton") != null and _find(main, "SettingsButton") != null, "atlas and settings exist")
	check(_find(main, "HowToPlayButton") != null, "how-to-play button exists")
	check(_find(main, "LedgerButton") != null and _button_has_text("LedgerButton", "SURVEY LEDGER"), "ledger button exists")
	var streak_lbl: Label = _find(main, "StreakLabel") as Label
	check(streak_lbl != null and streak_lbl.text.contains("START TODAY"), "fresh title shows start-today streak")
	check(_find(main, "HCButton") != null and _find(main, "SoundButton") != null and _find(main, "MotionButton") != null, "title toggles exist")
	check(main.sfx != null and main.sfx.has_music(), "procedural audio has loop music")
	var all_sfx: Array = ["click", "select", "move", "deny", "tick", "star", "job", "cairn", "plate", "medallion", "ending"]
	var sfx_ok: bool = true
	for sid in all_sfx:
		if not main.sfx.has_sfx(sid) or main.sfx.stream_size(sid) < 200:
			sfx_ok = false
	check(sfx_ok, "all 11 procedural SFX streams synthesized")

	# Toggles on title
	_press_button("HCButton"); await _frames(2)
	check(main.state.high_contrast, "high contrast toggles on")
	_press_button("HCButton"); await _frames(2)
	check(not main.state.high_contrast, "high contrast toggles off")
	_press_button("SoundButton"); await _frames(2)
	check(not main.state.sound_on, "sound toggles off")
	_press_button("SoundButton"); await _frames(2)
	check(main.state.sound_on, "sound toggles on")
	_press_button("MotionButton"); await _frames(2)
	check(main.state.reduce_motion, "reduce motion toggles on")
	_press_button("MotionButton"); await _frames(2)
	check(not main.state.reduce_motion, "reduce motion toggles off")

	# How to play modal
	_press_button("HowToPlayButton"); await _frames(1)
	check(main._modal_kind == "howto", "how-to modal opens")
	check(_has_label_containing("carved number"), "how-to explains carved numbers")
	check(_has_label_containing("one connected road"), "how-to explains connectivity")
	check(_has_label_containing("sealed spans"), "how-to explains sealed spans")
	check(_has_label_containing("Frostbound waystones"), "how-to explains frostbound stones")
	_press_button("HowToCloseButton"); await _frames(1)
	check(main._modal_kind == "", "how-to closes")

	# Field Atlas locked state
	_press_button("AlbumButton"); await _frames(1)
	check(main._modal_kind == "album", "field atlas opens")
	check(_find(main, "AlbumCairns") != null and _find(main, "AlbumPlates") != null and _find(main, "AlbumMedallions") != null, "atlas sections render")
	check(_find(main, "AlbumWinterCairns") != null and _find(main, "AlbumWinterPlates") != null, "winter atlas sections render")
	check(_has_label_containing("Undiscovered cairn"), "locked cairns named undiscovered")
	check(_has_label_containing("Undiscovered winter cairn"), "locked winter cairns named undiscovered")
	check(_has_label_containing("0 / 36 SECTIONS"), "atlas counts start at zero")
	check(_has_label_containing("WINTER SURVEY  ·  0 / 24 SECTIONS"), "winter atlas counts start at zero")
	_press_button("AlbumCloseButton"); await _frames(1)
	check(main._modal_kind == "", "atlas closes")

	# Survey Ledger fresh state + copy summary
	_press_button("LedgerButton"); await _frames(1)
	check(main._modal_kind == "ledger", "survey ledger opens")
	check(_find(main, "LedgerCampaign") != null and _find(main, "LedgerWinter") != null and _find(main, "LedgerDaily") != null, "ledger cards render")
	check(_has_label_containing("NEW RECRUIT"), "ledger fresh rank is NEW RECRUIT")
	check(_has_label_containing("0 / 180 STARS  ·  0 / 60 SECTIONS"), "ledger total starts at zero")
	_press_button("CopyResultButton"); await _frames(1)
	check(main._toast_panel.visible and main._toast_label.text.contains("copied"), "ledger copy shows toast")
	_press_button("LedgerCloseButton"); await _frames(1)
	check(main._modal_kind == "", "ledger closes")

	# Settings modal: preferences toggle and persist
	_press_button("SettingsButton"); await _frames(1)
	check(main._modal_kind == "settings", "settings opens")
	_press_button("LargerTextButton"); await _frames(2)
	check(main.state.larger_text, "larger text toggles on")
	_press_button("SettingsHCButton"); await _frames(2)
	check(main.state.high_contrast, "settings high contrast toggles on")
	_press_button("SettingsSoundButton"); await _frames(2)
	check(not main.state.sound_on, "settings sound toggles off")
	_press_button("SettingsMotionButton"); await _frames(2)
	check(main.state.reduce_motion, "settings reduce motion toggles on")
	# restore defaults for the rest of the run
	_press_button("LargerTextButton"); await _frames(2)
	_press_button("SettingsHCButton"); await _frames(2)
	_press_button("SettingsSoundButton"); await _frames(2)
	_press_button("SettingsMotionButton"); await _frames(2)
	check(not main.state.larger_text and not main.state.high_contrast and main.state.sound_on and not main.state.reduce_motion, "preferences restored")
	_press_button("SettingsCloseButton"); await _frames(1)
	check(main._modal_kind == "", "settings closes")

	# ── Daily Cairn
	_press_button("DailyButton"); await _frames(2)
	check(main._screen == "game" and main._mode == "daily", "daily enters game screen")
	check(main.state.puzzle == Data.DAILY[main.state.puzzle_index], "daily uses today pool")
	check(_find(main, "Stone0") != null and _find(main, "UndoButton") != null, "daily board controls present")
	_solve_with_buttons(main.state.puzzle["solution"]); await _frames(1)
	check(main.state.solved, "daily solved via buttons")
	check(main._modal_kind == "mode_result", "daily result modal opens")
	check(_find(main, "ResultStars") != null, "daily result shows stars")
	check(_has_label_containing("DAILY CAIRN MARKED"), "daily first completion title")
	check(_has_label_containing("DAILY STREAK 1  ·  BEST 1"), "daily modal shows streak")
	check(_find(main, "CopyResultButton") != null, "daily modal offers copy result")
	_press_button("CopyResultButton"); await _frames(1)
	check(main._toast_panel.visible and main._toast_label.text.contains("copied"), "daily copy shows toast")
	check(main._modal_kind == "mode_result", "copy keeps daily modal open")
	check(main.state.daily_done_today(), "daily marked done")
	_press_button("ModeResultButton"); await _frames(2)
	check(main._screen == "title" and main._modal_kind == "", "daily returns to title")
	check(_button_has_text("DailyButton", "DONE"), "daily button shows DONE")
	check((_find(main, "StreakLabel") as Label).text.contains("DAILY STREAK 1  ·  BEST 1"), "title shows daily streak after completion")
	# replay same day
	_press_button("DailyButton"); await _frames(2)
	_solve_with_buttons(main.state.puzzle["solution"]); await _frames(1)
	check(_has_label_containing("DAILY CAIRN CLEARED"), "daily replay title changes")
	check(_has_label_containing("Already marked today"), "daily replay note present")
	_press_button("ModeResultButton"); await _frames(2)

	# ── Weekly Trail
	_press_button("WeeklyButton"); await _frames(2)
	check(main._screen == "game" and main._mode == "weekly", "weekly enters game screen")
	var widx: int = main.state.puzzle_index
	check(main.state.puzzle == Data.WEEKLY[widx], "weekly uses this week pool")
	_solve_with_buttons(main.state.puzzle["solution"]); await _frames(1)
	check(main.state.solved, "weekly solved via buttons")
	check(main._modal_kind == "mode_result", "weekly result modal opens")
	check(_find(main, "ResultMedallion") != null, "weekly result shows medallion")
	check(_has_label_containing("WEEKLY TRAIL CLEARED"), "weekly result title")
	check(_has_label_containing("NEW MEDALLION"), "weekly first-time medallion line")
	check(_find(main, "CopyResultButton") != null, "weekly modal offers copy result")
	check(main.state.medallions.has(str(widx)), "weekly medallion unlocked")
	_press_button("ModeResultButton"); await _frames(2)
	check(main._screen == "title", "weekly returns to title")
	check(_button_has_text("WeeklyButton", "DONE"), "weekly button shows DONE")

	# ── Campaign through all 36 sections using real buttons
	_press_button("StartButton"); await _frames(2)
	check(main._screen == "game" and main._mode == "campaign", "start enters campaign")
	check(main.state.puzzle["id"] == "w11", "campaign starts at w11")
	check((_find(main, "HudTitle") as Label).text.contains("RIDGE 1/6") and (_find(main, "HudTitle") as Label).text.contains("SECTION 1/6"), "HUD shows ridge 1 section 1")
	check((_find(main, "MovesLabel") as Label).text.contains("0"), "moves label starts at zero")
	check(_find(main, "Stone0") != null and _find(main, "Stone%d" % (main.state.islands.size() - 1)) != null, "all stone buttons exist")
	# selection and non-adjacent denial
	_press_button("Stone0"); await _frames(1)
	check(main.state.selected == 0, "stone selects via button")
	check((_find(main, "HintLabel") as Label).text.contains("selected"), "status reflects selection")
	var non_adj: int = -1
	for j in range(main.state.islands.size()):
		if j != 0 and main.state.edge_index(0, j) < 0:
			non_adj = j
			break
	if non_adj >= 0:
		_press_button("Stone%d" % non_adj); await _frames(1)
		check(main.state.selected == 0, "non-adjacent tap keeps selection")
		check(main._toast_panel.visible, "denial raises toast")
		check(main.state.moves == 0, "denial does not count a move")
	_press_button("Stone0"); await _frames(1)
	check(main.state.selected == -1, "tapping selected stone deselects")
	# one bridge, undo, hint, two-step reset
	var e0: int = -1
	for i in range(main.state.edges.size()):
		if int(main.state.solution_counts[i]) > 0:
			e0 = i
			break
	var ea: int = int(main.state.edges[e0][0]); var eb: int = int(main.state.edges[e0][1])
	_press_button("Stone%d" % ea); _press_button("Stone%d" % eb); await _frames(1)
	check(main.state.moves == 1 and int(main.state.counts[e0]) == 1, "bridge laid via buttons")
	check(not (_find(main, "UndoButton") as Button).disabled, "undo enabled after bridge")
	_press_button("UndoButton"); await _frames(1)
	check(main.state.moves == 0 and int(main.state.counts[e0]) == 0, "undo removes bridge")
	_press_button("HintButton"); await _frames(1)
	check(main.state.hints_used == 1, "hint counts usage")
	var hint_label_text: String = (_find(main, "HintLabel") as Label).text
	check(hint_label_text.begins_with("Hint:"), "hint sets status text")
	check(hint_label_text.contains(str(main.state.last_hint.get("text", "___"))), "hint status includes tutor explanation")
	check(str(main.state.last_hint.get("tier", "")) in ["overfull", "blocked", "forced", "route"], "hint records a reasoning tier")
	check(hint_label_text.length() > 40, "hint explanation is substantial")
	_press_button("Stone%d" % ea); _press_button("Stone%d" % eb); await _frames(1)
	_press_button("ResetButton"); await _frames(1)
	check(_button_has_text("ResetButton", "RESET?") and main.state.moves == 1, "first reset press only arms")
	_press_button("ResetButton"); await _frames(1)
	check(main.state.moves == 0 and int(main.state.counts[e0]) == 0, "second reset press clears board")
	check(_button_has_text("ResetButton", "RESET") and not _button_has_text("ResetButton", "?"), "reset button disarms after clearing")
	# reset board state is clean before the real solve
	main.state.hints_used = 0

	for i in range(Data.CAMPAIGN.size()):
		var p: Dictionary = Data.CAMPAIGN[i]
		check(main._screen == "game" and main._mode == "campaign", "section %d on campaign screen" % i)
		check(main.state.puzzle["id"] == str(p["id"]), "section %d is %s" % [i, str(p["id"])])
		check(_find(main, "Stone%d" % (main.state.islands.size() - 1)) != null, "section %d stones built" % i)
		_solve_with_buttons(p["solution"]); await _frames(1)
		check(main.state.solved, "section %s solved via buttons" % str(p["id"]))
		check(main._modal_kind == "story", "section %s story modal" % str(p["id"]))
		check(_find(main, "StoryStars") != null and _find(main, "StoryCopy") != null, "section %s story content" % str(p["id"]))
		check((_find(main, "StoryCopy") as Label).text == str(p["story"]), "section %s story text matches" % str(p["id"]))
		_press_button("StoryContinueButton"); await _frames(2)
		if int(p["slot"]) == 3 or int(p["slot"]) == 6:
			check(main._modal_kind == "cairn", "section %s cairn modal" % str(p["id"]))
			check(_find(main, "CairnVista") != null and _find(main, "CairnCopy") != null, "section %s cairn content" % str(p["id"]))
			_press_button("CairnContinueButton"); await _frames(2)
		if int(p["slot"]) == 6:
			check(main._modal_kind == "plate", "section %s plate modal" % str(p["id"]))
			check(_find(main, "PlateVista") != null and _find(main, "PlateCopy") != null, "section %s plate content" % str(p["id"]))
			_press_button("PlateContinueButton"); await _frames(2)
			if i == Data.CAMPAIGN.size() - 1:
				check(main._modal_kind == "ending", "final section opens ending")
				check(_has_label_containing("THE ROAD IS OPEN"), "ending headline")
				check(_find(main, "EndingVista") != null and _find(main, "EndingCopy") != null, "ending art and copy")
				check(_has_label_containing("36 SECTIONS  ·  12/12 CAIRNS  ·  6/6 RIDGE PLATES  ·  108 STARS"), "ending tallies complete run")
				check(_find(main, "CopyResultButton") != null, "campaign ending offers copy result")
				_press_button("CopyResultButton"); await _frames(1)
				check(main._toast_panel.visible and main._toast_label.text.contains("copied") and main._modal_kind == "ending", "ending copy toast keeps modal")
				_press_button("EndingReturnButton"); await _frames(2)
				check(main._screen == "title" and main._modal_kind == "", "ending returns to title")
			else:
				check(main._modal_kind == "ridge_intro", "section %s next ridge intro" % str(p["id"]))
				check(_find(main, "RidgeVista") != null and _find(main, "RidgeStartButton") != null, "ridge intro content")
				_press_button("RidgeStartButton"); await _frames(2)
	check(main.state.completed_jobs.size() == 36, "all 36 sections completed via UI")
	check(main.state.cairns.size() == 12, "all 12 cairns unlocked via UI")
	check(main.state.plates.size() == 6, "all 6 plates unlocked via UI")
	check(main.state.campaign_finished, "campaign finished via UI")
	check(main.state.total_stars() == 108, "108 stars on par run via UI")
	check(_button_has_text("StartButton", "REVISIT THE SURVEY"), "title start button changes after full clear")
	_press_button("LedgerButton"); await _frames(1)
	check(_has_label_containing("FIELD SURVEYOR"), "ledger rank is FIELD SURVEYOR after campaign")
	check(_has_label_containing("36 / 36 sections  ·  12 / 12 cairns  ·  6 / 6 ridge plates"), "ledger campaign totals")
	check(_has_label_containing("108 / 108 stars  ·  36 / 36 perfect clears"), "ledger campaign perfect count")
	_press_button("LedgerCloseButton"); await _frames(1)

	# Field Atlas complete
	_press_button("AlbumButton"); await _frames(1)
	check(main._modal_kind == "album", "atlas reopens complete")
	check(_has_label_containing("36 / 36 SECTIONS  ·  12 / 12 CAIRNS  ·  6 / 6 PLATES"), "atlas shows full collection")
	check(not _has_label_containing("Undiscovered cairn"), "atlas has no undiscovered cairns")
	check(not _has_label_containing("Undiscovered plate"), "atlas has no undiscovered plates")
	check(_has_label_containing("Mossgate Gatepost"), "atlas lists first cairn name")
	check(_has_label_containing(str(Data.MEDALLION_NAMES[widx])), "atlas lists unlocked medallion name")
	_press_button("AlbumCloseButton"); await _frames(1)

	# ── Winter Survey through all 24 sections using real buttons
	_press_button("WinterButton"); await _frames(2)
	check(main._screen == "game" and main._mode == "winter", "winter enters game screen")
	check(main.state.puzzle["id"] == "win11", "winter starts at win11")
	check((_find(main, "HudTitle") as Label).text.contains("PASS 1/4") and (_find(main, "HudTitle") as Label).text.contains("SECTION 1/6"), "winter HUD shows pass 1 section 1")
	check(_find(main, "Stone0") != null and _find(main, "UndoButton") != null, "winter board controls present")
	# sealed span cannot be edited through real buttons
	var wfixed: Array = main.state.puzzle["fixed"]
	if not wfixed.is_empty():
		var sfa: int = int(wfixed[0][0]); var sfb: int = int(wfixed[0][1])
		var sf_e: int = main.state.edge_index(sfa, sfb)
		var sf_before: int = int(main.state.counts[sf_e])
		_press_button("Stone%d" % sfa); _press_button("Stone%d" % sfb); await _frames(1)
		check(int(main.state.counts[sf_e]) == sf_before, "sealed span unchanged by taps")
		check(main._toast_panel.visible, "sealed span raises denial toast")
		check(_has_label_containing("sealed by winter ice"), "sealed span denial text shown")
		_press_button("Stone%d" % sfa); await _frames(1)
	# solve all winter sections
	for wi in range(Data.WINTER.size()):
		var wp: Dictionary = Data.WINTER[wi]
		check(main._screen == "game" and main._mode == "winter", "winter section %d on game screen" % wi)
		check(main.state.puzzle["id"] == str(wp["id"]), "winter section %d is %s" % [wi, str(wp["id"])])
		_solve_with_buttons(wp["solution"]); await _frames(1)
		check(main.state.solved, "winter %s solved via buttons" % str(wp["id"]))
		check(main._modal_kind == "story", "winter %s story modal" % str(wp["id"]))
		check((_find(main, "StoryCopy") as Label).text == str(wp["story"]), "winter %s story text matches" % str(wp["id"]))
		_press_button("StoryContinueButton"); await _frames(2)
		if int(wp["slot"]) == 3 or int(wp["slot"]) == 6:
			check(main._modal_kind == "cairn", "winter %s cairn modal" % str(wp["id"]))
			check(_find(main, "CairnVista") != null and _find(main, "CairnCopy") != null, "winter %s cairn content" % str(wp["id"]))
			_press_button("CairnContinueButton"); await _frames(2)
		if int(wp["slot"]) == 6:
			check(main._modal_kind == "plate", "winter %s plate modal" % str(wp["id"]))
			check(_find(main, "PlateVista") != null and _find(main, "PlateCopy") != null, "winter %s plate content" % str(wp["id"]))
			_press_button("PlateContinueButton"); await _frames(2)
			if wi == Data.WINTER.size() - 1:
				check(main._modal_kind == "ending", "winter final section opens ending")
				check(_has_label_containing("THE WINTER ROAD"), "winter ending headline")
				check(_find(main, "EndingVista") != null and _find(main, "EndingCopy") != null, "winter ending art and copy")
				check(_has_label_containing("24 SECTIONS  ·  8/8 CAIRNS  ·  4/4 PASS PLATES  ·  72 STARS"), "winter ending tallies complete run")
				check(_find(main, "CopyResultButton") != null, "winter ending offers copy result")
				_press_button("EndingReturnButton"); await _frames(2)
				check(main._screen == "title" and main._modal_kind == "", "winter ending returns to title")
			else:
				check(main._modal_kind == "ridge_intro", "winter %s next pass intro" % str(wp["id"]))
				check(_has_label_containing("PASS %d OF 4" % (int(wp["ridge"]) + 1)), "winter pass intro counter")
				check(_button_has_text("RidgeStartButton", "BEGIN THE PASS"), "winter pass intro button")
				_press_button("RidgeStartButton"); await _frames(2)
	check(main.state.winter_completed.size() == 24, "all 24 winter sections completed via UI")
	check(main.state.winter_cairns.size() == 8, "all 8 winter cairns unlocked via UI")
	check(main.state.winter_plates.size() == 4, "all 4 winter pass plates unlocked via UI")
	check(main.state.winter_finished, "winter finished via UI")
	check(main.state.winter_total_stars() == 72, "72 winter stars on par run via UI")
	check(_button_has_text("WinterButton", "REVISIT THE WINTER SURVEY"), "winter title button changes after full clear")
	_press_button("LedgerButton"); await _frames(1)
	check(_has_label_containing("MASTER SURVEYOR"), "ledger rank is MASTER SURVEYOR after perfect runs")
	check(_has_label_containing("24 / 24 sections  ·  8 / 8 winter cairns  ·  4 / 4 pass plates"), "ledger winter totals")
	check(_has_label_containing("180 / 180 STARS  ·  60 / 60 SECTIONS"), "ledger combined totals")
	check(_has_label_containing("Daily streak 1  ·  best 1  ·  1 days marked"), "ledger daily stats")
	check(_has_label_containing("Weekly trails 1  ·  1 / 8 medallions"), "ledger weekly stats")
	_press_button("LedgerCloseButton"); await _frames(1)
	# Field Atlas includes complete winter collection
	_press_button("AlbumButton"); await _frames(1)
	check(_has_label_containing("WINTER SURVEY  ·  24 / 24 SECTIONS  ·  8 / 8 CAIRNS  ·  4 / 4 PASS PLATES  ·  72 STARS"), "atlas shows full winter collection")
	check(not _has_label_containing("Undiscovered winter cairn"), "atlas has no undiscovered winter cairns")
	check(not _has_label_containing("Undiscovered pass plate"), "atlas has no undiscovered pass plates")
	check(_has_label_containing("Frostgate Marker"), "atlas lists first winter cairn name")
	check(_has_label_containing("Aurora Span"), "atlas lists final winter pass plate")
	_press_button("AlbumCloseButton"); await _frames(1)

	# Revisit campaign goes to w11 and replays cleanly
	_press_button("StartButton"); await _frames(2)
	check(main._screen == "game" and main.state.puzzle["id"] == "w11", "revisit starts at w11")
	check(main.state.moves == 0 and not main.state.solved, "revisit board is fresh")
	_solve_with_buttons(Data.CAMPAIGN[0]["solution"]); await _frames(1)
	check(main._modal_kind == "story", "replay opens story modal")
	check(_has_label_containing("Already surveyed"), "replay story notes surveyed")
	_press_button("StoryContinueButton"); await _frames(2)
	check(main._screen == "game" and main.state.puzzle["id"] == "w12", "replay continues to next section")
	_press_button("MenuButton"); await _frames(2)
	check(main._screen == "title", "menu returns to title")

	# Reset all progress (two-step) preserves preferences
	_press_button("SettingsButton"); await _frames(1)
	_press_button("LargerTextButton"); await _frames(2)
	check(main.state.larger_text, "larger text on before reset test")
	_press_button("ResetProgressButton"); await _frames(2)
	check(_button_has_text("ResetProgressButton", "TAP AGAIN"), "first reset progress press arms")
	check(main.state.completed_jobs.size() == 36, "armed reset does not clear yet")
	_press_button("ResetProgressButton"); await _frames(2)
	check(main._screen == "title" and main._modal_kind == "", "reset returns to title")
	check(main.state.completed_jobs.is_empty() and main.state.cairns.is_empty() and main.state.plates.is_empty(), "reset clears campaign collectibles")
	check(main.state.medallions.is_empty() and main.state.daily_done.is_empty() and main.state.weekly_done.is_empty(), "reset clears daily and weekly marks")
	check(main.state.winter_completed.is_empty() and main.state.winter_cairns.is_empty() and main.state.winter_plates.is_empty() and not main.state.winter_finished, "reset clears winter survey progress")
	check(main.state.larger_text, "reset keeps larger text preference")
	check(_button_has_text("StartButton", "BEGIN THE SURVEY"), "start button resets after progress wipe")
	check(_button_has_text("WinterButton", "THE WINTER SURVEY"), "winter button resets after progress wipe")
	check((_find(main, "StreakLabel") as Label).text.contains("START TODAY"), "reset clears daily streak on title")

	print("PLAYTHROUGH PASS: %d checks, %d failures" % [checks, failures])
	main.queue_free()
	await _frames(2)
	quit(0 if failures == 0 else 1)
