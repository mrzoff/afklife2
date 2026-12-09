# Stage 1 — Save System and Offline Foundation

**Branch:** `stage-1-save-offline`  
**Engine:** Godot 4.3  
**Status:** Implementation submitted for automated and editor validation.

## Scope

Stage 1 establishes persistence and bounded offline time before adding resident jobs or an economy. It does not claim that the ecosystem or residents already perform gameplay work.

## Implemented

- Versioned JSON save schema (`GameSaveData`, version 1).
- UTC Unix timestamps for creation, last simulation and last save.
- Stable procedural world seed restored before the world builder enters its ready phase.
- `SaveService` validates data, writes to a temporary file and preserves the previous save as a backup during replacement.
- Invalid or unsupported saves are not silently overwritten; startup reports the problem and leaves the file untouched.
- `OfflineSimulation` performs bounded analytical catch-up, capped at seven days, without per-second or per-frame loops.
- Catch-up handles clock rollback as zero elapsed time and records the new simulation timestamp.
- Startup, application pause, resume and close trigger persistence.
- Headless smoke coverage for schema validation, save/load, exact one-hour catch-up, clock rollback and seven-day cap.

## Current simulation placeholder

The saved simulation tracks world age and a deterministic ecosystem-growth accumulator. This is foundation data only; it does not yet change terrain, plant meshes, residents or buildings. Those systems will consume the authoritative state in later stages.

## Validation required

- Godot 4.3 headless import and all smoke tests in GitHub Actions.
- Manual editor run, close/reopen, and confirmation that the same seeded island returns.
- Android pause/resume and process-termination checks remain device acceptance tasks.
