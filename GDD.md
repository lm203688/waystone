# Waystone: A Bridge Puzzle — Game Design Document (v1.0)

## 1. Pitch

A rain-washed slate mountain. A survey road lost below the clouds. Carved waystones that still remember how many bridges they carry. **Waystone: A Bridge Puzzle** turns Hashiwokakero into a calm, narrative puzzle expedition for iPhone and iPad: one purchase, fully offline, no timer, no fail state.

- Genre: logic puzzle (number bridges / Hashiwokakero) with light narrative progression and collection.
- Platform: iPhone + iPad portrait (360×640 logical, scales to 9:16–3:4), English only.
- Session length: 2–6 minutes per section; 36 sections in the campaign plus 24 in the Winter Survey, plus Daily Cairn and Weekly Trail.
- Business model: paid up front (US$4.99), no ads, no IAP, no subscriptions, no account, no network.

## 2. Core rules

1. Each waystone shows a number from 1 to 6: the exact count of bridges touching it (a double bridge counts as 2).
2. A bridge joins two stones in the same row or column with no other stone between them.
3. An adjacent pair carries zero, one or two bridges. Tapping a neighbour cycles 0 → 1 → 2 → 0.
4. Bridges may not cross.
5. On completion, all numbers must be met **and** all stones must form one connected network.

Interaction: tap a stone to select it (neighbours ringed); tap a ringed neighbour to add a bridge. Tapping the selected stone cancels. While selected, a stone at its number cannot accept another bridge; a crossing attempt shows a clear denial toast. When all numbers are met but the network is still disconnected, the status line says so.

Stars: par is the number of single bridge units in the solution. `moves ≤ par + 4` → 3★; `≤ par + 10` → 2★; otherwise 1★. Moves count only 0→1 or 1→2 additions; removals do not cost a move; UNDO restores the moves snapshot. Best stars are kept on replay.

## 3. Content structure

| Ridge | Sections | Board sizes | Par range | Highlights |
|---|---|---|---|---|
| 1 Mossgate Ridge | w11–w16 | 6×6 | 8–13 | Mossgate Gatepost (cairn 1), Mossgate at Dawn (plate 1) |
| 2 Fogpine Ridge | w21–w26 | 6×7 → 7×7 | 13–20 | Fogpine Lookout (cairn 3), Fern Stile (cairn 2), Fogpine Lantern (plate 2) |
| 3 Cairnwell Ridge | w31–w36 | 7×7 → 7×8 | 16–20 | Lantern Cairn, Cairnwell Bell / Mistwell Arch, The Cairnwell Bell (plate 3) |
| 4 Steelbell Ridge | w41–w46 | 7×8 → 8×8 | 16–24 | Steelbell Post, Shepherd's Rail, Steelbell in Wind (plate 4) |
| 5 Moonhollow Ridge | w51–w56 | 8×9 → 9×9 | 25–33 | Moonhollow Spring, Night Span, Moonhollow Plate (plate 5) |
| 6 Skyroot Ridge | w61–w66 | 9×9 | 27–35 | Skyroot Anchor, The Summit Stone (cairns 11–12), Skyroot Plate (plate 6) |

- **12 cairns** (`c1..c12`): awarded on sections 3 and 6 of each ridge, each with an illustrated vista and story text.
- **6 ridge plates**: awarded on section 6 of each ridge; shown on the next ridge intro and in the Field Atlas.
- **36 section stories** with 10 speakers: Wren (Apprentice Cartographer), Bram Coel (Stonecutter), Hesper Vane (Innkeeper at Fogpine), Pell (Goatherd), Dame Odile (Bell-Ringer), Ivo Marsh (Surveyor), Sana (Herbalist), Old Tarn (Shepherd), Mote (Ridge Fox), The Quiet Keeper (Skyroot Keeper).
- **Ending**: finishing w66 first time opens `THE ROAD IS OPEN`, summarising 36 sections, 12/12 cairns, 6/6 plates and total stars.
- **Daily Cairn**: 8 fixed pools (6×6 n=8 or 7×7 n=11, par 8–15), selected by local date `floor(days) * 7 + 3 mod 8`; marking a day is one-time.
- **Weekly Trail**: 8 fixed pools (8×9 n=18 or 9×9 n=21, par 28–39), selected by Monday-based week key `floor((days + 3) / 7) mod 8`; first clear awards that week's medallion (Dawn Span, Pine Crossing, High Arch, Fog Rail, Moon Span, Wind Plank, Far Ridge, Sky Bridge).

