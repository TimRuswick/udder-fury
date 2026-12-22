# Udder Fury

They abducted the wrong cow.

A low-poly 3D arcade shooter made in Godot 4. You're an angry cow in a stolen UFO, circling a small
Earth, shooting aliens and beaming up your friends before they get experimented on.

This is an early first playable: five waves, three kinds of alien, cow rescues and nine upgrades.
The sounds are placeholders and there is no music yet.

## Play it

You need [Godot 4.8](https://godotengine.org/download) or newer (the standard version, not .NET).

Open the folder in Godot and press F5, or from a terminal:

```bash
godot --path . --headless --import    # once, after cloning
godot --path .
```

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Fly | WASD or arrow keys | Left stick |
| Aim and shoot | Mouse, hold left button | Right stick |
| Dash through danger | Shift | RB |
| Beam up a cow | Hold Space or right button | LT |
| Pick an upgrade | Click, or 1 / 2 / 3 | A |
| Pause | Esc or P | Start |

From wave 2 on, a lab lands with a cow inside. Break the glass before the countdown ends, then hold
the beam over him. Every cow you save sets off Udder Fury and earns an extra upgrade.

## Change it

Speeds, damage, timings and colors are exported and documented, so most tweaks happen in the
inspector.

| Folder | What's in it |
|---|---|
| `scenes/screens/` | The game (`game.tscn` is the main scene) and its menus |
| `scenes/levels/` | `world.tscn`, which runs everything in a fight |
| `scenes/entities/` | Planet, player, enemies, lab, weapons, shots |
| `scenes/ui/` | HUD and reusable UI pieces |
| `assets/data/` | Enemies, weapons, upgrades and waves as `.tres` files, plus all the text |
| `scripts/` | Shared systems, components and data classes |
| `tests/` | Automated tests and screenshot scenes |

The planet turns and the player stays at the top of the world, so anything on or above the ground
is a direction from the planet's center plus a height. `scripts/systems/surface.gd` has the helpers.
[CLAUDE.md](CLAUDE.md) has the rest of the architecture and the coding conventions.

## Test it

Each `tests/test_*.tscn` plays the real game and prints `PASSED` or `FAILED`:

```bash
godot --path . --headless --fixed-fps 60 res://tests/test_run.tscn
```

## Contribute

Issues and pull requests are welcome. For anything big, open an issue first. Before sending a pull
request, run the tests and play a wave or two.

## License

The code, models, icons and sounds are under the [MIT License](LICENSE). These parts are not mine
and keep their own licenses:

- **Lilita One** by Juan Montoreano: [SIL Open Font License 1.1](assets/fonts/lilita_one_ofl.txt)
- **Fira Sans** by The Mozilla Foundation, Telefonica S.A., Carrois Corporate and bBox Type:
  [SIL Open Font License 1.1](assets/fonts/fira_sans_ofl.txt)
- **Godot logo** (`icon.svg`, a stand-in for now) by Andrea Calabró:
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
