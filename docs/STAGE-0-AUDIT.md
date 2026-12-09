# Stage 0 — Audit and Foundation

**Branch:** `stage-0-foundation`  
**Baseline:** Visual Prototype 0.1  
**Engine target:** Godot 4.3  
**Status:** Audit recorded; automated checks strengthened; runtime verification pending.

## 1. Baseline inventory

The current prototype contains:
- Main scene and procedural world builder.
- Seeded island mesh with a sand ring and side skirt.
- Flat pond mesh.
- Seeded Poisson-disk placement for trees, shrubs and flowers.
- Primitive house, three resident placeholders and five bird placeholders.
- Orthographic camera with mouse/touch drag pan and wheel zoom.
- Two headless smoke scripts.

The project is a visual bootstrap, not yet a persistent AFK simulation.

## 2. Findings

| Area | Current state | Stage 0 conclusion |
|---|---|---|
| World geometry | Flat top disk, procedural perimeter, sand ring and skirt | Adequate visual placeholder; terrain height field and real pond basin remain future work |
| Vegetation | Seeded Poisson placement in rectangular candidate area, filtered by normalized island radius | Organic placement foundation; tests now check determinism and minimum spacing |
| Residents | Three primitive models with idle animation only | No job selection, navigation, gathering or construction logic |
| Animals | Five simple bird placeholders with basic movement | No ecosystem simulation or persistence |
| Settlement | One primitive house and starter path | No resource costs, construction stages or saved building state |
| Camera | Drag pan and wheel zoom; touch drag | Pinch zoom and island-aware bounds remain future work |
| Persistence | No authoritative save system | Required before gameplay progression |
| Offline progress | Not implemented | Must be designed around UTC timestamps and bounded catch-up |
| Tests | Scene and mesh smoke scripts | Strengthened to fail on missing world groups and invalid Poisson output |
| CI | No workflow found in baseline | Headless CI workflow added for review; actual hosted run is the acceptance signal |
| Assets | Primitive geometry; no third-party packs imported | Keep asset license register current before importing packs |

## 3. Risks and technical debt

1. **Visual geometry is not gameplay terrain.** `sample_height()` returns a constant height over most of the island. Future placement and navigation need a shared terrain query.
2. **Pond is not a depression.** It is currently a surface mesh positioned over the island top. Shoreline, depth and collision need a later terrain/water task.
3. **Candidate sampling rectangle is not the island shape.** Current plantability is a radial filter; future placement should query a shared island mask and avoid paths, pond and building footprints.
4. **Camera bounds are static.** They will need to derive from world bounds as the island expands.
5. **No save contract exists.** Adding autonomous residents before defining stable resource and save ownership risks expensive rewrites.
6. **Runtime has not been validated here.** Source changes and CI configuration must not be described as passing until Godot 4.3 actually runs the scripts.

## 4. Stage 0 implementation in this branch

- Strengthen `tests/smoke_mesh.gd`:
  - island and pond mesh validity;
  - Poisson sampler returns points;
  - repeated seeded calls produce identical point arrays;
  - every point lies within the requested rectangle;
  - pairwise minimum spacing is respected.
- Strengthen `tests/smoke_main.gd`:
  - fail if required world groups or nodes are missing;
  - enforce minimum vegetation counts and expected resident/bird counts.
- Add a Godot 4.3 headless CI workflow.
- Record the game design and architectural acceptance principles.

## 5. Stage 0 exit criteria

- [ ] Godot 4.3 project imports headlessly without parse/import errors.
- [ ] Mesh and Poisson smoke checks pass.
- [ ] Main-scene smoke checks pass.
- [ ] CI workflow completes successfully on this branch.
- [ ] GDD and architectural boundaries are reviewed.
- [ ] No changes are made directly to `master`.

## 6. Explicitly deferred

- Save schema and migration implementation.
- Offline simulation implementation.
- Height-field terrain, shoreline and pond basin.
- Resident navigation, task state machine and resource economy.
- Building construction stages.
- Pinch zoom and dynamic camera bounds.
- Android device profiling and export validation.

These are subsequent implementation stages, not silently assumed to be complete in Stage 0.
