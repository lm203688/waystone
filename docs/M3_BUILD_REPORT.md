# Waystone: A Bridge Puzzle — M3 Build Report (The Surveyor's Ledger)

## Scope

M3 is a retention, reflection and sharing layer built entirely offline — no new puzzle data, no schema change, no network.

- **Survey Ledger** screen from the title: rank, campaign totals, winter totals, perfect (three-star) clears, daily streaks, weekly trails, medallions and combined stars.
- **Rank ladder**: New Recruit → Apprentice Cartographer → Field Surveyor → Winter Cartographer → Grand Surveyor → Master Surveyor (all 60 sections at three stars, 180/180).
- **Daily streak**: derived from locally saved daily dates; handles leap days, year boundaries, historical bests, and a grace window where yesterday's run still counts until today's cairn is solved.
- **Copy result / summary**: daily result, weekly result, both endings and the ledger copy a compact text summary to the device clipboard with a toast. The app never reads the clipboard and transmits nothing.
- **Title**: Field Atlas + Survey Ledger utility row, Settings + How to Play row, and a small daily streak line.

## Implementation

- `scripts/game_state.gd`: civil-date round-trip helper, `current_daily_streak`, `best_daily_streak`, `daily_days_done`, `weekly_weeks_done`, `perfect_campaign_count`, `perfect_winter_count`, `total_all_stars`, `max_all_stars`, `ledger_rank`, `star_string`, and share text builders for daily, weekly, campaign ending, winter ending and ledger.
- `scripts/main.gd`: Ledger button and modal, title streak label, arranged utility rows, copy-result buttons on daily/weekly result and ending modals, `_share_text_for_current`, `_on_copy_result_pressed` using `DisplayServer.clipboard_set`.
- `scripts/capture_shots.gd`: 35 frames per tier, adding `34_survey_ledger.png` (mid-survey with 4-day streak) and `35_ledger_master.png` (Master Surveyor, 180/180 stars, 7-day current / 12-day best streak).
- `tests/test_rules.gd`: date round-trips, streak gaps, best run, rank transitions, perfect counts, share strings.
- `tests/test_playthrough.gd`: fresh ledger, copy toast, daily streak line, title streak, campaign/winter rank transitions, ending copy button, reset clears streak.
- Pages, privacy/support copy, CI and store composer updated for the Survey Ledger, streaks and 35 frames.

## Verification baseline

```
RULES PASS: 16638 checks, 0 failures
PLAYTHROUGH PASS: 774 checks, 0 failures
SHOTS DONE: 35 (each tier: 720x1280, 1320x2868, 2064x2752)
PAGES OK: 3 pages, 16 store frames, 105 captures, local refs and anchors valid
```
