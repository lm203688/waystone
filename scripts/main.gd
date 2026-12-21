extends Control
# Waystone: A Bridge Puzzle — UI controller (title, board, story/cairn/plate modals,
# Daily Cairn, Weekly Long Trail, Field Atlas, Settings).

const Palette = preload("res://scripts/palette.gd")
const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const BridgeBoard = preload("res://scripts/bridge_board.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const VistaView = preload("res://scripts/vista_view.gd")
const MedallionView = preload("res://scripts/medallion_view.gd")
const SynthAudio = preload("res://scripts/synth_audio.gd")
const StarRow = preload("res://scripts/star_row.gd")

const FONT_REGULAR = preload("res://assets/fonts/Lato-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_SEMIBOLD = preload("res://assets/fonts/Lato-Semibold.ttf")
const FONT_ITALIC = preload("res://assets/fonts/Lato-Italic.ttf")
const DEFAULT_HINT := "Tap a waystone, then tap a highlighted neighbour."

var state: GameState
var sfx: SynthAudio
var forced_date: String = ""

var _backdrop: Backdrop
var _screen_root: Control
var _modal_root: Control
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_left: float = 0.0

var _screen: String = "title"
var _mode: String = "campaign"
var _modal_kind: String = ""
var _pending_res: Dictionary = {}
var _reset_armed: bool = false
var _reset_board_armed: bool = false

var _board: BridgeBoard
var _hud_title: Label
var _moves_label: Label
var _hint_label: Label
var _hint_default: String = DEFAULT_HINT
var _undo_button: Button
var _hint_button: Button
var _reset_button: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state = GameState.new()
	if FileAccess.file_exists(state.save_path):
		state.load_game()

	_backdrop = Backdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_screen_root = Control.new()
	_screen_root.name = "ScreenRoot"
	_screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_root)

	_modal_root = Control.new()
	_modal_root.name = "ModalRoot"
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_root)

	_toast_panel = PanelContainer.new()
	_toast_panel.name = "Toast"
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.11, 0.18, 0.96), Palette.AMBER, 10, 1, 14, 7))
	_toast_panel.visible = false
	add_child(_toast_panel)
	_toast_label = _make_label("", 12, "bold", Color("#FFF4DC"))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)

	sfx = SynthAudio.new()
	sfx.name = "WaystoneAudio"
	add_child(sfx)
	sfx.set_enabled(state.sound_on)

	_show_title()


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast_panel.visible = false


func _view_size() -> Vector2:
	if size.x > 8.0 and size.y > 8.0:
		return size
	return Vector2(360.0, 640.0)


func _today() -> String:
	if not forced_date.is_empty():
		return forced_date
	return Time.get_date_string_from_system()


func _fs(px: float) -> int:
	return int(round(px * (1.15 if state.larger_text else 1.0)))


func _gap(v: float) -> int:
	return int(round(v * (1.18 if state.larger_text else 1.0)))


func _hc() -> bool:
	return state.high_contrast


func _light_text() -> Color:
	return Palette.HC_TEXT if _hc() else Color("#F6EFE2")


func _light_muted() -> Color:
	return Color("#E2E2E2") if _hc() else Color("#C4D3DE")


# ── Styling helpers ───────────────────────────────────────────────────────

