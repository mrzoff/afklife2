# AFK Island 2.0 — Game Design Document

**Status:** Foundation draft  
**Engine:** Godot 4.x / GDScript  
**Target:** Android first; desktop editor and test builds  
**Design pillars:** Living ecosystem, autonomous village, relaxed AFK progression

## 1. Product vision

AFK Island is a small island that develops into a living ecosystem and a self-sustaining village while the player is away. The player is an observer, planner and occasional helper—not a full-time operator.

The island should feel alive when the player returns: vegetation has grown, residents have gathered resources, buildings have progressed, and the natural environment has changed. Optional interactions provide short bursts of agency and rewards, but must never become mandatory repetitive work.

## 2. Core pillars

1. **AFK-first progression.** Meaningful progress continues offline. Active play is optional and offers bonuses rather than being required to prevent decay.
2. **Living ecosystem.** Land, plants, trees, water, animals and residents form a coherent world. Growth should look organic, not like a visible tile grid.
3. **Autonomous village.** Residents have readable needs and jobs: gather wood, carry resources, build and maintain simple structures.
4. **Organic presentation.** Island coastlines, vegetation placement, paths and settlement growth avoid rigid square patterns.
5. **Mobile-friendly simplicity.** Orthographic/isometric camera, readable silhouettes, touch-first controls, low draw-call and memory budgets.
6. **Trustworthy simulation.** Offline progress is deterministic, bounded and saved safely. Returning after a long absence must not corrupt the world or require simulating every missed frame.

## 3. Player experience

### First session
- The player sees a small, attractive island with a pond, vegetation and a tiny settlement.
- The world communicates that it is alive even before complex systems are unlocked.
- The player can inspect the island, move the camera and use a small number of optional interactions.

### First 24 hours
- Changes should be clearly noticeable after a short absence.
- Plants mature, vegetation spreads into nearby suitable land, and residents make visible progress toward useful tasks.
- The player should understand what changed from a concise return summary.

### First week
- The island should read as a functioning ecosystem with a recognizable village.
- Expansion remains legible and paced; the world must not become visually overcrowded.
- Progress should continue without requiring daily check-ins.

## 4. Core gameplay loop

1. **World simulation:** plants grow, resources replenish within limits, residents select and perform tasks.
2. **Settlement progress:** residents gather, transport and consume resources to complete construction stages.
3. **Player return:** show a summary of meaningful changes and any completed milestones.
4. **Optional interaction:** fishing, collection, events or short mini-games provide bonus rewards.
5. **Light planning:** the player may choose priorities or place/approve a limited number of projects.
6. **AFK:** the simulation advances safely while the application is closed.

No core system should require the player to keep the application open.

## 5. World and growth rules

- The island is continuous-looking and organic; technical chunking may be used internally but must not dictate visible square borders.
- Trees and other plants use seeded, irregular placement with minimum spacing and habitat constraints. Plant IDs, species, positions, ages and spread state are authoritative saved data.
- Expansion happens gradually at island edges and should visually blend into existing terrain.
- Land, water, sand, vegetation and structures need clear visual separation.
- Water bodies should eventually be represented by terrain-aware depressions or explicit shoreline geometry, not merely a flat surface laid over grass.
- Simulation and rendering are separate: visual detail must not determine the authoritative world state.

## 6. Residents and settlement

Residents are autonomous agents with simple, inspectable state machines. Initial jobs should be deliberately narrow:

- Idle / choose task
- Travel to a resource
- Gather
- Carry to storage or construction site
- Build
- Return / idle

Residents must not teleport resources or instantly complete work in the visual layer. Resource changes and task completion are owned by simulation systems; animations represent those outcomes.

Construction consumes explicit resources and advances through saved stages. If resources are unavailable, residents wait or select another valid task. Avoid deadlocks and infinite task switching.

## 7. Progression and pacing

- The first day must feel rewarding and visibly change the island.
- The first week should establish the full basic ecosystem and a small functioning settlement.
- Use diminishing returns and soft caps to prevent runaway growth, not long periods of imperceptible progress.
- Offline time should be capped or processed in bounded analytical steps. Excessively long absences must not create unbounded loops or impossible resource totals.
- Avoid punitive decay, forced streaks and mechanics that punish a player for being away.

Exact numerical curves belong in a balance specification and must be tuned through repeatable simulations, not guessed in presentation code.

## 8. Save and offline simulation principles

- Persist authoritative state, not transient visuals.
- Store timestamps in UTC. Distinguish the last simulation timestamp from the last successful save timestamp.
- Use a versioned save schema and explicit migration path.
- Validate loaded values and provide safe defaults for missing or invalid fields.
- Apply offline elapsed time with a maximum catch-up window and bounded work.
- Make simulation deterministic where practical: seeded random streams, stable iteration order and reproducible tests.
- Save atomically where the platform permits; never overwrite a valid save with a partially serialized state.

## 9. Camera and controls

- Orthographic/isometric presentation.
- Drag to pan; pinch or wheel to zoom.
- Camera bounds should follow the playable island and expand with it, rather than relying on an arbitrary fixed rectangle.
- Touch gestures must distinguish a camera drag from taps and future world interactions.
- Keep important gameplay readable at the default zoom on a phone-sized display.

## 10. Optional active play

Fishing, collection, timed events and mini-games are bonus interactions. They may accelerate or diversify rewards, but must not gate basic ecosystem growth, resident survival or settlement construction.

## 11. Technical direction

- Keep simulation, save data, world generation, resident AI, presentation and UI in separate modules.
- Prefer data-driven definitions for plants, resources, buildings and resident jobs.
- Use stable IDs for saved entities and definitions.
- Do not persist NodePaths, scene instance IDs or generated mesh data as authoritative state.
- Procedural generation must be reproducible from a saved world seed.
- Optimize for mobile early: instance repeated props, limit expensive transparent effects and profile on a real Android device.

## 12. Non-goals for the foundation milestone

- No full economy or monetization.
- No complex resident personality simulation.
- No multiplayer dependency.
- No large crafting tree.
- No requirement for daily login.
- No final art lock-in before the asset and license audit.

## 13. Acceptance principles

A feature is not complete merely because it appears in a screenshot. It must have:
- a clear owner for authoritative state;
- defined save/load behavior if persistent;
- deterministic or bounded offline behavior if simulated;
- automated checks for critical invariants;
- a mobile performance and interaction consideration;
- documented limitations where runtime or device validation has not yet occurred.
