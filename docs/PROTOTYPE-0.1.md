# Visual Prototype 0.1

Date: 2026-12-09  
Engine: Godot 4.3 Stable · GDScript · Mobile renderer

## Goal

Verify that the new visual concept reads as one cozy island composition on a lightweight stack, before ecosystem AI or offline simulation.

## Included

- Irregular island top + sand ring + dirt skirt
- Pond
- Poisson-disk trees (4 canopy tints), shrubs, flowers
- Starter path + one house
- 3 bobbing residents
- 5 roaming birds
- Ortho camera pan/zoom (mouse + touch)

## Explicitly out of scope

- Save / offline growth
- Resource economy
- Navigation mesh jobs
- Third-party art packs (pending license audit)
- Android device acceptance (export config comes next)

## How to review

Open `project.godot` in Godot 4.3 and run `scenes/main/main.tscn`.

## Automated smoke

- `tests/smoke_mesh.gd` — island/pond mesh + Poisson sampler
- `tests/smoke_main.gd` — loads `scenes/main/main.tscn` and checks world counts

Android export notes: `docs/ANDROID-EXPORT.md`
