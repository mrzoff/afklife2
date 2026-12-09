# Stage 2 — Living Ecosystem

**Branch:** `stage-2-living-ecosystem`  
**Engine:** Godot 4.3  
**Status:** Production clock restored (`TEST_TIME_SCALE = 1.0`); local production smokes PASS.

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
- Deterministic natural spread with spacing, island-boundary and pond/shoreline exclusion checks.
- Legacy plant records placed in the pond are filtered during simulation, including zero-elapsed load passes.
- Global population cap of 240 plants to bound simulation and mobile rendering.
- Soft spatial plateau typically near ~220–224 plants; hard cap 240 remains a safety limit, not a fill target.
- Startup catch-up runs before child world nodes build their visuals.
- A 60-second active-session autosave advances the same simulation and refreshes visuals only when plants change.
- Plant visuals are reconstructed from saved plant records; generated meshes are not stored.
- Return log reports population, maturation and new sprouts.

## Offline reproduction invariant

- Plant catch-up walks an absolute biological timeline in 1-hour quanta (`BIOLOGICAL_STEP_SECONDS`), using world age as the clock origin.
- Aging continues across partial segments; spawning resolves only on absolute quantum boundaries so chops like `1×90m == 3×30m == 90×1m` compose.
- Equal real elapsed time must yield equal plant populations whether the game opens once or many times.
- `tests/smoke_afk_equivalence.gd` locks remainder chops, day/week equivalence, offline session chopping, zero-elapsed noop and 7-day clamp.
- `tests/smoke_afk_session_persist.gd` locks the same 90-minute chops with save/load between sessions.

## Production clock

- `PlantSimulation.TEST_TIME_SCALE = 1.0`.
- World clock, offline simulated seconds, world age and the seven-day offline cap stay in real time.
- Discard accelerated QA saves created while the temporary ×100 multiplier was active.

## Current limits

- Plant growth is represented by three mesh-scale stages; species-specific art and richer animation are future visual work.
- Spread uses deterministic candidate placement and simple habitat exclusions; ecological competition, seasons, soil and water availability are not yet modeled.
- Existing residents and buildings remain visual placeholders and are not yet autonomous.
- Android performance and long-duration device tests remain required.

## Acceptance

- Godot 4.3 headless import and all CI smoke checks pass at production scale.
- Existing Stage 1 saves migrate without losing timestamps, seed or world-age data.
- Plant state survives close/reopen and determines the visible vegetation.
- Production horizons (8h / 1d / 7d) verify growth, deterministic spread, soft plateau and hard cap.
- AFK equivalence holds for chopped sessions with and without save/load between intervals.
