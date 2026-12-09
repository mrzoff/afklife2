# Stage 2 — Living Ecosystem

**Branch:** `stage-2-living-ecosystem`  
**Engine:** Godot 4.3  
**Status:** Balance accepted; offline AFK equivalence fix in progress (keep TEST_TIME_SCALE=100 until final production pass).

## Scope

Make vegetation authoritative saved world state rather than a fresh visual-only scatter on every launch.

## Implemented

- Save schema v2 with migration from Stage 1 schema v1.
- Stable plant IDs, species, world position, age and spread counters.
- Deterministic initial population generated from the saved world seed, with varied young starting ages rather than a fully mature island.
- Three plant species groups: trees, shrubs and flowers.
- Three growth stages per species, derived from saved age.
- Production growth milestones: trees 1h / 6h, shrubs 1h / 6.5h, flowers 1.5h / 6h.
- Production natural spread intervals: flowers 4h, shrubs 6h, trees 8h.
- Deterministic natural spread with spacing and island-boundary checks.
- Global population cap of 240 plants to bound simulation and mobile rendering.
- Startup catch-up runs before child world nodes build their visuals.
- A 60-second active-session autosave advances the same simulation and refreshes visuals only when plants change.
- Plant visuals are reconstructed from saved plant records; generated meshes are not stored.
- Return log reports population, maturation and new sprouts.
- Smoke coverage for deterministic generation, accelerated early growth, species stage diversity in a 3.5-minute QA window, spread, population bounds, offline integration and v1-to-v2 save migration.

## Balance pass

- Shrubs now mature at 1h / 6.5h. The extra half-hour offsets their randomized initial age, preventing most shrubs from becoming adult in the same short QA window.
- Flowers now mature at 1.5h / 6h, keeping them in the middle stage longer instead of rapidly becoming almost entirely adult.
- Spread intervals are flowers 4h, shrubs 6h and trees 8h. Flower spread remains early enough to overlap with maturation, while shrub expansion is less aggressive.
- A dedicated smoke window checks that both shrubs and flowers retain a mix of mid-growth and mature plants after 3.5 real minutes at the temporary 100x QA rate.

## Offline reproduction invariant

- Plant catch-up walks an absolute biological timeline in 1-hour quanta (`BIOLOGICAL_STEP_SECONDS`), using world age as the clock origin.
- Aging continues across partial segments; spawning resolves only on absolute quantum boundaries so chops like `1×90m == 3×30m == 90×1m` compose.
- Equal real elapsed time must yield equal plant populations whether the game opens once or many times.
- Hard population cap remains 240. Island spacing typically soft-caps near ~224; that is accepted and is not a failure.
- `tests/smoke_afk_equivalence.gd` locks remainder chops, `1×24h == 24×1h`, `1×7d == 168×1h`, offline session chopping, zero-elapsed noop and 7-day clamp.

## Temporary QA clock

- `PlantSimulation.TEST_TIME_SCALE = 100.0` accelerates plant biology only.
- The world clock, displayed simulated seconds, world age and seven-day offline cap remain real-time.
- This multiplier is temporary and MUST be restored to `1.0` after acceptance of offline equivalence + final production pass.
- Saves created while the multiplier is active contain accelerated plant ages. Back up the save before testing; discard the QA save after the multiplier is removed, or regenerate the test world. Do not carry accelerated test ages into production.

## Current limits

- Plant growth is represented by three mesh-scale stages; species-specific art and richer animation are future visual work.
- Spread uses deterministic candidate placement and simple habitat exclusions; ecological competition, seasons, soil and water availability are not yet modeled.
- Existing residents and buildings remain visual placeholders and are not yet autonomous.
- Android performance and long-duration device tests remain required.

## Acceptance

- Godot 4.3 headless import and all CI smoke checks pass.
- Existing Stage 1 saves migrate without losing timestamps, seed or world-age data.
- Plant state survives close/reopen and determines the visible vegetation.
- Accelerated QA verifies visible early growth, deterministic spread and population cap at one-hour, one-day and seven-day simulation horizons.
- Restore the QA multiplier to 1.0 before final Stage 2 acceptance.
