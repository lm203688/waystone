# Waystone: A Bridge Puzzle — M1 Build Report

Date: 2026-12-21 · Environment: Linux VM (Godot 4.8 stable official `6b1d9928d`)

## 1. Scope completed in M1

- Complete playable game: title, 36-section campaign across 6 ridges, Daily Cairn, Weekly Trail, Field Atlas, Settings, How to Play, ending.
- Procedural art (`palette.gd`, `backdrop.gd`, `title_art.gd`, `vista_view.gd`, `medallion_view.gd`, `bridge_board.gd`) and synthesized audio (`synth_audio.gd`); bundled Lato fonts (OFL).
- Puzzle data: 36 campaign + 8 daily + 8 weekly unique-solution boards, 12 cairns, 6 ridge plates, 10 speakers, 8 medallion names.
- App icon `assets/icon.png` 1024×1024 full-bleed.
- Screenshots: 25 frames at 720×1280 (`shots/`), 1320×2868 (`shots_tall/`), 2064×2752 (`shots_wide/`); App Store frames `store/iphone-01..08.png` (1320×2868) and `store/ipad-01..08.png` (2064×2752).
- Static site `index.html`, `privacy.html`, `support.html`; validation tool `tools/check_pages.py`.
- CI `.github/workflows/ci.yml`, docs (`README.md`, `GDD.md`, `APP_STORE_METADATA.md`, this report).

## 2. Validation results

| Check | Result |
|---|---|
| Headless import and boot | PASS (no script errors; 2 ObjectDB exit warnings only) |
| `tests/test_rules.gd` | `RULES PASS: 11113 checks, 0 failures` |
| `tests/test_playthrough.gd` | `PLAYTHROUGH PASS: 509 checks, 0 failures` |
| Capture 720×1280 | `SHOTS DONE: 25` |
| Capture 1320×2868 | `SHOTS DONE: 25` |
| Capture 2064×2752 | `SHOTS DONE: 25` |
| Store compositor | 8 iPhone frames + 8 iPad frames written |
| `tools/check_pages.py` | `PAGES OK: 3 pages, 16 store frames, 75 captures, local refs and anchors valid` |

Playthrough covers: title toggles, How to Play, locked Field Atlas, Settings (all four prefs + restore), Daily Cairn first clear and replay, Weekly Trail first clear + medallion, campaign w11 controls (selection, denial toast, undo, hint, two-step reset), all 36 sections via real `StoneN` buttons including story, cairn, plate, ridge-intro and ending modals, full Field Atlas, revisit flow, two-step Reset All Progress keeping preferences.

## 3. Bugs found and fixed during M1

1. **Puzzle index alignment**: generated island cells were stored unsorted while solution edges referenced sorted indices. Fixed by sorting sampled cells before generating edges, re-running all generators and regenerating `scripts/data.gd`; all 52 boards now validate against goals (degree sums, visibility, non-crossing, connectivity, par).
2. **Undo left source stone selected**: undoing a bridge restored `selected` to the source stone while status text said nothing was selected. `undo()` now clears selection to −1, matching the status line and preventing the next tap from only deselecting.
3. **Stale HUD status behind solved modals**: after solving, the status line kept the previous selection message. `_on_solved()` now sets `Board complete.` before opening story/result modals.
4. **Capture coroutine race**: `_advance_story_to_board()` was called without `await`, so a background coroutine pressed through later modals. Fixed by awaiting; capture now deterministically produces the intended 25 frames.
5. **Test expectations**: double-bridge interaction test now selects a solution edge with multiplicity 2; day/weekly medallion test checks the actual pool unlocked by the fixed date (2026-12-21, week 2973 → pool index 5 Wind Plank). Capture near-complete save uses dictionary types for `completed_jobs`, `cairns`, `plates`, `medallions`.

## 4. Known notes

- Headless test exits emit `ObjectDB instances leaked at exit` warnings (test harness teardown; checks pass; non-blocking).
- Screenshot runs print `ERROR: Condition "status < 0" is true. Returning: ERR_CANT_OPEN` once from the headless VM audio subsystem; images render correctly and are dimension-verified.
- App Store Connect record, iOS archive, upload and submission are **not** part of M1; no ASC write was performed. Release remains pending the existing App Review queue and the earlier planned Echoes: The Velvet Alibi / Harborlight order.

## 5. Next steps (M4, when review queue clears)

1. Archive with Xcode 27 / iOS 27 SDK (`com.lixing.waystone`, team `98KA35Y747`), upload build 1.
2. Create ASC record, privacy questionnaire Data Not Collected, 4+ rating, availability excluding mainland China, price US$4.99, metadata and 8+8 screenshots.
3. Submit 1.0 for review; monitor read-only; on approval back up all source, store frames, metadata and release artifacts to `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\` and update `备份清单.md` / `备份校验.json`.
