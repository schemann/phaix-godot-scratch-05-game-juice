# Game Juice from Scratch

Project files for tutorial 05 of the Godot From Scratch series by Phaix on YouTube (https://www.youtube.com/@Phaix).

Game juice from scratch in Godot 4: hit flash, knockback, reaction and death, hit stop, camera kick, squash and stretch, sword trail, sparks and sound, all in one script that listens to two signals.

## Steps

Every step of the video is its own folder in `steps/`, the exact state at the end of that
part. Open the project in Godot 4.8, then open `steps/<step>/main.tscn` and press F6 to run
that step. The project's main scene is the final step.

| Folder | Part of the video |
|---|---|
| `steps/step_00_start` | Starting point (the project the video starts from) |
| `steps/step_01_hit_flash` | Step 1 - Hit flash |
| `steps/step_02_knockback` | Step 2 - Knockback |
| `steps/step_03_reaction_and_death` | Step 3 - Reaction and death |
| `steps/step_04_hit_stop` | Step 4 - Hit stop |
| `steps/step_05_camera_kick` | Step 5 - Camera kick |
| `steps/step_06_squash_and_stretch` | Step 6 - Squash and stretch |
| `steps/step_07_sword_trail` | Step 7 - Sword trail |
| `steps/step_08_sparks` | Step 8 - Sparks |
| `steps/step_09_sound` | Step 9 - Sound |

## Controls

- WASD or the arrow keys walk.
- Space swings; hold it to keep swinging.
- J turns all effects off and on. There is no mouse or gamepad input.

## Tests

```sh
godot --headless --path . -s res://tests/run_tests.gd
```

## Support

Support the channel: https://ko-fi.com/phaix or https://github.com/sponsors/schemann

## License

Code and scenes: MIT (see LICENSE).
The sounds: RPG Audio (https://kenney.nl/assets/rpg-audio) and Impact Sounds (https://kenney.nl/assets/impact-sounds) by Kenney (www.kenney.nl), CC0, see sounds/CREDITS.md.