func _sb(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 12, bw: int = 0, pad_h: float = 12.0, pad_v: float = 8.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_label(text: String, base_size: int, style: String = "bold", color: Color = Color.TRANSPARENT, align: int = HORIZONTAL_ALIGNMENT_CENTER, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	var font: Font = FONT_BOLD
	match style:
		"regular": font = FONT_REGULAR
		"italic": font = FONT_ITALIC
		"semibold": font = FONT_SEMIBOLD
		"bold": font = FONT_BOLD
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", _fs(base_size))
	l.add_theme_color_override("font_color", Palette.text(_hc()) if color == Color.TRANSPARENT else color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _make_panel(bg: Color, border: Color, radius: int = 12, bw: int = 1, pad_h: float = 10.0, pad_v: float = 8.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, border, radius, bw, pad_h, pad_v))
	return p


func _make_button(text: String, kind: String, node_name: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_BOLD)
	var base_fs: int = 13
	var height: float = 34.0
	var bg: Color = Palette.panel(_hc())
	var hover_bg: Color = Palette.panel_alt(_hc())
	var pressed_bg: Color = Palette.panel_alt(_hc())
	var border: Color = Palette.line(_hc())
	var bw: int = 1
	var fg: Color = Palette.text(_hc())
	match kind:
		"primary":
			base_fs = 16; height = 44.0
			bg = Palette.accent(_hc()); hover_bg = bg.lightened(0.08); pressed_bg = bg.darkened(0.10)
			border = Color.TRANSPARENT; bw = 0
			fg = Color("#0B1B2B") if _hc() else Color("#142033")
		"primary_small":
			base_fs = 14; height = 40.0
			bg = Palette.accent(_hc()); hover_bg = bg.lightened(0.08); pressed_bg = bg.darkened(0.10)
			border = Color.TRANSPARENT; bw = 0
			fg = Color("#0B1B2B") if _hc() else Color("#142033")
		"teal":
			base_fs = 13; height = 36.0
			bg = Palette.panel_alt(_hc()); hover_bg = bg.lightened(0.06) if not _hc() else Color("#202020")
			pressed_bg = bg.darkened(0.08) if not _hc() else Color("#050505")
			border = Palette.highlight(_hc()); bw = 2
			fg = Palette.highlight(_hc()) if not _hc() else Palette.HC_CYAN
		"secondary":
			base_fs = 13; height = 34.0
		"small":
			base_fs = 11; height = 34.0
			bg = Palette.panel_alt(_hc())
			hover_bg = bg.lightened(0.06) if not _hc() else Color("#202020")
			pressed_bg = bg.darkened(0.08) if not _hc() else Color("#050505")
		"mini":
			base_fs = 10; height = 28.0
			bg = Palette.panel_alt(_hc())
			hover_bg = bg.lightened(0.06) if not _hc() else Color("#202020")
			pressed_bg = bg.darkened(0.06)
	b.add_theme_font_size_override("font_size", _fs(base_fs))
	b.custom_minimum_size = Vector2(0, ceil(height * (1.15 if state.larger_text else 1.0)))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_color_override("font_disabled_color", Palette.muted(_hc()))
	b.add_theme_stylebox_override("normal", _sb(bg, border, 10, bw, 10, 4))
	b.add_theme_stylebox_override("hover", _sb(hover_bg, border, 10, bw, 10, 4))
	b.add_theme_stylebox_override("pressed", _sb(pressed_bg, border, 10, bw, 10, 4))
	b.add_theme_stylebox_override("focus", _sb(bg, border, 10, bw, 10, 4))
	b.add_theme_stylebox_override("disabled", _sb(Color(bg.r, bg.g, bg.b, 0.55), border, 10, bw, 10, 4))
	return b


func _play_sfx(sid: String, pitch: float = 1.0) -> void:
	if sfx != null:
		sfx.play(sid, pitch)


func _toast(text: String) -> void:
	if _toast_panel == null:
		return
	_toast_label.text = text
	_toast_label.add_theme_font_size_override("font_size", _fs(12))
	_toast_panel.visible = true
	_toast_panel.reset_size()
	var vp: Vector2 = _view_size()
	var sz: Vector2 = _toast_panel.get_combined_minimum_size()
	_toast_panel.position = Vector2((vp.x - sz.x) * 0.5, vp.y - 78.0)
	_toast_left = 2.4


func _clear_screen() -> void:
	if _screen_root == null:
		return
	for c in _screen_root.get_children():
		_screen_root.remove_child(c)
		c.queue_free()
	_board = null
	_hud_title = null
	_moves_label = null
	_hint_label = null
	_undo_button = null
	_hint_button = null
	_reset_button = null


func _close_modal() -> void:
	_modal_kind = ""
	if _modal_root != null:
		for c in _modal_root.get_children():
			_modal_root.remove_child(c)
			c.queue_free()
		_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _has_progress() -> bool:
	return state.campaign_done_count() > 0 or state.winter_done_count() > 0 or not state.cairns.is_empty() or not state.plates.is_empty() or not state.winter_cairns.is_empty() or not state.winter_plates.is_empty() or not state.medallions.is_empty() or not state.daily_done.is_empty() or not state.weekly_done.is_empty()


func _is_winter() -> bool:
	return _mode == "winter"


func _ridge_list() -> Array:
	return Data.WINTER_RIDGES if _is_winter() else Data.RIDGES


func _cairn_list() -> Array:
	return Data.WINTER_CAIRNS if _is_winter() else Data.CAIRNS


func _job_list() -> Array:
	return Data.WINTER if _is_winter() else Data.CAMPAIGN


# ── TITLE ─────────────────────────────────────────────────────────────────

func _show_title() -> void:
	_screen = "title"
	_mode = "campaign"
	_modal_kind = ""
	_pending_res = {}
	_reset_armed = false
	_reset_board_armed = false
	_clear_screen()
	_close_modal()
	_backdrop.set_hc(_hc())
	_backdrop.queue_redraw()

	var vp: Vector2 = _view_size()
	var side: float = maxf(8.0, (vp.x - 388.0) * 0.5)
	var margin := MarginContainer.new()
	margin.name = "TitleMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(side))
	margin.add_theme_constant_override("margin_right", int(side))
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_screen_root.add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.name = "TitleScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	margin.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.name = "TitleBox"
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", _gap(6))
	scroll.add_child(vb)

	var art := TitleArt.new()
	art.name = "TitleArt"
	art.custom_minimum_size = Vector2(0, 144.0 if state.larger_text else 184.0)
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.set_hc(_hc())
	vb.add_child(art)

	var title_lbl := _make_label("WAYSTONE", 40 if not state.larger_text else 34, "bold", _light_text())
	title_lbl.name = "TitleLabel"
	title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	vb.add_child(title_lbl)

	var sub_lbl := _make_label("A  B R I D G E  P U Z Z L E", 12, "semibold", Palette.accent(_hc()))
	sub_lbl.name = "SubtitleLabel"
	vb.add_child(sub_lbl)

	var tagline := _make_label("Join the stones. Rebuild the old road.", 13, "italic", _light_muted(), HORIZONTAL_ALIGNMENT_CENTER, true)
	tagline.name = "TaglineLabel"
	vb.add_child(tagline)

	var primary_text: String = "BEGIN THE SURVEY"
	var all_done: bool = state.campaign_done_count() >= Data.CAMPAIGN.size()
	if all_done:
		primary_text = "REVISIT THE SURVEY"
	elif state.campaign_done_count() > 0:
		primary_text = "CONTINUE THE SURVEY"
	var start_btn := _make_button(primary_text, "primary", "StartButton")
	start_btn.pressed.connect(_on_start_pressed)
	vb.add_child(start_btn)

	var winter_all: bool = state.winter_done_count() >= Data.WINTER.size()
	var winter_text: String = "THE WINTER SURVEY"
	if winter_all:
		winter_text = "REVISIT THE WINTER SURVEY"
	elif state.winter_done_count() > 0:
		winter_text = "CONTINUE THE WINTER SURVEY"
	var winter_btn := _make_button(winter_text, "teal", "WinterButton")
	winter_btn.pressed.connect(_on_winter_pressed)
	vb.add_child(winter_btn)

	var mode_row := HBoxContainer.new()
	mode_row.name = "ModeRow"
	mode_row.add_theme_constant_override("separation", _gap(6))
	vb.add_child(mode_row)
	var daily_done: bool = state.daily_done_today()
	var daily_btn := _make_button("DAILY CAIRN · DONE" if daily_done else "DAILY CAIRN", "teal", "DailyButton")
	daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily_btn.add_theme_font_override("font", FONT_BOLD)
	daily_btn.add_theme_font_size_override("font_size", _fs(11.5))
	daily_btn.pressed.connect(_on_daily_pressed)
	mode_row.add_child(daily_btn)
	var weekly_done: bool = state.weekly_done_this_week()
	var weekly_btn := _make_button("WEEKLY TRAIL · DONE" if weekly_done else "WEEKLY TRAIL", "teal", "WeeklyButton")
	weekly_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weekly_btn.add_theme_font_override("font", FONT_BOLD)
	weekly_btn.add_theme_font_size_override("font_size", _fs(11.5))
	weekly_btn.pressed.connect(_on_weekly_pressed)
	mode_row.add_child(weekly_btn)

	var streak_now: int = state.current_daily_streak()
	var streak_best: int = state.best_daily_streak()
	var streak_text: String = "DAILY STREAK  ·  START TODAY"
	if streak_now > 0 or streak_best > 0:
		streak_text = "DAILY STREAK %d  ·  BEST %d" % [streak_now, streak_best]
	var streak_lbl := _make_label(streak_text, 9.5, "semibold", Palette.highlight(_hc()) if streak_now > 0 else _light_muted())
	streak_lbl.name = "StreakLabel"
	vb.add_child(streak_lbl)

	var util_row := HBoxContainer.new()
	util_row.name = "UtilRow"
	util_row.add_theme_constant_override("separation", _gap(6))
	vb.add_child(util_row)
	var album_btn := _make_button("FIELD ATLAS", "secondary", "AlbumButton")
	album_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	album_btn.pressed.connect(_on_album_pressed)
	util_row.add_child(album_btn)
	var ledger_btn := _make_button("SURVEY LEDGER", "secondary", "LedgerButton")
	ledger_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger_btn.pressed.connect(_on_ledger_pressed)
	util_row.add_child(ledger_btn)

	var util_row2 := HBoxContainer.new()
	util_row2.name = "UtilRow2"
	util_row2.add_theme_constant_override("separation", _gap(6))
	vb.add_child(util_row2)
	var settings_btn := _make_button("SETTINGS", "secondary", "SettingsButton")
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.pressed.connect(_on_settings_pressed)
	util_row2.add_child(settings_btn)
	var how_btn := _make_button("HOW TO PLAY", "secondary", "HowToPlayButton")
	how_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how_btn.pressed.connect(_on_howto_pressed)
	util_row2.add_child(how_btn)

	var toggle_row := HBoxContainer.new()
	toggle_row.name = "ToggleRow"
	toggle_row.add_theme_constant_override("separation", _gap(5))
	vb.add_child(toggle_row)
	var hc_btn := _make_button("HC · ON" if _hc() else "HC · OFF", "mini", "HCButton")
	hc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc_btn.pressed.connect(_on_hc_pressed)
	toggle_row.add_child(hc_btn)
	var snd_btn := _make_button("SOUND · ON" if state.sound_on else "SOUND · OFF", "mini", "SoundButton")
	snd_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	snd_btn.pressed.connect(_on_sound_pressed)
	toggle_row.add_child(snd_btn)
	var mot_btn := _make_button("MOTION · LOW" if state.reduce_motion else "MOTION · FULL", "mini", "MotionButton")
	mot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mot_btn.pressed.connect(_on_motion_pressed)
	toggle_row.add_child(mot_btn)

	var footer := _make_label("60 SECTIONS  ·  20 CAIRNS  ·  10 RIDGES  ·  8 MEDALLIONS", 10, "semibold", _light_muted())
	footer.name = "TitleFooter"
	vb.add_child(footer)


func _on_start_pressed() -> void:
	_play_sfx("click")
	var idx: int = state.current_campaign_index()
	if state.campaign_done_count() >= Data.CAMPAIGN.size():
		idx = 0
	_show_game("campaign", str(Data.CAMPAIGN[idx]["id"]))


func _on_winter_pressed() -> void:
	_play_sfx("click")
	var idx: int = state.current_winter_index()
	if state.winter_done_count() >= Data.WINTER.size():
		idx = 0
	_show_game("winter", str(Data.WINTER[idx]["id"]))


func _on_daily_pressed() -> void:
	_play_sfx("click")
	_show_game("daily")


func _on_weekly_pressed() -> void:
	_play_sfx("click")
	_show_game("weekly")


func _on_howto_pressed() -> void:
	_play_sfx("click")
	_open_howto_modal()


func _on_album_pressed() -> void:
	_play_sfx("click")
	_open_album_modal()


func _on_ledger_pressed() -> void:
	_play_sfx("click")
	_open_ledger_modal()


func _on_settings_pressed() -> void:
	_play_sfx("click")
	_reset_armed = false
	_open_settings_modal()


func _on_hc_pressed() -> void:
	state.high_contrast = not state.high_contrast
	state.save_game()
	_play_sfx("click")
	_show_title()


func _on_sound_pressed() -> void:
	state.sound_on = not state.sound_on
	state.save_game()
	if sfx != null:
		sfx.set_enabled(state.sound_on)
	_play_sfx("click")
	_show_title()


func _on_motion_pressed() -> void:
	state.reduce_motion = not state.reduce_motion
	state.save_game()
	_play_sfx("click")
	_show_title()


# ── GAME SCREEN ───────────────────────────────────────────────────────────

func _show_game(mode: String, job_id: String = "") -> void:
	_reset_board_armed = false
	_close_modal()
	_clear_screen()
	_backdrop.set_hc(_hc())
	_backdrop.queue_redraw()
	var ok: bool = false
	if mode == "campaign":
		var target_id: String = job_id if job_id != "" else state.next_campaign_id()
		ok = state.start_campaign_id(target_id)
	elif mode == "winter":
		var wtarget_id: String = job_id if job_id != "" else state.next_winter_id()
		ok = state.start_winter_id(wtarget_id)
	elif mode == "daily":
		ok = state.start_daily(_today())
	elif mode == "weekly":
		ok = state.start_weekly(state.week_key_for(_today()))
	if not ok:
		_show_title()
		return
	_screen = "game"
	_mode = mode
	_hint_default = DEFAULT_HINT
	_modal_kind = ""

	var vp: Vector2 = _view_size()
	var side: float = maxf(8.0, (vp.x - 420.0) * 0.5)
	var margin := MarginContainer.new()
	margin.name = "GameMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(side))
	margin.add_theme_constant_override("margin_right", int(side))
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_screen_root.add_child(margin)

	var vb := VBoxContainer.new()
	vb.name = "GameBox"
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", _gap(6))
	margin.add_child(vb)

	# HUD row
	var hud := HBoxContainer.new()
	hud.name = "HudRow"
	hud.add_theme_constant_override("separation", 6)
	vb.add_child(hud)
	var menu_btn := _make_button("MENU", "small", "MenuButton")
	menu_btn.custom_minimum_size = Vector2(62, 30)
	menu_btn.pressed.connect(_on_menu_pressed)
	hud.add_child(menu_btn)
	_hud_title = _make_label("", 10, "semibold", _light_text(), HORIZONTAL_ALIGNMENT_CENTER, false)
	_hud_title.name = "HudTitle"
	_hud_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_title.clip_text = true
	hud.add_child(_hud_title)
	_moves_label = _make_label("", 10, "bold", Palette.accent(_hc()), HORIZONTAL_ALIGNMENT_RIGHT, false)
	_moves_label.name = "MovesLabel"
	_moves_label.custom_minimum_size.x = 86.0
	hud.add_child(_moves_label)

	# Speaker / section card
	var speaker: String = ""
	var role: String = ""
	var title_text: String = ""
	var intro_text: String = ""
	if mode == "campaign" or mode == "winter":
		var p: Dictionary = state.puzzle
		speaker = str(p.get("speaker", ""))
		role = str(p.get("role", ""))
		title_text = str(p.get("title", ""))
		intro_text = str(p.get("intro", ""))
	elif mode == "daily":
		speaker = "Daily Cairn"
		role = "One fresh puzzle each day"
		title_text = "Morning Cairn"
		intro_text = "A fresh set of stones for %s. Join them once to mark today's cairn." % _today()
	else:
		speaker = "Weekly Long Trail"
		role = "One larger ridge each week"
		title_text = str(state.puzzle.get("name", "Long Trail"))
		intro_text = "A longer crossing for this week. Finish it once to earn this week's medallion."

	var card := _make_panel(Palette.panel(_hc()), Palette.line(_hc()), 12, 1, 9, 7)
	card.name = "SpeakerCard"
	vb.add_child(card)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	card.add_child(card_row)
	var badge := _make_badge(speaker)
	card_row.add_child(badge)
	var card_txt := VBoxContainer.new()
	card_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_txt.add_theme_constant_override("separation", 1)
	card_row.add_child(card_txt)
	var speaker_line := _make_label("%s  ·  %s" % [speaker, role], 10, "semibold", Palette.AMBER_DEEP if not _hc() else Palette.HC_ACCENT, HORIZONTAL_ALIGNMENT_LEFT, false)
	speaker_line.name = "SpeakerLine"
	speaker_line.clip_text = true
	card_txt.add_child(speaker_line)
	var title_lbl := _make_label(title_text, 14, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT, true)
	title_lbl.name = "JobTitle"
	card_txt.add_child(title_lbl)
	var intro_lbl := _make_label(intro_text, 11, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT, true)
	intro_lbl.name = "IntroLabel"
	card_txt.add_child(intro_lbl)

	# Board panel
	var board_bg: Color = Palette.HC_PANEL if _hc() else Color("#12233A")
	var board_border: Color = Palette.HC_ACCENT if _hc() else Color("#3E5872")
	var board_panel := _make_panel(board_bg, board_border, 14, 2, 5, 5)
	board_panel.name = "BoardPanel"
	board_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(board_panel)
	_board = BridgeBoard.new()
	_board.name = "BridgeBoard"
	_board.custom_minimum_size = Vector2(0, 230.0)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_panel.add_child(_board)
	_board.setup(state)
	_board.set_hc(_hc())
	_board.stone_pressed.connect(_on_stone_pressed)

	# Hint / status
	_hint_label = _make_label(_hint_default, 11, "semibold", _light_muted(), HORIZONTAL_ALIGNMENT_CENTER, true)
	_hint_label.name = "HintLabel"
	_hint_label.custom_minimum_size.y = 42.0
	vb.add_child(_hint_label)

	# Controls
	var controls := HBoxContainer.new()
	controls.name = "ControlsRow"
	controls.add_theme_constant_override("separation", _gap(6))
	vb.add_child(controls)
	_undo_button = _make_button("UNDO", "secondary", "UndoButton")
	_undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_button.pressed.connect(_on_undo_pressed)
	controls.add_child(_undo_button)
	_hint_button = _make_button("HINT", "teal", "HintButton")
	_hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_button.pressed.connect(_on_hint_pressed)
	controls.add_child(_hint_button)
	_reset_button = _make_button("RESET", "secondary", "ResetButton")
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_button.pressed.connect(_on_reset_pressed)
	controls.add_child(_reset_button)

	_update_hud()


func _initials(name_text: String) -> String:
	var parts: PackedStringArray = name_text.split(" ", false)
	if parts.is_empty():
		return "?"
	if parts.size() == 1:
		return parts[0].substr(0, 1).to_upper()
	var out: String = ""
	for p in parts:
		if p.to_lower() != "the":
			out += p.substr(0, 1).to_upper()
		if out.length() >= 2:
			break
	return out if out != "" else parts[0].substr(0, 1).to_upper()


func _make_badge(name_text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "SpeakerBadge"
	p.custom_minimum_size = Vector2(40, 40)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg: Color = Palette.HC_ACCENT if _hc() else Palette.AMBER
	p.add_theme_stylebox_override("panel", _sb(bg, Palette.HC_CYAN if _hc() else Palette.AMBER_DEEP, 20, 2 if _hc() else 1, 0, 0))
	var l := _make_label(_initials(name_text), 14, "bold", Color("#142033"), HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(l)
	return p


func _update_hud() -> void:
	if _moves_label == null:
		return
	_moves_label.text = "MOVES %d · PAR %d" % [state.moves, int(state.puzzle.get("par", 0))]
	if _hud_title != null:
		if _mode == "campaign":
			_hud_title.text = "RIDGE %d/6  ·  SECTION %d/6" % [int(state.puzzle.get("ridge", 1)), int(state.puzzle.get("slot", 1))]
		elif _mode == "winter":
			_hud_title.text = "PASS %d/4  ·  SECTION %d/6" % [int(state.puzzle.get("ridge", 1)), int(state.puzzle.get("slot", 1))]
		elif _mode == "daily":
			_hud_title.text = "DAILY CAIRN  ·  %s" % _today()
		else:
			_hud_title.text = "WEEKLY TRAIL  ·  %s" % str(state.puzzle.get("name", "")).to_upper()
	if _reset_button != null and not _reset_board_armed:
		_reset_button.text = "RESET"


func _set_status(text: String) -> void:
	if _hint_label != null:
		_hint_label.text = text


func _status_for_selection() -> String:
	if state.selected >= 0:
		return "Waystone %d selected. Tap a ringed neighbour to lay a bridge." % (state.selected + 1)
	return _hint_default


func _on_menu_pressed() -> void:
	_play_sfx("click")
	_show_title()


func _on_stone_pressed(i: int) -> void:
	if _screen != "game" or _modal_kind != "":
		return
	_reset_board_armed = false
	var before_sel: int = state.selected
	var before_moves: int = state.moves
	var res: Dictionary = state.tap_stone(i)
	if bool(res.get("denied", false)):
		_play_sfx("deny")
		var msg: String = str(res.get("message", ""))
		_toast(msg)
		_set_status(msg)
		_board.refresh()
		return
	if bool(res.get("changed", false)):
		_board.clear_hint()
		_play_sfx("move" if state.moves > before_moves else "tick")
		if bool(res.get("solved", false)):
			_play_sfx("job")
			_board.refresh()
			_on_solved()
			return
		var msg2: String = str(res.get("message", ""))
		if msg2 != "":
			_toast(msg2)
			_set_status(msg2)
		else:
			_set_status(_status_for_selection())
		_board.refresh()
		_update_hud()
		return
	# Selection change / deselect only
	if state.selected == -1:
		_play_sfx("tick" if before_sel >= 0 else "click")
	else:
		_play_sfx("select")
	_set_status(_status_for_selection())
	_board.refresh()


func _on_undo_pressed() -> void:
	if _screen != "game" or _modal_kind != "":
		return
	_reset_board_armed = false
	if state.undo():
		_play_sfx("tick")
		_board.clear_hint()
		_board.refresh()
		_update_hud()
		_set_status(_hint_default)
	else:
		_play_sfx("deny")
		_toast("Nothing to undo yet.")
		_set_status("Nothing to undo yet.")


func _on_hint_pressed() -> void:
	if _screen != "game" or _modal_kind != "":
		return
	_reset_board_armed = false
	var h: Dictionary = state.hint()
	if h.is_empty():
		_play_sfx("deny")
		_toast("Nothing left to change.")
		return
	_play_sfx("tick")
	_board.show_hint(h)
	var why: String = str(h.get("text", ""))
	if why == "":
		why = "Remove the extra bridge between the ringed stones." if bool(h.get("remove", false)) else "Join the two ringed waystones."
	var msg: String = "Hint: " + why
	_toast(msg)
	_set_status(msg)


func _on_reset_pressed() -> void:
	if _screen != "game" or _modal_kind != "":
		return
	if not _reset_board_armed:
		_reset_board_armed = true
		_reset_button.text = "RESET?"
		_play_sfx("click")
		_toast("Tap RESET again to clear the bridges.")
		_set_status("Tap RESET again to clear all bridges on this board.")
		return
	_reset_board_armed = false
	_reset_button.text = "RESET"
	state.reset_board()
	_board.clear_hint()
	_board.refresh()
	_update_hud()
	_play_sfx("tick")
	_set_status(_hint_default)


# ── SOLVED FLOW ───────────────────────────────────────────────────────────

func _on_solved() -> void:
	_reset_board_armed = false
	_set_status("Board complete.")
	_update_hud()
	_play_sfx("tick")
	_pending_res = state.last_result.duplicate(true)
	if _mode == "campaign" or _mode == "winter":
		_open_story_modal()
	else:
		_open_mode_result_modal()


func _job() -> Dictionary:
	return state.puzzle


func _open_story_modal() -> void:
	var ctx: Dictionary = _start_modal("story")
	var vb: VBoxContainer = ctx["vb"]
	var job: Dictionary = _job()
	var res: Dictionary = _pending_res
	var ridge: Dictionary = state.current_ridge()
	var is_first: bool = bool(res.get("first_time", false))
	_add_kicker(vb, "SECTION CLEAR  ·  %s" % str(ridge.get("name", "")).to_upper())
	_add_title(vb, str(job.get("title", "")).to_upper(), 20)
	var speaker_lbl := _make_label("— %s, %s" % [str(job.get("speaker", "")), str(job.get("role", ""))], 11, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(speaker_lbl)
	var sr := StarRow.new()
	sr.name = "StoryStars"
	sr.custom_minimum_size = Vector2(110, 32)
	sr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sr.set_stars(int(res.get("stars", 1)), 3, _hc(), 12.0)
	vb.add_child(sr)
	var stat_txt: String = "%d MOVES  ·  PAR %d" % [int(res.get("moves", 0)), int(res.get("par", 0))]
	if int(res.get("hints", 0)) > 0:
		stat_txt += "  ·  %d HINT%s" % [int(res.get("hints", 0)), "S" if int(res.get("hints", 0)) != 1 else ""]
	vb.add_child(_make_label(stat_txt, 11, "semibold", Palette.AMBER_DEEP if not _hc() else Palette.HC_ACCENT))
	var copy_lbl := _make_label(str(job.get("story", "")), 13, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	copy_lbl.name = "StoryCopy"
	vb.add_child(copy_lbl)
	if not is_first:
		vb.add_child(_make_label("Already surveyed — replay complete.", 10, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))

	var btn_text: String = "CONTINUE"
	if int(res.get("new_cairn", -1)) >= 0:
		var ci: int = int(res["new_cairn"])
		vb.add_child(_make_label("CAIRN RESTORED  ·  %s" % str(_cairn_list()[ci]["name"]).to_upper(), 11, "bold", Palette.highlight(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		btn_text = "SEE THE CAIRN"
	elif int(res.get("new_plate", -1)) >= 0:
		var pi: int = int(res["new_plate"])
		vb.add_child(_make_label("%s  ·  %s" % ["PASS PLATE" if _is_winter() else "RIDGE PLATE", str(_ridge_list()[pi]["plate"]).to_upper()], 11, "bold", Palette.highlight(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		btn_text = "HANG THE PLATE"
	elif bool(res.get("campaign_finished", false)) and is_first:
		btn_text = "STAND ON THE SUMMIT"
	elif int(job.get("slot", 0)) == 6:
		btn_text = "CROSS THE PASS"
	var btn := _make_button(btn_text, "primary_small", "StoryContinueButton")
	btn.pressed.connect(_on_story_continue_pressed)
	vb.add_child(btn)
	_finish_modal(ctx)


func _open_cairn_modal() -> void:
	var ci: int = int(_pending_res.get("new_cairn", -1))
	if ci < 0:
		_continue_after_story()
		return
	var cairn: Dictionary = _cairn_list()[ci]
	_play_sfx("cairn")
	var ctx: Dictionary = _start_modal("cairn")
	var vb: VBoxContainer = ctx["vb"]
	_add_kicker(vb, "CAIRN RESTORED")
	_add_title(vb, str(cairn["name"]).to_upper(), 21)
	var vv := VistaView.new()
	vv.name = "CairnVista"
	vv.custom_minimum_size = Vector2(0, 156.0)
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.set_scene(ci, _hc(), false, "cairn", _is_winter())
	vb.add_child(vv)
	var copy_lbl := _make_label(str(cairn["text"]), 12, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	copy_lbl.name = "CairnCopy"
	vb.add_child(copy_lbl)
	var btn_text: String = "CONTINUE"
	if int(_pending_res.get("new_plate", -1)) >= 0:
		btn_text = "SEE THE RIDGE PLATE"
	elif bool(_pending_res.get("campaign_finished", false)) and bool(_pending_res.get("first_time", false)):
		btn_text = "STAND ON THE SUMMIT"
	elif int(_job().get("slot", 0)) == 6:
		btn_text = "CROSS THE PASS"
	var btn := _make_button(btn_text, "primary_small", "CairnContinueButton")
	btn.pressed.connect(_on_cairn_continue_pressed)
	vb.add_child(btn)
	_finish_modal(ctx)


func _open_plate_modal() -> void:
	var pi: int = int(_pending_res.get("new_plate", -1))
	if pi < 0:
		_continue_after_story()
		return
	var ridge: Dictionary = _ridge_list()[pi]
	_play_sfx("plate")
	var ctx: Dictionary = _start_modal("plate")
	var vb: VBoxContainer = ctx["vb"]
	_add_kicker(vb, "PASS PLATE" if _is_winter() else "RIDGE PLATE")
	_add_title(vb, str(ridge["plate"]).to_upper(), 21)
	var vv := VistaView.new()
	vv.name = "PlateVista"
	vv.custom_minimum_size = Vector2(0, 160.0)
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.set_scene(pi, _hc(), false, "plate", _is_winter())
	vb.add_child(vv)
	var copy_lbl := _make_label(str(ridge["plate_text"]), 12, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	copy_lbl.name = "PlateCopy"
	vb.add_child(copy_lbl)
	var btn_text: String = "CONTINUE"
	if bool(_pending_res.get("campaign_finished", false)) and bool(_pending_res.get("first_time", false)):
		btn_text = "STAND ON THE SUMMIT"
	elif pi + 1 < _ridge_list().size():
		btn_text = "ENTER %s" % str(_ridge_list()[pi + 1]["name"]).to_upper()
	var btn := _make_button(btn_text, "primary_small", "PlateContinueButton")
	btn.pressed.connect(_on_plate_continue_pressed)
	vb.add_child(btn)
	_finish_modal(ctx)


func _open_ridge_intro_modal(ridge_index: int) -> void:
	if ridge_index < 0 or ridge_index >= _ridge_list().size():
		_show_title()
		return
	var ridge: Dictionary = _ridge_list()[ridge_index]
	_play_sfx("cairn")
	var ctx: Dictionary = _start_modal("ridge_intro")
	var vb: VBoxContainer = ctx["vb"]
	_add_kicker(vb, "%s %d OF %d" % ["PASS" if _is_winter() else "RIDGE", ridge_index + 1, _ridge_list().size()])
	_add_title(vb, str(ridge["name"]).to_upper(), 22)
	vb.add_child(_make_label(str(ridge["tag"]), 12, "semibold", Palette.highlight(_hc())))
	var vv := VistaView.new()
	vv.name = "RidgeVista"
	vv.custom_minimum_size = Vector2(0, 144.0)
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.set_scene(ridge_index, _hc(), false, "plate", _is_winter())
	vb.add_child(vv)
	var copy_lbl := _make_label(str(ridge["blurb"]), 12, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(copy_lbl)
	var btn := _make_button("BEGIN THE PASS" if _is_winter() else "BEGIN THE RIDGE", "primary_small", "RidgeStartButton")
	btn.pressed.connect(_on_ridge_start_pressed.bind(ridge_index))
	vb.add_child(btn)
	_finish_modal(ctx)


func _open_ending_modal() -> void:
	_play_sfx("ending")
	var ctx: Dictionary = _start_modal("ending")
	var vb: VBoxContainer = ctx["vb"]
	var ending_title: String = "THE WINTER ROAD" if _is_winter() else "THE ROAD IS OPEN"
	var ending_copy: String = "From Frostgate to Aurora, every frozen span is holding. The winter road is open beneath the long night — and every lantern you passed is burning." if _is_winter() else "From Mossgate to Skyroot, every span you built is holding. The old survey road is open again — not as a line on a map, but as a way home."
	var ending_lines: Array = [
		"At Frostgate a lantern burns low, and the white bell rings through the snow.",
		"Every winter cairn is standing. Every pass plate hangs in your Field Atlas.",
		"Tomorrow the long night will end, and someone will follow your bridges into the morning.",
	] if _is_winter() else [
		"Below the clouds, a lantern burns in Fogpine and a bell rings in Cairnwell.",
		"Every cairn is standing. Every ridge plate hangs in your Field Atlas.",
		"Tomorrow someone else will walk this road without knowing they are walking on your bridges.",
	]
	_add_kicker(vb, "WINTER SURVEY COMPLETE" if _is_winter() else "SURVEY COMPLETE")
	_add_title(vb, ending_title, 23)
	var vv := VistaView.new()
	vv.name = "EndingVista"
	vv.custom_minimum_size = Vector2(0, 158.0)
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.set_scene(3 if _is_winter() else 5, _hc(), false, "plate", _is_winter())
	vb.add_child(vv)
	var copy_lbl := _make_label(ending_copy, 14, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	copy_lbl.name = "EndingCopy"
	vb.add_child(copy_lbl)
	for ln in ending_lines:
		vb.add_child(_make_label(str(ln), 11, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
	var tally: String = "24 SECTIONS  ·  %d/8 CAIRNS  ·  %d/4 PASS PLATES  ·  %d STARS" % [state.winter_cairns.size(), state.winter_plates.size(), state.winter_total_stars()] if _is_winter() else "36 SECTIONS  ·  %d/12 CAIRNS  ·  %d/6 RIDGE PLATES  ·  %d STARS" % [state.cairns.size(), state.plates.size(), state.total_stars()]
	vb.add_child(_make_label(tally, 10, "semibold", Palette.accent(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
	var copy_btn := _make_button("COPY RESULT", "secondary", "CopyResultButton")
	copy_btn.pressed.connect(_on_copy_result_pressed)
	vb.add_child(copy_btn)
	var btn := _make_button("RETURN TO TITLE", "primary_small", "EndingReturnButton")
	btn.pressed.connect(_on_ending_return_pressed)
	vb.add_child(btn)
	_finish_modal(ctx)


func _on_story_continue_pressed() -> void:
	_play_sfx("click")
	if int(_pending_res.get("new_cairn", -1)) >= 0:
		_open_cairn_modal()
	elif int(_pending_res.get("new_plate", -1)) >= 0:
		_open_plate_modal()
	elif bool(_pending_res.get("campaign_finished", false)) and bool(_pending_res.get("first_time", false)):
		_open_ending_modal()
	else:
		_continue_after_story()


func _on_cairn_continue_pressed() -> void:
	_play_sfx("click")
	if int(_pending_res.get("new_plate", -1)) >= 0:
		_open_plate_modal()
	elif bool(_pending_res.get("campaign_finished", false)) and bool(_pending_res.get("first_time", false)):
		_open_ending_modal()
	else:
		_continue_after_story()


func _on_plate_continue_pressed() -> void:
	_play_sfx("click")
	if bool(_pending_res.get("campaign_finished", false)) and bool(_pending_res.get("first_time", false)):
		_open_ending_modal()
		return
	var ridge_idx: int = int(_job().get("ridge", 1)) - 1
	if ridge_idx + 1 < _ridge_list().size():
		_open_ridge_intro_modal(ridge_idx + 1)
	else:
		_continue_after_story()


func _continue_after_story() -> void:
	if _mode != "campaign" and _mode != "winter":
		_open_mode_result_modal()
		return
	var job: Dictionary = _job()
	var next_index: int = state.puzzle_index + 1
	if int(job.get("slot", 0)) == 6:
		var ridge_idx: int = int(job.get("ridge", 1)) - 1
		if ridge_idx + 1 < _ridge_list().size():
			_open_ridge_intro_modal(ridge_idx + 1)
			return
		if bool(_pending_res.get("first_time", false)) and bool(_pending_res.get("campaign_finished", false)):
			_open_ending_modal()
			return
		_show_title()
		return
	var jobs: Array = _job_list()
	if next_index < jobs.size():
		_show_game(_mode, str(jobs[next_index]["id"]))
	else:
		_show_title()


func _on_ridge_start_pressed(ridge_index: int) -> void:
	_play_sfx("click")
	var jobs: Array = _job_list()
	var idx: int = clampi(ridge_index * 6, 0, jobs.size() - 1)
	_show_game(_mode, str(jobs[idx]["id"]))


func _on_ending_return_pressed() -> void:
	_play_sfx("click")
	_show_title()


func _open_mode_result_modal() -> void:
	var res: Dictionary = _pending_res
	var ctx: Dictionary = _start_modal("mode_result")
	var vb: VBoxContainer = ctx["vb"]
	var first: bool = bool(res.get("first_time", false))
	if _mode == "daily":
		_add_kicker(vb, _today())
		_add_title(vb, "DAILY CAIRN MARKED" if first else "DAILY CAIRN CLEARED", 21)
	else:
		_add_kicker(vb, "WEEK %d  ·  %s" % [state.week_key_for(_today()), _today()])
		_add_title(vb, "WEEKLY TRAIL CLEARED", 21)
	var sr := StarRow.new()
	sr.name = "ResultStars"
	sr.custom_minimum_size = Vector2(110, 32)
	sr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sr.set_stars(int(res.get("stars", 1)), 3, _hc(), 12.0)
	vb.add_child(sr)
	vb.add_child(_make_label("%d MOVES  ·  PAR %d" % [int(res.get("moves", 0)), int(res.get("par", 0))], 12, "semibold", Palette.text(_hc())))
	if _mode == "daily":
		if first:
			vb.add_child(_make_label("Today's cairn is marked in your Field Atlas.", 12, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		else:
			vb.add_child(_make_label("Already marked today — practice crossing.", 11, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		var streak_line: String = "DAILY STREAK %d  ·  BEST %d" % [state.current_daily_streak(), state.best_daily_streak()]
		vb.add_child(_make_label(streak_line, 11, "bold", Palette.highlight(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
	else:
		var pool_i: int = int(state.puzzle_index)
		var mv := MedallionView.new()
		mv.name = "ResultMedallion"
		mv.custom_minimum_size = Vector2(84, 84)
		mv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mv.set_medallion(pool_i, _hc(), false)
		vb.add_child(mv)
		var mname: String = str(Data.MEDALLION_NAMES[pool_i])
		vb.add_child(_make_label(("NEW MEDALLION  ·  %s" if first else "MEDALLION  ·  %s") % mname.to_upper(), 11, "bold", Palette.highlight(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		if not first:
			vb.add_child(_make_label("Already earned this week — practice crossing.", 11, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
	var copy_btn := _make_button("COPY RESULT", "secondary", "CopyResultButton")
	copy_btn.pressed.connect(_on_copy_result_pressed)
	vb.add_child(copy_btn)
	var btn := _make_button("BACK TO TITLE", "primary_small", "ModeResultButton")
	btn.pressed.connect(_on_mode_result_continue_pressed)
	vb.add_child(btn)
	_finish_modal(ctx)


# ── SURVEY LEDGER (M3) ────────────────────────────────────────────────────

func _ledger_card(vb: VBoxContainer, title: String, lines: Array) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _sb(Palette.panel_alt(_hc()), Palette.line(_hc()), 10, 1, 10, 7))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(card)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", _gap(2))
	card.add_child(cvb)
	cvb.add_child(_make_label(title, 9.5, "bold", Palette.highlight(_hc()) if not _hc() else Palette.HC_CYAN, HORIZONTAL_ALIGNMENT_LEFT))
	for ln in lines:
		cvb.add_child(_make_label(str(ln), 11, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT, true))
	return card


func _open_ledger_modal() -> void:
	var ctx: Dictionary = _start_modal("ledger", true, 405.0)
	var vb: VBoxContainer = ctx["vb"]
	var rank: Dictionary = state.ledger_rank()
	_add_kicker(vb, "SURVEY LEDGER")
	_add_title(vb, str(rank["name"]), 21)
	var note := _make_label(str(rank["note"]), 11, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	note.name = "LedgerNote"
	vb.add_child(note)
	var rank_lbl := _make_label("RANK  ·  %s" % str(rank["name"]), 10, "bold", Palette.accent(_hc()))
	rank_lbl.name = "LedgerRank"
	vb.add_child(rank_lbl)

	var c_card := _ledger_card(vb, "THE OLD SURVEY ROAD", [
		"%d / 36 sections  ·  %d / 12 cairns  ·  %d / 6 ridge plates" % [state.completed_jobs.size(), state.cairns.size(), state.plates.size()],
		"%d / 108 stars  ·  %d / 36 perfect clears" % [state.total_stars(), state.perfect_campaign_count()],
	])
	c_card.name = "LedgerCampaign"
	var w_card := _ledger_card(vb, "THE WINTER SURVEY", [
		"%d / 24 sections  ·  %d / 8 winter cairns  ·  %d / 4 pass plates" % [state.winter_completed.size(), state.winter_cairns.size(), state.winter_plates.size()],
		"%d / 72 stars  ·  %d / 24 perfect clears" % [state.winter_total_stars(), state.perfect_winter_count()],
	])
	w_card.name = "LedgerWinter"
	var d_card := _ledger_card(vb, "DAILY CAIRN & WEEKLY TRAIL", [
		"Daily streak %d  ·  best %d  ·  %d days marked" % [state.current_daily_streak(), state.best_daily_streak(), state.daily_days_done()],
		"Weekly trails %d  ·  %d / 8 medallions" % [state.weekly_weeks_done(), state.medallions.size()],
	])
	d_card.name = "LedgerDaily"
	var total_lbl := _make_label("ALL ROADS  ·  %d / %d STARS  ·  %d / 60 SECTIONS" % [state.total_all_stars(), state.max_all_stars(), state.completed_jobs.size() + state.winter_completed.size()], 10, "semibold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	total_lbl.name = "LedgerTotal"
	vb.add_child(total_lbl)

	var copy_btn := _make_button("COPY SUMMARY", "secondary", "CopyResultButton")
	copy_btn.pressed.connect(_on_copy_result_pressed)
	vb.add_child(copy_btn)
	var close_btn := _make_button("CLOSE LEDGER", "primary_small", "LedgerCloseButton")
	close_btn.pressed.connect(_on_modal_close_pressed)
	vb.add_child(close_btn)
	_finish_modal(ctx)


func _share_text_for_current() -> String:
	if _modal_kind == "ledger":
		return state.share_text_ledger()
	if _mode == "daily":
		return state.share_text_daily(_today(), _pending_res)
	if _mode == "weekly":
		return state.share_text_weekly(state.week_key_for(_today()), _pending_res)
	if _mode == "winter":
		return state.share_text_winter()
	return state.share_text_campaign()


func _on_copy_result_pressed() -> void:
	_play_sfx("click")
	var text: String = _share_text_for_current()
	DisplayServer.clipboard_set(text)
	_toast("Result copied to clipboard.")


func _on_mode_result_continue_pressed() -> void:
	_play_sfx("click")
	_show_title()


# ── MODAL SCAFFOLD ────────────────────────────────────────────────────────

func _start_modal(kind: String, scrollable: bool = false, scroll_min_h: float = 0.0) -> Dictionary:
	_modal_kind = kind
	for c in _modal_root.get_children():
		_modal_root.remove_child(c)
		c.queue_free()
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "ModalDim"
	dim.color = Color(0, 0, 0, 0.86) if _hc() else Color(0.03, 0.07, 0.12, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_root.add_child(dim)
	var center := CenterContainer.new()
	center.name = "ModalCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_root.add_child(center)
	var pw: float = minf(344.0, _view_size().x - 24.0)
	var inner_w: float = pw - 28.0
	var panel := PanelContainer.new()
	panel.name = "ModalPanel"
	panel.custom_minimum_size.x = pw
	panel.add_theme_stylebox_override("panel", _sb(Palette.panel(_hc()), Palette.line(_hc()), 16, 2, 14, 12))
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.name = "ModalBody"
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.custom_minimum_size.x = inner_w
	vb.add_theme_constant_override("separation", _gap(7))
	var scroll: ScrollContainer = null
	if scrollable:
		scroll = ScrollContainer.new()
		scroll.name = "ModalScroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.custom_minimum_size = Vector2(inner_w, scroll_min_h if scroll_min_h > 0.0 else maxf(280.0, _view_size().y - 48.0))
		panel.add_child(scroll)
		scroll.add_child(vb)
	else:
		panel.add_child(vb)
	return {"vb": vb, "scroll": scroll, "panel": panel, "pw": pw}


func _finish_modal(ctx: Dictionary) -> void:
	var panel: PanelContainer = ctx["panel"]
	panel.custom_minimum_size.x = float(ctx["pw"])


func _add_kicker(vb: VBoxContainer, text: String) -> Label:
	var l := _make_label(text, 10, "semibold", Palette.highlight(_hc()) if not _hc() else Palette.HC_CYAN)
	l.name = "ModalKicker"
	vb.add_child(l)
	return l


func _add_title(vb: VBoxContainer, text: String, base_size: int = 20) -> Label:
	var l := _make_label(text, base_size, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	l.name = "ModalTitle"
	vb.add_child(l)
	return l


func _on_modal_close_pressed() -> void:
	_play_sfx("click")
	_close_modal()


# ── HOW TO PLAY ───────────────────────────────────────────────────────────

func _open_howto_modal() -> void:
	var ctx: Dictionary = _start_modal("howto")
	var vb: VBoxContainer = ctx["vb"]
	_add_kicker(vb, "HOW TO PLAY")
	_add_title(vb, "BUILD THE OLD ROAD", 22)
	var lines: Array = [
		"Tap a waystone to wake it. Ringed neighbours are the stones you can join from there.",
		"Tap a neighbour to lay a bridge. Tap it again to double the bridge; tap a third time to take both away.",
		"Every waystone's bridges must add up to its carved number.",
		"Bridges run straight across a row or column. They cannot cross each other, and no stone may block the line.",
		"In the Winter Survey, blue sealed spans are already built and locked in place — leave them standing.",
		"Frostbound waystones wear an ice ring and take single bridges only. A second bridge is not allowed.",
		"All waystones must form one connected road when you finish.",
		"Fewer moves earn more stars. HINT rings a pair and explains the rule it used — overfull, blocked, forced or survey route. UNDO steps back; RESET clears the board.",
		"Every third section restores a cairn. Finishing a ridge hangs its illustrated plate in the Field Atlas.",
		"Daily Cairn refreshes every day. Weekly Trail refreshes each Monday and awards a collectible medallion.",
	]
	for i in range(lines.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(row)
		var num := _make_label(str(i + 1), 12, "bold", Palette.accent(_hc()), HORIZONTAL_ALIGNMENT_CENTER)
		num.custom_minimum_size.x = 20.0
		row.add_child(num)
		var txt := _make_label(str(lines[i]), 12, "regular", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT, true)
		row.add_child(txt)
	var btn := _make_button("GOT IT", "primary_small", "HowToCloseButton")
	btn.pressed.connect(_on_modal_close_pressed)
	vb.add_child(btn)
	_finish_modal(ctx)


# ── FIELD ATLAS (ALBUM) ───────────────────────────────────────────────────

func _open_album_modal() -> void:
	var ctx: Dictionary = _start_modal("album", true)
	var vb: VBoxContainer = ctx["vb"]
	_add_kicker(vb, "FIELD ATLAS")
	_add_title(vb, "CAIRNS · RIDGE PLATES · MEDALLIONS", 17)
	vb.add_child(_make_label("%d / 36 SECTIONS  ·  %d / 12 CAIRNS  ·  %d / 6 PLATES  ·  %d / 8 MEDALLIONS" % [state.completed_jobs.size(), state.cairns.size(), state.plates.size(), state.medallions.size()], 10, "semibold", Palette.highlight(_hc())))
	var stats2 := _make_label("%d STARS OF %d" % [state.total_stars(), state.max_stars()], 10, "semibold", Palette.muted(_hc()))
	vb.add_child(stats2)
	vb.add_child(_make_label("WINTER SURVEY  ·  %d / 24 SECTIONS  ·  %d / 8 CAIRNS  ·  %d / 4 PASS PLATES  ·  %d STARS" % [state.winter_completed.size(), state.winter_cairns.size(), state.winter_plates.size(), state.winter_total_stars()], 10, "semibold", Palette.highlight(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))

	var cairn_title := _make_label("CAIRN POSTCARDS", 11, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT)
	vb.add_child(cairn_title)
	var cg := GridContainer.new()
	cg.name = "AlbumCairns"
	cg.columns = 2
	cg.add_theme_constant_override("h_separation", _gap(7))
	cg.add_theme_constant_override("v_separation", _gap(7))
	cg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(cg)
	for i in range(Data.CAIRNS.size()):
		var cairn: Dictionary = Data.CAIRNS[i]
		var unlocked: bool = state.cairns.has(str(cairn["id"]))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb(Palette.panel_alt(_hc()), Palette.line(_hc()), 10, 1, 6, 6))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cg.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 3)
		card.add_child(cvb)
		var vv := VistaView.new()
		vv.custom_minimum_size = Vector2(0, 70.0)
		vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vv.set_scene(i, _hc(), not unlocked, "cairn")
		cvb.add_child(vv)
		cvb.add_child(_make_label(str(cairn["name"]) if unlocked else "Undiscovered cairn", 10, "bold", Palette.text(_hc()) if unlocked else Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		cvb.add_child(_make_label("CAIRN %d" % (i + 1) if unlocked else "—", 8, "semibold", Palette.highlight(_hc()) if unlocked else Palette.muted(_hc())))

	var wc_title := _make_label("WINTER CAIRN POSTCARDS", 11, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT)
	vb.add_child(wc_title)
	var wcg := GridContainer.new()
	wcg.name = "AlbumWinterCairns"
	wcg.columns = 2
	wcg.add_theme_constant_override("h_separation", _gap(7))
	wcg.add_theme_constant_override("v_separation", _gap(7))
	wcg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(wcg)
	for wi in range(Data.WINTER_CAIRNS.size()):
		var wcairn: Dictionary = Data.WINTER_CAIRNS[wi]
		var wunlocked: bool = state.winter_cairns.has(str(wcairn["id"]))
		var wcard := PanelContainer.new()
		wcard.add_theme_stylebox_override("panel", _sb(Palette.panel_alt(_hc()), Palette.line(_hc()), 10, 1, 6, 6))
		wcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wcg.add_child(wcard)
		var wcvb := VBoxContainer.new()
		wcvb.add_theme_constant_override("separation", 3)
		wcard.add_child(wcvb)
		var wvv := VistaView.new()
		wvv.custom_minimum_size = Vector2(0, 70.0)
		wvv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wvv.set_scene(wi, _hc(), not wunlocked, "cairn", true)
		wcvb.add_child(wvv)
		wcvb.add_child(_make_label(str(wcairn["name"]) if wunlocked else "Undiscovered winter cairn", 10, "bold", Palette.text(_hc()) if wunlocked else Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		wcvb.add_child(_make_label("WINTER CAIRN %d" % (wi + 1) if wunlocked else "—", 8, "semibold", Palette.highlight(_hc()) if wunlocked else Palette.muted(_hc())))

	var plate_title := _make_label("RIDGE PLATES", 11, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT)
	vb.add_child(plate_title)
	var pg := GridContainer.new()
	pg.name = "AlbumPlates"
	pg.columns = 2
	pg.add_theme_constant_override("h_separation", _gap(7))
	pg.add_theme_constant_override("v_separation", _gap(7))
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(pg)
	for i in range(Data.RIDGES.size()):
		var ridge: Dictionary = Data.RIDGES[i]
		var unlocked2: bool = state.plates.has(str(i + 1))
		var card2 := PanelContainer.new()
		card2.add_theme_stylebox_override("panel", _sb(Palette.panel_alt(_hc()), Palette.line(_hc()), 10, 1, 6, 6))
		card2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pg.add_child(card2)
		var pvb := VBoxContainer.new()
		pvb.add_theme_constant_override("separation", 3)
		card2.add_child(pvb)
		var vv2 := VistaView.new()
		vv2.custom_minimum_size = Vector2(0, 70.0)
		vv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vv2.set_scene(i, _hc(), not unlocked2, "plate")
		pvb.add_child(vv2)
		pvb.add_child(_make_label(str(ridge["plate"]) if unlocked2 else "Undiscovered plate", 10, "bold", Palette.text(_hc()) if unlocked2 else Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		pvb.add_child(_make_label(str(ridge["name"]).to_upper() if unlocked2 else "—", 8, "semibold", Palette.highlight(_hc()) if unlocked2 else Palette.muted(_hc())))

	var wp_title := _make_label("WINTER PASS PLATES", 11, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT)
	vb.add_child(wp_title)
	var wpg := GridContainer.new()
	wpg.name = "AlbumWinterPlates"
	wpg.columns = 2
	wpg.add_theme_constant_override("h_separation", _gap(7))
	wpg.add_theme_constant_override("v_separation", _gap(7))
	wpg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(wpg)
	for wi2 in range(Data.WINTER_RIDGES.size()):
		var wridge: Dictionary = Data.WINTER_RIDGES[wi2]
		var wunlocked2: bool = state.winter_plates.has(str(wi2 + 1))
		var wcard2 := PanelContainer.new()
		wcard2.add_theme_stylebox_override("panel", _sb(Palette.panel_alt(_hc()), Palette.line(_hc()), 10, 1, 6, 6))
		wcard2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wpg.add_child(wcard2)
		var wpvb := VBoxContainer.new()
		wpvb.add_theme_constant_override("separation", 3)
		wcard2.add_child(wpvb)
		var wvv2 := VistaView.new()
		wvv2.custom_minimum_size = Vector2(0, 70.0)
		wvv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wvv2.set_scene(wi2, _hc(), not wunlocked2, "plate", true)
		wpvb.add_child(wvv2)
		wpvb.add_child(_make_label(str(wridge["plate"]) if wunlocked2 else "Undiscovered pass plate", 10, "bold", Palette.text(_hc()) if wunlocked2 else Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true))
		wpvb.add_child(_make_label(str(wridge["name"]).to_upper() if wunlocked2 else "—", 8, "semibold", Palette.highlight(_hc()) if wunlocked2 else Palette.muted(_hc())))

	var med_title := _make_label("WEEKLY MEDALLIONS", 11, "bold", Palette.text(_hc()), HORIZONTAL_ALIGNMENT_LEFT)
	vb.add_child(med_title)
	var mg := GridContainer.new()
	mg.name = "AlbumMedallions"
	mg.columns = 4
	mg.add_theme_constant_override("h_separation", _gap(5))
	mg.add_theme_constant_override("v_separation", _gap(5))
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(mg)
	for i in range(Data.MEDALLION_NAMES.size()):
		var unlocked3: bool = state.medallions.has(str(i))
		var mcell := VBoxContainer.new()
		mcell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mcell.add_theme_constant_override("separation", 1)
		mg.add_child(mcell)
		var mv := MedallionView.new()
		mv.custom_minimum_size = Vector2(0, 58.0)
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mv.set_medallion(i, _hc(), not unlocked3)
		mcell.add_child(mv)
		var nm := _make_label(str(Data.MEDALLION_NAMES[i]) if unlocked3 else "?", 8, "semibold", Palette.text(_hc()) if unlocked3 else Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
		mcell.add_child(nm)

	var close_btn := _make_button("CLOSE ATLAS", "primary_small", "AlbumCloseButton")
	close_btn.pressed.connect(_on_modal_close_pressed)
	vb.add_child(close_btn)
	_finish_modal(ctx)


# ── SETTINGS ──────────────────────────────────────────────────────────────

func _open_settings_modal() -> void:
	var ctx: Dictionary = _start_modal("settings")
	var vb: VBoxContainer = ctx["vb"]
	_add_kicker(vb, "SETTINGS")
	_add_title(vb, "TRAIL KIT", 21)
	var lt := _make_button("LARGER TEXT · ON" if state.larger_text else "LARGER TEXT · OFF", "secondary", "LargerTextButton")
	lt.pressed.connect(_on_larger_text_pressed)
	vb.add_child(lt)
	var hc := _make_button("HIGH CONTRAST · ON" if _hc() else "HIGH CONTRAST · OFF", "secondary", "SettingsHCButton")
	hc.pressed.connect(_on_settings_hc_pressed)
	vb.add_child(hc)
	var snd := _make_button("SOUND · ON" if state.sound_on else "SOUND · OFF", "secondary", "SettingsSoundButton")
	snd.pressed.connect(_on_settings_sound_pressed)
	vb.add_child(snd)
	var mot := _make_button("REDUCE MOTION · ON" if state.reduce_motion else "REDUCE MOTION · OFF", "secondary", "SettingsMotionButton")
	mot.pressed.connect(_on_settings_motion_pressed)
	vb.add_child(mot)
	var info := _make_label("Accessibility preferences apply everywhere. Progress is stored only on this device — no account, no network.", 11, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(info)
	var reset_btn := _make_button("TAP AGAIN TO CONFIRM RESET" if _reset_armed else "RESET ALL PROGRESS", "secondary", "ResetProgressButton")
	reset_btn.add_theme_color_override("font_color", Palette.accent(_hc()))
	reset_btn.add_theme_color_override("font_hover_color", Palette.accent(_hc()))
	reset_btn.add_theme_color_override("font_pressed_color", Palette.accent(_hc()))
	reset_btn.pressed.connect(_on_reset_progress_pressed)
	vb.add_child(reset_btn)
	var reset_note := _make_label("Clears both surveys, cairns, ridge and pass plates, daily marks and weekly medallions. Keeps your preferences.", 10, "italic", Palette.muted(_hc()), HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(reset_note)
	var close_btn := _make_button("CLOSE", "primary_small", "SettingsCloseButton")
	close_btn.pressed.connect(_on_modal_close_pressed)
	vb.add_child(close_btn)
	_finish_modal(ctx)


func _on_larger_text_pressed() -> void:
	state.larger_text = not state.larger_text
	state.save_game()
	_play_sfx("click")
	_show_title()
	_open_settings_modal()


func _on_settings_hc_pressed() -> void:
	state.high_contrast = not state.high_contrast
	state.save_game()
	_play_sfx("click")
	_backdrop.set_hc(_hc())
	_show_title()
	_open_settings_modal()


func _on_settings_sound_pressed() -> void:
	state.sound_on = not state.sound_on
	state.save_game()
	if sfx != null:
		sfx.set_enabled(state.sound_on)
	_play_sfx("click")
	_open_settings_modal()


func _on_settings_motion_pressed() -> void:
	state.reduce_motion = not state.reduce_motion
	state.save_game()
	_play_sfx("click")
	_open_settings_modal()


func _on_reset_progress_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_play_sfx("click")
		_open_settings_modal()
		return
	_reset_armed = false
	state.reset_all_progress()
	_close_modal()
	_play_sfx("plate")
	_show_title()
	_toast("All progress reset. Preferences kept.")
