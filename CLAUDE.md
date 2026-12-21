# Udder Fury

Godot 4.8 (GL Compatibility) project. This repo is `udder-fury/` inside the workspace
folder `../` — read `../CLAUDE.md` first: it says where tools, screenshots, source files, docs
and deleted files go (never in this repo), plus the Godot and git rules for this machine.

- Design: `../DOCS/GAME-DESIGN.md`. Tasks: `../TO-DO.md`.
- Folders: `assets/` (sprites/<category>/, audio/sfx|music, data, fonts, shaders, themes),
  `autoload/`, `scenes/` (screens, levels, entities, ui, effects; each scene's script beside it),
  `scripts/` (systems, components, defs), `tests/`. Folder and file names are lowercase
  snake_case: rename incoming art (no capitals, hyphens or spaces).
- Art planned but not used yet: `assets/sprites/incoming/<category>/`.

## Conventions

- **Scenes, not code-built UI.** Anything on screen is an authored `.tscn`. Code instantiates
  scenes and fills them in, never builds node trees (`Label.new()`...) or sets layout. UI uses
  anchors + Containers; its look comes from a theme, not overrides set in code. Nodes code
  touches get `%UniqueName`s. One scene per kind of thing, configured by data.
- **Text.** Every player-visible string is a key in `assets/data/localization/strings.csv`
  (`keys,en`). Labels in scenes hold keys; code uses `tr("KEY")`. Run `--headless --import`
  after editing the CSV or the game shows raw keys.
- **Sound.** Code plays sounds by id from `assets/data/audio/sfx.json` / `music.json`, never by
  file path. A new effect gets a row (empty path until it has a sound).
- **Data.** Tunable numbers live in data (`assets/data/`, `.tres`, or `@export`s), not
  hard-coded in logic.
- **Tests** are scenes in `tests/` that `assert` and print `... PASSED`. Screenshot harnesses
  save through `Shots.save(img, name)` (`tests/shots.gd`) to `../TOOLS/SHOTS/`.

## Snappiness & Polish

The game feels instant: screen changes are straight cuts, input never waits on an animation,
buttons fire on press, no artificial delays without a gameplay reason (list any that stay, with
why), preload screens and warm up shaders / effects before first use, pool short-lived nodes,
frame budget 16.6 ms. The `polish-pass` skill audits and enforces this.
