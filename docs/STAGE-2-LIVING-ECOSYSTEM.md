# Stage 2 — Living Ecosystem

**Branch:** `stage-2-living-ecosystem`  
**Engine:** Godot 4.3  
**Status:** Accelerated QA balance pass; manual visual validation pending.

## Scope

Make vegetation authoritative saved world state rather than a fresh visual-only scatter on every launch.

## Implemented

- Save schema v2 with migration from Stage 1 schema v1.
- Stable plant IDs, species, world position, age and spread counters.
- Deterministic initial population generated from the saved world seed, with varied young starting ages rather than a fully mature island.
- Three plant species groups: trees, shrubs and flowers.
- Three growth stages per species, derived from saved age.
- Production growth milestones: trees 1h / 6h, shrubs 30m / 3h, flowers 15m / 1.5h.
- Production natural spread intervals: flowers 2h, shrubs 4h, trees 8h.
- Deterministic natural spread with spacing and island-boundary checks.
- Global population cap of 240 plants to bound simulation and mobile rendering.
- Startup catch-up runs before child world nodes build their visuals.
- A 60-second active-session autosave advances the same simulation and refreshes visuals only when plants change.
- Plant visuals are reconstructed from saved plant records; generated meshes are not stored.
- Return log reports population, maturation and new sprouts.
- Smoke coverage for deterministic generation, accelerated early growth, spread, population bounds, offline integration and v1-to-v2 save migration.

## Temporary QA clock

- `PlantSimulation.TEST_TIME_SCALE = 100.0` accelerates plant biology only.
- The world clock, displayed simulated seconds, world age and seven-day offline cap remain real-time.
- This multiplier is temporary and MUST be restored to `1.0` after manual acceptance.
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
