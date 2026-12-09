# Android export (Stage 1)

Godot **4.3** on Windows — configure once in the editor (no keystore in repo).

1. Install **Android SDK**, **JDK 17**, and **Android build template** via Godot: *Editor → Manage Export Templates* and *Editor → Editor Settings → Export → Android*.
2. *Project → Export → Add → Android*. Create `export_presets.cfg` locally (gitignored if it contains paths) or keep presets only on your machine until CI is defined.
3. Use **Mobile** renderer (already set in `project.godot`).
4. First smoke: export debug APK and run on a physical device; check pan/zoom and frame time on the prototype island.

Do **not** commit `.keystore`, `*.jks`, or `google-services.json`.