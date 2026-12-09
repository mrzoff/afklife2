# AFK Island 2.0

Living Island Village prototype on **Godot 4.3** (GDScript).

This is a **new project**, not a mechanical port of the Unity AFK Island repo.
The Unity project remains the rules/reference archive.

## Current milestone — Visual Prototype 0.1

- Organic island mesh + sand ring + pond
- Procedural trees / shrubs / flowers (Poisson disk placement)
- One house, three residents, birds
- Orthographic camera: drag pan, wheel zoom, arrow keys
- Mobile renderer enabled for early Android path

## Open in Godot

1. Install / use Godot **4.3 Stable**
2. Import `project.godot`
3. Run main scene (`F5`)

Do **not** press Run/Play while a utility script is open (e.g. `scripts/world/island_mesh_builder.gd`). Those files are `RefCounted` helpers, not entry points — Godot will show an alert about `SceneTree`/`MainLoop`.

Local editor used during bootstrap: `D:\Godot\Godot_v4.3-stable_win64.exe`

### Headless smoke (Windows)

```powershell
& "D:\Godot\Godot_v4.3-stable_win64_console.exe" --headless --path "D:\afk\AFKIsland-2.0" -s "res://tests/smoke_mesh.gd"
& "D:\Godot\Godot_v4.3-stable_win64_console.exe" --headless --path "D:\afk\AFKIsland-2.0" -s "res://tests/smoke_main.gd"
```

Expect `SMOKE main_ok` with ~38 trees, 3 residents, 5 birds. Headless runs may log dummy-renderer `Parameter "m" is null` noise; ignore if smoke scripts pass.

## Layout

```
scenes/        main and future gameplay scenes
scripts/       core, world, interaction, residents, animals
data/          Resource definitions (later stages)
assets/        glTF packs after license audit
docs/          concept notes and stage reports
tests/         future deterministic checks
ASSET_LICENSES.csv
```

## Next steps

1. Stage 0 remainder: GDD 2.0 + Unity rule map
2. Swap placeholders for audited CC0 packs (Quaternius / KayKit / Kenney)
3. Stage 1: Android export smoke on a real device
4. Stage 3+: ecosystem growth and offline simulation

## Controls

| Input | Action |
| --- | --- |
| LMB / MMB drag | Pan |
| Mouse wheel | Zoom |
| Arrow keys / WASD via ui_* | Pan |
| Touch drag | Pan |
