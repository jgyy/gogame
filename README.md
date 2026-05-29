# Gogame — Xianxia Realm

A 3D xianxia (cultivation fantasy) realm built in **Godot 4.6**. A hand-placed
floating-island scene featuring a tiered pagoda, a ring of meditation pillars,
a glowing spirit pool, and drifting satellite islands wrapped in mist and bloom.

## Requirements

- [Godot Engine 4.6+](https://godotengine.org/download) (Forward+ renderer)

## Running

1. Open Godot and import `project.godot`, **or** from this directory:
   ```bash
   godot --editor .      # open in the editor
   godot .               # run the main scene directly
   ```
2. Press **F5** in the editor to play.

### Controls (fly camera)

| Input | Action |
| --- | --- |
| Right mouse (hold) | Look around |
| `W` `A` `S` `D` | Move |
| `Q` / `E` | Move down / up |
| `Shift` | Sprint |
| `Esc` | Release mouse |

## Project layout

```
project.godot              Project config (main scene = scenes/world.tscn)
scenes/world.tscn          Stage: sky, fog, glow, sun, camera, realm builder
scripts/world.gd           Hand-placed props at fixed coordinates
scripts/free_look_camera.gd  WASD fly-through camera
```

The world geometry is authored in `scripts/world.gd` using Godot primitive
meshes at explicit coordinates — "hand-placed," but expressed in code so it
diffs cleanly and is easy to tweak. Adjust the layout in `_build_realm()`.
