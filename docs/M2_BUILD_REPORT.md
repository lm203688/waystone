# Waystone: A Bridge Puzzle — M2 Build Report (The Winter Survey)

## Scope

M2 adds **The Winter Survey**, a second 24-section campaign alongside the 36-section base campaign, without changing the core Hashiwokakero rules.

- 4 passes × 6 sections: Frostgate Pass, Glasswater Pass, Whitebell Pass, Aurora Pass (`win11`…`win46`)
- Board sizes 6×6 → 9×9; island counts 8 → 22; par 7 → 25; 72 stars total
- 8 winter cairns (`wc1`…`wc8`) and 4 pass plates
- 6 winter speakers: Nell Frost, Orin Vale, Mara Sledge, Brother Ansel, Tamsin Reed, The Long-Night Keeper
- New ending: **THE WINTER ROAD**
- Field Atlas integration: winter progress row, 8 winter cairn postcards, 4 pass plates

## New rules

- **Sealed spans** — pre-built bridges (`fixed`) that belong to the unique solution and cannot be modified. They are drawn as ice-blue twin rails with a central ice diamond, and do not count toward player moves or star rating. Tapping one shows: “That span is sealed by winter ice.”
- **Frostbound stones** — islands marked `frost` wear an ice ring and five ice spikes and accept a single bridge only. A second bridge is denied with: “Frostbound waystones take single bridges only.”

## Implementation

- `scripts/data.gd`: winter cast, 4 passes, 8 cairns, 24 verified puzzles with `fixed` and `frost` constraints.
- `scripts/game_state.gd`: save schema v2 with isolated winter progress, locked-edge and frost state, reset/undo/hint handling, winter rewards and ending.
- `scripts/bridge_board.gd`, `scripts/vista_view.gd`, `scripts/main.gd`: winter rendering (ice spans, frost rings, aurora skies, snow), title button, HUD, modals, atlas and settings copy.
- `scripts/capture_shots.gd`: 33 deterministic frames per tier including 8 winter frames.
- `tests/test_rules.gd`: 16,609 checks, 0 failures (all 60 campaign + 24 winter + 8 daily + 8 weekly solutions validated).
- `tests/test_playthrough.gd`: 739 checks, 0 failures, including clearing all 24 winter sections through the real UI.
- `tools/make_store_shots.py`, `tools/check_pages.py`, `.github/workflows/ci.yml`: updated for 33 captures, winter store frames 5 and 8, and M2 page copy.

## Assets

- `shots/`: 33 frames, 720×1280
- `shots_tall/`: 33 frames, 1320×2868
- `shots_wide/`: 33 frames, 2064×2752
- `store/`: 8 iPhone + 8 iPad frames refreshed (frames 5 and 8 feature the Winter Survey)

## Verification

```
RULES PASS: 16609 checks, 0 failures
PLAYTHROUGH PASS: 739 checks, 0 failures
SHOTS DONE: 33 (each tier)
PAGES OK: 3 pages, 16 store frames, 99 captures, local refs and anchors valid
```