## 4. Puzzle generation and uniqueness

All 36 campaign, 8 daily and 8 weekly boards were generated offline by a custom generator (`/tmp/waygen` during production; definitions live in `scripts/data.gd`):

1. Sample `n` cells on an `R×C` grid and build the visibility edge graph (same row/column, no stone between).
2. Grow a random connected, non-crossing spanning network using edge multiplicities 1 or 2, respecting target degree caps (≤6); add at least `min_extra` cycle edges (and at least one double bridge once n≥10).
3. Prune/limit degrees to keep numbers readable; record par = sum of multiplicities.
4. Run a constraint-propagation + backtracking solver that enumerates **connected** solutions (stopping at 2) to confirm the board has **exactly one** solution.
5. Store islands as `[row, col, number]` and the unique solution as `[a, b, multiplicity]` pairs keyed to island indices.

Campaign scaling: 6×6 → 9×9, 7 → 22 islands, par 8 → 35. Every board in `tests/test_rules.gd` is re-validated against data invariants: alignment, visibility, degree sums, no crossings, connectivity, par, and tap-only replay.

## 5. Art and audio direction

- **Palette**: rain-washed slate/indigo backgrounds (`#12233A`, `#0F1A2A`), amber/ochre bridges and carved number highlights, parchment cream cards and modals, misty blue-grey mountains, tiny amber lantern points. High Contrast swaps to black / yellow / cyan.
- **Backdrop**: layered ridge silhouettes, fine rain, warm moon/sun disc, drifting mist. Title art is a stylised bridge spanning an amber-lit pass.
- **VistaView**: procedural 12-scene cairn postcards (gatepost, stile, lookout, lantern, bell, arch, post, rail, spring, night span, anchor, summit) and 6 ridge plates (dawn arch, pines, bell, wind, moon, summit).
- **MedallionView**: 8 procedural medallions with distinct geometry and amber/teal accents.
- **BridgeBoard**: hexagonal slate waystones with carved numerals, single/double rails, selected ring, neighbour rings, hint rings (dashed) and denial shake-free feedback.
- **Audio**: 11 small SFX + looping ambient mountain theme synthesized at startup in `synth_audio.gd` (click, select, move, deny, tick, star, job, cairn, plate, medallion, ending) — no audio files shipped.

## 6. UX flows

- **Title**: logo art, BEGIN/CONTINUE/REVISIT THE SURVEY, Winter Survey, Daily Cairn + daily streak line, Weekly Trail, Field Atlas, Survey Ledger, Settings, How to Play, quick toggles HC / Sound / Motion.
- **Game HUD**: MENU, ridge/section counter (or mode name), moves + par, speaker card with title/intro, board panel, status/hint line (tutor hints show their rule in plain English), UNDO / HINT / RESET.
- **Section clear**: story modal with stars, moves/par/hints and story text → cairn modal if earned → plate modal if earned → next ridge intro or ending.
- **Field Atlas**: scrollable collection of 12 campaign cairn postcards, 8 winter cairn postcards, 6 ridge plates, 4 pass plates and 8 weekly medallions with locked silhouettes.
- **Settings**: Larger Text, High Contrast, Sound, Reduce Motion, two-step Reset All Progress; preferences persist across resets.
- **Persistence**: JSON at `user://waystone_save.json` (`WAYSTONE_SAVE` env override for tests/captures), schema `SAVE_VERSION = 2`; corrupt saves rejected safely. Saves after every move/section/reward/toggle.

