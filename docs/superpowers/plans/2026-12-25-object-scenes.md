# Object Scenes Implementation Plan

> **For agentic workers:** executed natively in one session (superpowers:executing-plans).

**Goal:** Every game object is a saved, editable scene, and the one placed in a room is the one that runs.
**Architecture:** Each placement root keeps its class (`RoomCrate`, …) and top-left position; its live parts are
children (`Body`, `Slider`, `Socket`, `Light`). `main.tscn` holds all systems; `main.gd` loads rooms in
`_enter_tree`, before its children become ready, and hands the placed objects to the systems in `_ready`.
**Tech Stack:** Godot 4.8, GDScript, noita_engine extension (unchanged).
**Spec:** docs/superpowers/specs/2026-12-25-object-scenes-design.md

## Global Constraints
- Gameplay identical: same suite failures as the baseline (2 in test_map_memory.gd), same route results.
- Jeremy's uncommitted edits stay uncommitted. Doors and lifts stay cells.

## Review Focus
- Grabbing and dropping a linked sentence keeps its joints: words return to their own parent node.
- Saving a room keeps instances: nested nodes are never re-owned or unpacked.
- A placed value equal to the script default but not the scene default survives a save.
- A node with a bare script instead of its scene is a loader error, not a crash.
- Opening main.tscn in the editor runs no simulation and moves nothing.

## Tasks
- [x] 1. Object scenes in `game/objects/*/`, `game/words/{word,slot}/`; each class has `static make()`.
      `LevelLoader.instance(path)` keeps edit state so saves diff against the scene.
- [x] 2. Systems adopt placed nodes: `WordSystem.adopt_word/adopt_slot`, `ObjectSystem.adopt(node, room)`;
      the `add_*` functions instantiate the scene and adopt it.
- [x] 3. `game/player/player.tscn`: sprite, camera, held-piece nodes; tunables exported.
- [x] 4. `main.tscn` holds world, rooms, player, systems, fade, map screen; systems' tunables exported.
- [x] 5. Loader, session, level tool and fixtures handle instances; convert saved rooms.
- [x] 6. Tests for the Review Focus; full suite, routes and an editor open compared with the baseline.
