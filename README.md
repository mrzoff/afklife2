# AFK Island 2.0

Living Island Village prototype on **Godot 4.3** (GDScript).

This is a **new project**, not a mechanical port of the Unity AFK Island repo. The Unity project remains the rules/reference archive.

## Current milestones

### Visual Prototype 0.1
- Organic island mesh + sand ring + pond
- Procedural trees / shrubs / flowers (Poisson disk placement)
- One house, three resident placeholders, birds
- Orthographic camera: drag pan, wheel zoom
- Mobile renderer enabled for early Android path

### Stage 1 — Save and offline foundation
- Versioned JSON save data and safe replacement with backup
- UTC timestamps and deterministic world seed restore
- Bounded offline catch-up (maximum seven days)
- Save on startup, pause, resume and close
- Headless persistence smoke tests

### Stage 2 — Living ecosystem
- Versioned save schema v2 with migration from v1
- Persistent plant records with stable IDs, species, position and age
- Three growth stages for trees, shrubs and flowers
- Deterministic offline maturation and natural spread at production time scale
- AFK invariant: equal elapsed time yields equal plant results (session chopping safe)
- Plant visuals reconstructed from saved world state
- Soft spatial plateau ~220–224; hard population cap 240

Residents and buildings remain visual placeholders; autonomous village jobs are a later stage.

## Open in Godot

1. Use Godot **4.3 Stable**.
2. Import `project.godot`.
3. Run the main scene (`F5`).

Do **not** press Run/Play while a utility script is open (e.g. `scripts/world/island_mesh_builder.gd`). Those files are `RefCounted` helpers, not entry points.

### Headless smoke (Windows)

```powershell
& "D:\Godot\Godot_v4.3-stable_win64_console.exe" --headless --path "D:\afk\AFKIsland-2.0" -s "res://tests/smoke_mesh.gd"
& "D:\Godot\Godot_v4.3-stable_win64_console.exe" --headless --path "D:\afk\AFKIsland-2.0" -s "res://tests/smoke_persistence.gd"
& "D:\Godot\Godot_v4.3-stable_win64_console.exe" --headless --path "D:\afk\AFKIsland-2.0" -s "res://tests/smoke_main.gd"
```

## Layout

```
scenes/        main and future gameplay scenes
scripts/       core, world, interaction, residents, animals
data/          Resource definitions (later stages)
assets/        audited art packs
docs/          concept notes and stage reports
tests/         deterministic headless checks
ASSET_LICENSES.csv
```

## Controls

| Input | Action |
| --- | --- |
| LMB / MMB drag | Pan |
| Mouse wheel | Zoom |
| Arrow keys / WASD via ui_* | Pan |
| Touch drag | Pan |
