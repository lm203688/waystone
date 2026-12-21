extends RefCounted
# Waystone palette — rain-washed slate mountains, amber waystones, parchment.

const SKY := Color("#1B2A44")
const SKY_DEEP := Color("#101B2E")
const SKY_MID := Color("#2B4462")
const MIST := Color("#B9CAD4")
const FOG := Color("#DCE7EC")
const PAPER := Color("#F6EFE2")
const PAPER_ALT := Color("#EDE2CF")
const INK := Color("#142033")
const SLATE := Color("#334B63")
const STONE := Color("#4B6276")
const STONE_DARK := Color("#273A4D")
const STONE_LIGHT := Color("#6E8496")
const AMBER := Color("#F0A63A")
const AMBER_DEEP := Color("#C97A20")
const EMBER := Color("#D9684A")
const PINE := Color("#2E6F66")
const MOSS := Color("#6C9A7A")
const MOON := Color("#F6E3B4")
const MUTED := Color("#9FB0BD")
const MUTED_DARK := Color("#5B6F7E")
const LINE := Color("#C8BBA4")
const CARD := Color("#F6EFE2")

const HC_BG := Color("#000000")
const HC_PANEL := Color("#0B0B0B")
const HC_TEXT := Color("#FFFFFF")
const HC_ACCENT := Color("#FFE14D")
const HC_CYAN := Color("#55E6FF")
const HC_EMBER := Color("#FF6B4A")


static func bg(hc: bool) -> Color:
	return HC_BG if hc else SKY


static func panel(hc: bool) -> Color:
	return HC_PANEL if hc else PAPER


static func panel_alt(hc: bool) -> Color:
	return Color("#151515") if hc else PAPER_ALT


static func text(hc: bool) -> Color:
	return HC_TEXT if hc else INK


static func muted(hc: bool) -> Color:
	return Color("#DDDDDD") if hc else MUTED


static func accent(hc: bool) -> Color:
	return HC_ACCENT if hc else AMBER


static func highlight(hc: bool) -> Color:
	return HC_CYAN if hc else Color("#2A7F99")


static func line(hc: bool) -> Color:
	return Color("#FFFFFF") if hc else LINE


static func stone_fill(hc: bool) -> Color:
	return Color("#1A1A1A") if hc else STONE


static func stone_edge(hc: bool) -> Color:
	return HC_ACCENT if hc else STONE_DARK


static func bridge_color(hc: bool) -> Color:
	return HC_ACCENT if hc else Color("#D59A52")


static func bridge_shadow(hc: bool) -> Color:
	return Color("#FFFFFF") if hc else Color("#6E4B2A")
