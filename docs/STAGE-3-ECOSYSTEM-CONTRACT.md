# Stage 3 — Ecosystem Model Contract

**Status:** Design proposal; no runtime implementation in this change.  
**Base:** `stage-2-living-ecosystem` at production commit `c75d7a3`.  
**Engine:** Godot 4.3.

## 1. Purpose

Turn the Stage 2 plant population into the first coherent ecosystem model. Stage 3 must establish shared environmental rules and deterministic interactions without prematurely implementing resident jobs, construction, or a large economy.

The AFK-first contract remains unchanged: the world advances while the application is closed; active play is optional; equal elapsed time produces equal authoritative state.

## 2. Current architecture audit

### Existing foundations

- `GameSaveData` owns a versioned save (schema v2), world seed, timestamps, plant records and world-age counters.
- `OfflineSimulation.advance` applies bounded catch-up (maximum seven days) and advances world age.
- `PlantSimulation` owns plant aging and deterministic spread. It uses absolute biological time and hourly spawn boundaries to preserve session equivalence.
- `GameBootstrap` loads and catches up before the world builds visuals; autosave and lifecycle hooks persist state.
- `PrototypeWorldBuilder` renders saved plants, terrain, pond, placeholder house, residents and birds.

### Gaps Stage 3 must address

1. **Habitat rules are local to plant simulation.** Island boundary and pond exclusion are hard-coded as plant placement constants. Terrain rendering and habitat validity do not share an authoritative query.
2. **Environment is not simulated.** There is no persisted soil moisture, fertility, water availability, habitat type, or resource replenishment model.
3. **Organisms do not interact.** Plants grow and spread without competition or environmental feedback. Birds wander randomly in `_process`; they do not consume resources, reproduce, or persist.
4. **Residents are placeholders.** Their bobbing animation is presentation-only. No resident state, task, inventory, or resource transaction exists.
5. **World presentation uses a simplified ground height.** Vegetation is placed at a common island height; a future habitat query must not assume that all points have identical terrain elevation.
6. **Simulation ownership is not yet generalized.** Plant logic is called from offline simulation, but there is no ordered ecosystem coordinator or common contract for future simulation systems.
7. **Save normalization validates plant shape but does not validate habitat.** Old or malformed positions can survive normalization until a simulation pass filters them.

## 3. Stage 3 scope

### In scope

- A deterministic, data-oriented habitat model for the existing island.
- A shared world query for land, pond/water, shoreline and out-of-bounds positions.
- A small environmental state model suitable for offline analytical advancement.
- Plant habitat suitability and bounded environmental feedback.
- A simulation coordinator with explicit, stable update order.
- Save schema migration for any newly authoritative ecosystem fields.
- Tests for determinism, save/load, offline equivalence, bounds and invalid legacy state.

### Explicitly out of scope

- Resident work AI, tree harvesting, hauling, storage and construction.
- Full economy, crafting, market or player-driven resource trading.
- Complex food chains, predators, breeding or animal populations.
- Seasons, weather fronts and detailed climate simulation.
- Multiplayer or server-authoritative simulation.
- Final art, animation and large asset imports.

These belong to later stages and should consume the contracts established here.

## 4. Proposed authoritative model

### 4.1 Habitat query

Introduce one world/habitat service as the authoritative source for spatial rules. Its API should answer, at minimum:

- Is the position inside the playable island?
- Is it water, shoreline, or dry land?
- Is the habitat valid for a given plant species?
- What is the stable habitat/cell identifier for the position?

The initial implementation may use a deterministic low-resolution habitat grid or deterministic analytic masks. Choose the simplest representation that can later be shared by plants, resources, residents and buildings. Do not duplicate pond ellipses or island bounds in each subsystem.

Rendering may sample the habitat service, but visuals must not define authoritative habitat state. Terrain height should be queried separately from habitat classification.

### 4.2 Environmental state

Keep the first model deliberately small. Candidate per-cell values:

- soil moisture;
- soil fertility;
- vegetation pressure / available growing capacity.

Values must have documented units, min/max bounds, deterministic update rules and stable cell IDs. Water bodies and shoreline are habitat classifications, not soil cells.

Avoid introducing a large simulation grid unless tests and profiling show it is needed. A coarse habitat-cell model is acceptable for this stage; plant positions remain continuous and irregular.

### 4.3 Plant-environment interaction

Plant species definitions should describe habitat suitability and environmental demand through data, not scattered species-name conditionals.

Initial interaction set:
- plants can only exist in suitable dry-land habitat;
- growth may be reduced when moisture or fertility is outside a species' preferred range;
- spread candidates must pass habitat suitability and spacing;
- environmental pressure must prevent runaway growth while preserving the accepted first-day / first-week pacing.

