<p align="right"><a href="README.md">Русский</a> | <strong>English</strong></p>

# UNFAIR — prototype and documentation

![LEVEL IV — COMPETITION: the boss, open exit, and HUD](docs/images/level-iv-competition.png)

UNFAIR is a single-player first-person game set inside a simulation whose rules can be broken. It presents chambers and puzzles, while letting players discover which actions the simulation accepts. The project currently contains the reusable Task 0 prototype and four level scenes: a rigged die, a mass puzzle with a shared object inspector, a parkour course with editable physics, and a staged boss encounter with an optional training room.

## Contents

- [Run the project](#run-the-project)
- [Campaign and level selection](#campaign-and-level-selection)
- [Levels and controls](#levels-and-controls)
- [Project documentation](#project-documentation)
- [Adding built-in levels](#adding-built-in-levels)
- [Task 0 prototype](#task-0-prototype)
- [License](#license)

## Run the project

The project targets Godot **4.8 stable**. In the Project Manager, choose **Import** and select this folder's `project.godot`. Press **F5** to open the main menu. To run a level or the Task 0 test room directly, open its `.tscn` file in the editor and choose **Run Current Scene (F6)**.

## Campaign and level selection

The built-in campaign is configured in [`data/campaign.json`](data/campaign.json). Set a level's `enabled` field to `true` or `false` to include it in a build, and change its numeric `order` to reorder the campaign. Keep each `level_id` stable when renaming or moving its scene. Disabled levels are skipped during transitions and omitted from the menu; enabled but locked levels appear as locked cards.

Progress is stored as readable JSON at `user://profile.json`. It records unlocked and completed level IDs and the current level. The file can be edited to unlock levels. Starting a new game resets progress after confirmation. Inspector property overrides are not persisted yet.

The current campaign build has four enabled levels and is marked incomplete. Level V and a finale have not been designed. Completing the last enabled level returns to the menu with an incomplete-campaign message. Do not set `campaign_complete` to `true` until an approved active level has the `final` role.

## Levels and controls

- **LEVEL I — УДАЧА (LUCK):** press `E` to roll the die; the hidden shortcut is the `6` key.
- **LEVEL II — ТРЕБОВАНИЯ (REQUIREMENTS):** `E` picks up/drops the cube or interacts with the door; `R` rotates a held cube; `F1` opens the Inspector; `F2` resets the room.
- **LEVEL III — КОМПЕТЕНЦИЯ (COMPETENCE):** `WASD`, mouse, and `Space` move the player; `F1` opens the Inspector; `E` interacts with the door; `F2` resets the room.
- **LEVEL IV — КОНКУРЕНЦИЯ (COMPETITION):** `WASD` and mouse move/look; `F` punches the training dummy; `F1` opens the Inspector. The exit is open, and training is optional.

In general, `WASD` moves, the mouse looks around, and `Space` jumps. During a level, `Esc` opens or closes the pause menu. The cursor is released in menus and captured again when resuming.

## Project documentation

The design, architecture, roadmap, level briefs, and implementation notes are currently maintained in Russian:

- [Game design: vision and first five levels](docs/game-design.md)
- [Architecture](docs/architecture.md)
- [Roadmap](docs/roadmap.md)
- [Level authoring guide](docs/level-authoring-agent-guide.md)
- [Conceptual level/package format](docs/level-authoring.md) — not a runtime loader contract
- [Campaign and menu implementation notes](docs/tasks/campaign-menu-implementation-notes.md)
- [Task index and implementation status](docs/tasks/README.md)
- [Asset registry](docs/assets.md)
- [Decisions and open questions](docs/decisions.md)
- [Changelog](CHANGELOG.md)
- [MIT License](LICENSE) — license for original project code and materials; third-party assets retain their own licenses.

## Adding built-in levels

New community-authored levels are added to the trusted Godot source project. Start with the [level task template](docs/tasks/level-task-template.md), follow the [level-authoring skill](.agents/skills/create-unfair-level/SKILL.md), and add the scene to `data/campaign.json` with a permanent ID, title, scene path, enabled state, order, and role. External assets require a recorded source and license in the [asset registry](docs/assets.md). Downloaded scripts, user packages, and an online API are not part of the current level-loading system.

## Task 0 prototype

Task 0 provides a reusable first-person player, a simple grid test room, and a location-title intro with a low ambient hum. The room is a movement prototype, not a required layout for future levels. Levels can use corridors and connected rooms with arbitrary shapes. See [Task 0](docs/tasks/task0.md) and its [implementation notes](docs/tasks/task0-implementation-notes.md).

## License

Original UNFAIR code and materials are distributed under the [MIT License](LICENSE), Copyright © 2026 davy1ex. Third-party assets are not relicensed under MIT; their separate terms are listed in the [asset registry](docs/assets.md).