## 7. Accessibility and inclusion

- No timer, no fail state, no move limit, no precision or drag gestures; all controls are large labelled buttons.
- Larger Text scales all font sizes and gaps by 1.15/1.18; modals auto-fit or scroll.
- High Contrast palette with strong black/yellow/cyan separation; Reduce Motion suppresses decorative motion; Sound toggle.
- All game copy written in plain English; HINT explanations spell out overfull, blocked, forced and survey-route reasoning; no external links or UGC inside the app.

## 8. M1 scope vs future milestones

- **M1 (done)**: complete playable game (campaign 36, Daily, Weekly, Field Atlas, Settings), procedural art/audio, rules + UI tests, icon, 3-tier screenshots, store frames, GitHub Pages, CI, docs and App Store metadata.
- **M2 (done)**: **The Winter Survey** — 24 winter sections across 4 passes, sealed spans, frostbound stones, 8 winter cairns, 4 pass plates, 6 winter speakers (Nell Frost, Orin Vale, Mara Sledge, Brother Ansel, Tamsin Reed, The Long-Night Keeper), pass intro scenes and ending `THE WINTER ROAD`; 33-frame captures, updated store frames, Pages, CI and metadata.
- **M4 (done)**: **The Surveyor's Tutor** — explainable hints with four reasoning tiers, expanded How to Play wording, rules/UI tests and 36th capture frame.
- **M5 (in progress — ASC preparation complete, awaiting review queue)**: Xcode 27 / iOS 27.3 SDK archive and signed IPA for build 1 are ready (`dist/Waystone-1.0-build1.ipa`). ASC app `6850462952` now has English metadata, categories, age rating 4+, US$4.99 price, 16 iPhone/iPad screenshots, published "Data Not Collected" privacy, and availability in 174 countries/regions excluding mainland China. Workflow run `50948019672` uploaded build 1 (`VALID`, build ID `c8bc3205-7939-4d6e-b1fc-e32cdb331eef`), attached to version 1.0 (`6a0a1271-940d-40b2-a731-b547b05d15c3`, `PREPARE_FOR_SUBMISSION`), with App Review detail created. App Review submission is intentionally held until the existing review queue clears.

## 9. M2 — The Winter Survey

- **Structure**: 4 passes × 6 sections = 24 new sections (`win11`…`win46`) alongside the 36-section campaign. Sizes grow from 6×6 to 9×9; n from 8 to 22; par from 7 to 25. Total stars in the winter campaign: 72.
- **Passes**: Frostgate Pass, Glasswater Pass, Whitebell Pass, Aurora Pass; each has its own title, keeper, hiker card, intro vista and illustrated pass plate.
- **Sealed spans (封冻桥)**: each winter puzzle lists pre-built locked bridges (`fixed` `[a,b,mult]`) that belong to the unique solution. They render as ice-blue twin rails with a central ice diamond; tapping one gives the denial toast “That span is sealed by winter ice.” Moves and stars count only bridges added by the player (`par - fixed_sum`).
- **Frostbound stones (霜缚石)**: islands listed in `frost` show an ice ring and five ice spikes. They accept one bridge only; a second bridge is denied with “Frostbound waystones take single bridges only.”
- **Rewards**: every third winter section restores a winter cairn (`wc1`…`wc8`); section 6 of each pass awards a pass plate. Finishing the final section opens the ending **THE WINTER ROAD**, tallying 24 sections, 8/8 cairns, 4/4 pass plates and stars.
- **Title and atlas**: the title screen adds THE WINTER SURVEY / CONTINUE / REVISIT THE WINTER SURVEY button beneath the campaign button; footer reads `60 SECTIONS · 20 CAIRNS · 10 RIDGES · 8 MEDALLIONS`. Field Atlas gains winter stats, 8 winter cairn postcards and 4 pass plates.
- **Generation and verification**: offline Python generator (`/tmp/waygen2/gen.py`) samples island layouts, builds a connected non-crossing solution by Kruskal, adds extra and double bridges, chooses frost islands and fixed spans, then a constraint-propagating backtracking solver confirms a unique connected solution with at least three branch nodes. GDScript rule tests verify all 24 winter boards and rules; UI playthrough clears all 24 winter sections with real buttons.
- **Test baseline (M2)**: `test_rules.gd` 16609 checks / 0 failures; `test_playthrough.gd` 739 checks / 0 failures; `capture_shots.gd` outputs 33 frames per tier (720×1280, 1320×2868, 2064×2752); `tools/check_pages.py` passes.

