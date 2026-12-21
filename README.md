# Waystone: A Bridge Puzzle

A calm, offline number-bridge (Hashiwokakero) logic puzzle for iPhone and iPad, built with Godot 4.8.

**Join the stones. Rebuild the old road.**

Every carved waystone shows the exact number of bridges it carries. Join stones in the same row or column with one or two bridges, never cross bridges, and reconnect all stones into one network. The 36-section campaign follows an old mountain survey road across six ridges — from Mossgate to Skyroot — restoring a cairn every third section and hanging an illustrated plate every sixth. The **Winter Survey** adds 24 snowbound sections across four passes with sealed spans, frostbound stones and a second ending, **THE WINTER ROAD**.

## What is in the box

- **60 hand-tested sections**: the 36-section campaign across 6 ridges plus the 24-section **Winter Survey** across 4 passes, growing from 6×6 to 9×9 with sixteen recurring speakers.
- **Winter rules**: **sealed spans** are pre-built locked bridges; **frostbound stones** accept single bridges only.
- **20 illustrated cairns** (12 campaign + 8 winter) and **10 plates** (6 ridge + 4 pass), collected in the Field Atlas.
- **Daily Cairn** (8 pools chosen by local date) and **Weekly Trail** (8 pools, Monday–Sunday weeks, 8 collectible medallions).
- **Survey Ledger**: rank ladder from New Recruit to Master Surveyor, campaign/winter totals, perfect clears, daily streaks (current + best), days marked, weekly trails; **COPY RESULT / COPY SUMMARY** copies a clean text summary to the device clipboard (no network).
- **Genuine puzzle rules**: adjacent visibility, single/double bridges, no crossings, degree sums and full connectivity. Every board is generated and verified to have exactly one connected solution.
- **Explainable HINT tutor**: checks overfull stones, blocked roads and forced bridges locally, explains the rule it used, and falls back to a clearly labelled survey-route hint; UNDO and two-step RESET; stars compare moves to par (par+4 for 3★, par+10 for 2★).
- **Accessibility**: Larger Text (115%), High Contrast, Reduce Motion, Sound On/Off; all controls are large labelled buttons.
- **Paid once, fully offline**: no ads, no IAP, no subscriptions, no account, no analytics, no permissions. English-only UI.

## Tech

- Godot 4.8 (`GL Compatibility`), 360×640 logical portrait viewport, runs on iOS 16+ (iPhone + iPad).
- Zero external art or audio assets: all procedurally drawn in `scripts/backdrop.gd`, `title_art.gd`, `vista_view.gd`, `medallion_view.gd`, `bridge_board.gd`, and synthesized in `scripts/synth_audio.gd`.
- Bundled Lato fonts (SIL OFL) in `assets/fonts/`.
- Static site in `index.html`, `privacy.html`, `support.html`; store frames in `store/`; all docs in this repository.

## Project layout

```
scripts/data.gd         36 campaign + 24 winter + 8 daily + 8 weekly puzzle definitions and story/cast copy
scripts/game_state.gd   rules engine (incl. sealed/frost rules), move/undo/hint, rewards, persistence
scripts/main.gd         title, game HUD, modals, Field Atlas, Settings
scripts/bridge_board.gd interactive waystone board (Stone0..N buttons + custom drawing)
scripts/capture_shots.gd deterministic 36-shot driver (phone / tall / iPad tiers)
tests/test_rules.gd     rules, all 60+8+8 solutions, tutor hints, streaks, ranks, share text, persistence (16780 checks)
tests/test_playthrough.gd full UI flow with real buttons incl. Winter Survey, ledger, tutor hint text and copy result (777 checks)
tools/make_store_shots.py  App Store frame compositor (8 iPhone + 8 iPad)
tools/check_pages.py    static site / dimensions validator
```

## Run locally

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64
$GODOT --headless --path . --import
$GODOT --headless --path . -s res://tests/test_rules.gd
$GODOT --headless --fixed-fps 60 --path . -s res://tests/test_playthrough.gd
```

Regenerate screenshots and store frames:

```bash
WAYSTONE_SHOT_DIR=$PWD/shots xvfb-run -a -s "-screen 0 1600x1600x24" $GODOT --path . --resolution 720x1280 -s res://scripts/capture_shots.gd
WAYSTONE_SHOT_DIR=$PWD/shots_tall xvfb-run -a -s "-screen 0 1600x3200x24" $GODOT --path . --resolution 1320x2868 -s res://scripts/capture_shots.gd
WAYSTONE_SHOT_DIR=$PWD/shots_wide xvfb-run -a -s "-screen 0 2300x3100x24" $GODOT --path . --resolution 2064x2752 -s res://scripts/capture_shots.gd
python3 tools/make_store_shots.py shots_tall shots_wide store
python3 tools/check_pages.py
```

## Release status

- v1.0 / build 1 · Bundle `com.lixing.waystone` · SKU `WAYSTONE001` · US$4.99 · availability excludes mainland China · Games → Puzzle.
- **M4 complete (local)**: The Surveyor's Tutor adds explainable overfull / blocked / forced / survey-route hints; rules 16780 checks / UI 777 checks green, 108 captures across three tiers (36 per tier), 16 refreshed store frames, Pages and CI updated.
- App Store Connect record, iOS archive and submission for Waystone are not created yet — the existing review queue is still clearing first.
- See `GDD.md`, `docs/M1_BUILD_REPORT.md`, `docs/M2_BUILD_REPORT.md`, `docs/M3_BUILD_REPORT.md`, `docs/M4_BUILD_REPORT.md` and `APP_STORE_METADATA.md`.
