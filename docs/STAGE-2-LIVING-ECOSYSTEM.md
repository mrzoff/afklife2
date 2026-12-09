# Stage 2 — Living Ecosystem

**Branch:** `stage-2-living-ecosystem`  
**Engine:** Godot 4.3  
**Status:** Implementation submitted for CI and manual visual validation.

## Scope

Make vegetation authoritative saved world state rather than a fresh visual-only scatter on every launch.

## Implemented

- Save schema v2 with migration from Stage 1 schema v1.
- Stable plant IDs, species, world position, age and spread counters.
- Deterministic initial population generated from the saved world seed, preserving the prototype's Poisson placement and habitat exclusions.
- Three plant species groups: trees, shrubs and flowers.
- Three growth stages per species, derived from saved age.
- Deterministic offline maturation and natural spread, with spacing and island-boundary checks.
- Global population cap of 240 plants to bound simulation and mobile rendering.
- Startup catch-up runs before child world nodes build their visuals.
- A 60-second active-session autosave advances the same simulation and refreshes visuals only when plants change.
- Plant visuals are reconstructed from saved plant records; generated meshes are not stored.
- Return log reports population, maturation and new sprouts.
- Smoke coverage for deterministic generation, growth/spread, offline integration and v1-to-v2 save migration.

## Current limits

- Plant growth is represented by three mesh-scale stages; species-specific art and richer animation are future visual work.
- Spread uses deterministic candidate placement and simple habitat exclusions; ecological competition, seasons, soil and water availability are not yet modeled.
- Existing residents and buildings remain visual placeholders and are not yet autonomous.
- Android performance and long-duration device tests remain required.

## Acceptance

- Godot 4.3 headless import and all CI smoke checks pass.
- Existing Stage 1 saves migrate without losing timestamps, seed or world-age data.
- Plant state survives close/reopen and determines the visible vegetation.
- A one-day offline simulation produces deterministic, bounded changes.