## 10. M3 — The Surveyor's Ledger

- **Survey Ledger**: new title-screen modal summarising rank, campaign totals (sections, cairns, ridge plates, stars, perfect clears), winter totals (sections, winter cairns, pass plates, stars, perfect clears), daily streak / best streak / days marked, weekly trails and medallions, plus a combined `ALL ROADS` stars and sections line.
- **Rank ladder**: `NEW RECRUIT` → `APPRENTICE CARTOGRAPHER` (some progress) → `FIELD SURVEYOR` (campaign complete) → `WINTER CARTOGRAPHER` (winter complete) → `GRAND SURVEYOR` (both complete) → `MASTER SURVEYOR` (all 60 sections at three stars, 180/180).
- **Daily streaks**: derived locally from `daily_done` date keys using civil-date arithmetic. A run still counts if yesterday was marked before today's cairn is solved; best streak scans all historical runs. No schema change (`SAVE_VERSION = 2`).
- **Shareable results without network**: `COPY RESULT` on Daily Cairn, Weekly Trail and both endings (`THE ROAD IS OPEN`, `THE WINTER ROAD`) and `COPY SUMMARY` in the Survey Ledger write a compact UTF-8 text summary to the device clipboard via `DisplayServer.clipboard_set` and show a toast. The game never reads the clipboard and never transmits anything.
- **Title layout**: utility row becomes Field Atlas + Survey Ledger, with Settings + How to Play beneath; a small daily streak line sits under Daily/Weekly.
- **Verification (M3)**: `test_rules.gd` 16638 checks / 0 failures (date round-trips incl. leap day, streak gaps, rank ladder, combined stars, all share strings); `test_playthrough.gd` 774 checks / 0 failures (ledger fresh + mid + mastery, daily modal streak + copy toast, ending copy, reset clears ledger); capture driver emits 35 frames per tier, adding `34_survey_ledger.png` and `35_ledger_master.png`.

## 11. M4 — The Surveyor's Tutor

- **Explainable hints**: `hint()` now returns `tier` (`overfull`, `blocked`, `forced`, `route`) and a plain-English `text` explanation alongside `edge`, `a`, `b` and `remove`.
- **Local deduction first**:
  - `overfull`: a stone carries more bridges than its carved number; clear a span that contradicts the surveyed solution.
  - `blocked`: a stone still needs more bridges than its open spans can ever carry; clear a wrong span to reopen the crossing.
  - `forced`: remaining need exceeds what all other open spans can carry, so the ringed span must take one or two bridges (including second rails and only-route cases).
  - `route`: when no local rule forces a move yet, the hint openly says it is following the completed survey and explains single/double/removal.
- **UI**: HINT keeps the ringed pair on the board, prefixes the explanation with `Hint:` in the status line and toast, and How to Play now explains the four tutor reasons.
- **Verification (M4)**: `test_rules.gd` 16780 checks / 0 failures (synthetic overfull/blocked/single/double/second-rail/capacity/route cases, a 60-board hint-following sweep proving convergence, and wrong-bridge recovery on w13/w25/w42); `test_playthrough.gd` 777 checks / 0 failures (tutor text appears in HUD and records a tier); capture driver emits 36 frames per tier, adding `36_hint_tutor.png` (w11 double-bridge forced move).
