# Stage 3 — Persistent Ecosystem Model

**Implementation:** Stage 3A–3D in one integrated change.  
**Engine:** Godot 4.3.  
**Save schema:** v3 (migrates v1 and v2).

## 3A — Habitat foundation

- `HabitatModel` is the single analytic authority for island bounds, pond water, shoreline buffer, dry land and stable habitat-cell IDs.
- Plant positions remain continuous X/Z coordinates; the 2 m grid is only an environmental lookup structure.
- Initial placement, spread candidates and save normalization use the same dry-land query.
- Legacy plants found in water, shoreline or outside the playable land are discarded during normalization.

## 3B — Environmental state

- Each valid habitat cell stores bounded normalized soil moisture and fertility (0–1).
- Initial values are deterministically seeded from world seed + stable cell ID.
- Environmental state is persisted in schema v3 and normalized against the current valid cell set.
- Soil values recover gently toward stable baselines and are reduced by local plant pressure. There is no destructive drought, plant death, weather or season model.

## 3C — Plant response

- Species requirements live in `PlantSpeciesCatalog`.
- Moisture and fertility produce a conservative growth multiplier bounded to 0.90–1.06.
- Growth and spread progress use the same multiplier; no plant is killed by environmental stress.
- Existing production clock, hourly spread boundaries and 240-plant safety cap remain.

## 3D — Ecosystem integration

- `EcosystemSimulation` owns the update order and advances environmental state at absolute world-hour boundaries before plant growth for the next interval.
- `OfflineSimulation` delegates all authoritative ecosystem advancement to the coordinator.
- Startup, autosave, pause, resume and close already route through `OfflineSimulation`, so they now use the same coordinator.
- Rendering remains a projection of saved plant state; no scene nodes or visual-only state are persisted.

## Integrated acceptance

Run `tests/smoke_ecosystem.gd` with Godot 4.3 headless. It covers habitat classes, initial/spread placement, schema v2 migration, invalid legacy water plants, environmental persistence, save/load, partial checkpoint equivalence, 1×24h vs 24×1h, 1×7d vs 168×1h and the seven-day cap.

Manual Godot/Android visual and performance checks remain separate from headless CI.
