# Waystone: A Bridge Puzzle — M4 Build Report (The Surveyor's Tutor)

## Scope

M4 turns HINT into an explainable on-device tutor. No new puzzle data, no save-schema change, no network. The App Store release milestone is now tracked separately as M5 because the existing App Review queue is still clearing.

- **Four reasoning tiers** in `GameState.hint()`:
  - `overfull` — a stone carries more bridges than its carved number; the tutor points at a span that contradicts the surveyed solution and explains how to clear it.
  - `blocked` — a stone still needs more bridges than its open spans can ever carry; the tutor clears a wrong span to reopen the crossing.
  - `forced` — remaining need exceeds what all other open spans can carry, so the ringed span must take one bridge or a second rail / double bridge.
  - `route` — when no local rule forces a move yet, the hint openly says it is following the completed survey and explains whether to add a single, add a double or clear an extra span.
- **Hint payload**: every hint now includes `tier` and a plain-English `text` field in addition to `edge`, `a`, `b` and `remove`.
- **HUD**: HINT keeps the ringed pair on the board and shows `Hint: <explanation>` in both the status line and toast. The status line gains a 42px minimum height so two-line explanations read comfortably at 360×640.
- **How to Play**: documents the four tutor reasons and the tap-until-clear cycle for removal hints.
- **Page / metadata refresh**: landing page, support FAQ, App Store description/screenshot caption and CI wording now describe the explainable hints.

## Implementation

- `scripts/game_state.gd`: replaced the previous first-difference hint with `_hint_overfull()`, `_hint_blocked()`, `_hint_forced()`, `_hint_route()`, `_hint_edge_capacity()` and `_hint_wrong_edge()`; local deductions run first and only fall back to a transparent survey-route hint.
- `scripts/main.gd`: hint status uses `h["text"]`, keeps the `Hint:` prefix, updates How to Play copy and status minimum height.
- `scripts/capture_shots.gd`: 36 frames per tier, adding `36_hint_tutor.png` — w11 after one surveyed bridge, where HINT explains the forced double bridge between the 3 and 5 stones.
- `tests/test_rules.gd`: synthetic cases for overfull, blocked, forced single, forced double, second rail, shared-capacity wording and route fallback; a full hint-following sweep across all 60 campaign + winter boards proving convergence; wrong-bridge recovery on `w13`, `w25`, `w42`.
- `tests/test_playthrough.gd`: verifies the HUD shows the tutor explanation text and records a reasoning tier.
- `tools/make_store_shots.py`: frame 3 caption becomes **ONE BRIDGE OR TWO. A HINT THAT EXPLAINS WHY.**; regenerated 8 iPhone + 8 iPad frames.
- `tools/check_pages.py`, `.github/workflows/ci.yml`, `README.md`, `GDD.md`, `APP_STORE_METADATA.md`, `index.html`, `support.html` updated for 36 captures / tutor copy.

## Verification baseline

```
RULES PASS: 16780 checks, 0 failures
PLAYTHROUGH PASS: 777 checks, 0 failures
SHOTS DONE: 36 (each tier: 720x1280, 1320x2868, 2064x2752)
PAGES OK: 3 pages, 16 store frames, 108 captures, local refs and anchors valid
```

Hint-following sweep coverage: 725 forced + 31 route hints across the 36 campaign sections; 339 forced + 23 route hints across the 24 winter sections; all 60 boards reached solved with no loop and no failure. Wrong-bridge recovery solved `w13`, `w25` and `w42`.

## Release note

Waystone is still awaiting App Store Connect record creation / archive / submission (now M5), scheduled after the existing App Review queue clears. No ASC writes or builds were performed in M4.