Do not add plant death or destructive drought in this stage unless a separate player-friendly rule is approved. AFK absence must not punish the player with ecosystem collapse.

### 4.4 Simulation coordinator

Create a coordinator that advances authoritative ecosystem systems in a documented order. Proposed order:

1. validate and normalize the world state;
2. advance environmental state for elapsed time;
3. advance plant aging using the resulting environmental conditions;
4. resolve plant spread on absolute simulation boundaries;
5. validate invariants and produce a report;
6. let bootstrap persist state and refresh presentation.

The coordinator must not depend on frame delta, node processing order, scene-tree iteration order, or randomize().

### 4.5 Time and determinism

- Keep UTC timestamps and real world age in seconds.
- Preserve the seven-day offline cap and bounded work.
- Preserve the Stage 2 invariant: equal elapsed time must yield equal state regardless of session chopping or save/load boundaries.
- Use stable iteration order and seeded random streams derived from world seed + stable entity/cell IDs + absolute simulation step.
- Do not scale real elapsed time or reintroduce QA time multipliers in production.
- If the environment uses time quanta, anchor them to absolute world age, never to the start of a session.

## 5. Save contract

- Persist only authoritative data: stable IDs, numeric environmental state, and any new simulation cursors required for deterministic boundaries.
- Never persist NodePaths, generated meshes, scene instance IDs or transient animation state.
- Increment schema version only when new authoritative fields are introduced.
- Add explicit migration from schema v2; preserve world seed, creation time, last simulation time, last save time, world age and all valid plant records.
- Missing new fields must receive deterministic defaults derived from the saved world seed, not fresh random values.
- Invalid/out-of-range cell or plant data must be safely normalized or discarded with a test proving the behavior.
- Existing v2 saves must remain loadable; do not require a wipe.

## 6. Performance constraints

- No per-frame simulation for offline systems.
- Work must be bounded by habitat-cell count, entity count and fixed simulation quanta, not by the number of seconds in an absence.
- Retain the plant population safety cap until profiling justifies a change.
- Avoid creating one Node per habitat cell. Simulation data should remain compact arrays/dictionaries; presentation can instance repeated visuals later.
- Add a representative long-run test and record entity/cell counts and runtime cost where measurable.

## 7. Proposed implementation slices

### Stage 3A — Habitat foundation
- Implement the shared habitat query.
- Replace duplicated plant island/pond validity checks with that query.
- Validate old saved plant positions on load/simulation.
- Add tests for island edge, pond center, shoreline margin, dry land and deterministic world-seed behavior.

### Stage 3B — Environmental state
- Add bounded moisture/fertility state with deterministic initialization.
- Add analytical advancement on absolute time boundaries.
- Add schema migration and round-trip tests.
- Do not add weather or seasons.

### Stage 3C — Plant response
- Move species habitat preferences and environmental demand into definitions.
- Apply conservative growth/spread modifiers.
- Preserve non-punitive AFK behavior and the accepted first-day / first-week pace.
- Add multi-session equivalence and long-run population tests.

### Stage 3D — Ecosystem integration
- Route startup, autosave, pause/resume and offline catch-up through one coordinator.
- Produce a concise report of environmental and vegetation changes.
- Verify rendering is a projection of saved state and does not mutate it.

## 8. Acceptance criteria

Stage 3 is accepted only when all are true:

1. One shared habitat query governs plantable land, water and shoreline.
2. No initial, spread, or migrated plant can remain in water or outside valid island land.
3. Same seed and same elapsed time produce byte-equivalent normalized authoritative state.
4. `1×24h == 24×1h`, `1×7d == 168×1h`, and partial-session/save-load chops remain equivalent.
5. Existing Stage 2 schema v2 saves migrate without losing valid plants or timestamps.
6. Offline work remains capped and bounded; no per-second/per-frame catch-up loop.
7. Environmental feedback does not cause mass plant death or stall basic progression.
8. Production horizons (8h / 1d / 7d) retain visible progression and a bounded population.
9. Headless Godot 4.3 CI passes; manual Android performance and visual checks are recorded separately.
10. No resident AI, construction or economy implementation is smuggled into this stage.

## 9. Decisions required before Stage 3A implementation

The following are proposed defaults, not silently approved implementation details:

- **Habitat representation:** coarse deterministic grid shared by all systems, with continuous plant coordinates retained.
- **Environment values:** moisture + fertility only; no seasons/weather in Stage 3.
- **Plant stress:** slow/limited growth and spread only; no plant death in Stage 3.
- **Water behavior:** water and a configurable dry-shore buffer are non-plantable.
- **Resource loop:** natural replenishment can be represented as environmental capacity, but harvestable wood/inventory belongs to resident/economy stages.

Implementation should begin only after these defaults are accepted or adjusted.
