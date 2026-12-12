---
name: create-unfair-level
description: Use when designing, implementing, extending, or reviewing a built-in UNFAIR level in this Godot repository, including adding it to the campaign catalog.
---

# Create a built-in UNFAIR level

Use this workflow for new levels authored as trusted scenes in the existing Godot project. It does not define a downloadable package format or permit executing level data as code.

## Before editing

1. Read `AGENTS.md`, `README.md`, `docs/architecture.md`, `docs/game-design.md`, and `docs/level-authoring-agent-guide.md`.
2. Read the assigned task and any documents it references. If no approved level brief exists, document design questions instead of inventing core mechanics.
3. Inspect the current player, exit, intro, interaction HUD, Inspector, and relevant shared entities. Follow their actual scene and script interfaces.
4. Check `data/campaign.json` for stable IDs, order values, enabled levels, and the current final-level policy.

## Implement the level

1. Keep the level root, its geometry, and level-specific coordinator separate. Reuse `scenes/player/player.tscn`; do not put room layout or campaign sequencing in the player controller.
2. Put geometry and collision in the level's own geometry scene. Compose reusable shared entities as child scenes where practical.
3. Use the existing `LevelIntro`, `InteractionHud`, `ExitDoor`, `ExitBoundary`, and `ObjectInspector` only when the brief needs them. Wire completion from the separate `ExitBoundary` to `CampaignManager.complete_current_level_for_scene(scene_file_path)`.
4. Add `gameplay_level` to the root scene in its `_ready()` so the pause menu is available. Preserve level-local reset behavior and keep Inspector properties explicitly allow-listed.
5. Add one unique, permanent `level_id` to `data/campaign.json`, along with title, scene path, `enabled`, unique numeric `order`, and role. New levels are enabled by default only when the task requests inclusion in the current build. Disabling a level must not delete its identity or progress record.
6. Only mark a level `final` and set `campaign_complete` to `true` when the approved design names it as the campaign finale. The current four-level build has no final level.
7. For external assets, use only assets covered by the task, record source/license/attribution in `docs/assets.md`, and avoid downloading executable scripts.

## Review and report

- Check scene paths, resource references, unique IDs/orders, catalog state, and consistency with the assigned brief.
- Update the relevant task and implementation notes. Distinguish static checks, Godot import/startup, and a manual playthrough; do not claim a behavior was tested unless it was observed.
- Keep unrelated level scenes and user changes intact. Do not add a generic editor, mod loader, API, or arbitrary script execution as part of a level task.

See `docs/tasks/level-task-template.md` for the level brief and `docs/level-authoring-agent-guide.md` for the project contracts and current limitations.
