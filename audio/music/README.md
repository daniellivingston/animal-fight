# Music

Drop the files in here under these names, as `.ogg` or `.mp3`. The game finds them by name; until then it's quiet.

| File | Heard | Loops |
| --- | --- | --- |
| `menu` | title, main menu and select screen | yes |
| `fight_a`, `fight_b` | fights and training, taking turns | yes |
| `victory` | when the results appear | no, a few seconds |

Then import once (`Godot --headless --path . --import`), commit the files with their `.import` files, and note
here where each comes from and its licence (`../SOURCES.md` is written by a script).
