# Game art pipeline

Turns the sculpts of `../concept_art` into game assets: low-poly meshes, painted textures, rigs, keyframed moves, movesets and stage geometry. Python (see `../concept_art/README.md`) plus `BLENDER` (5.3, decimating and unwrapping) and, for contact sheets, `GODOT`. Run from this folder.

```sh
mkdir -p mesh out glb
python bodies.py gorilla              # neutral-pose sculpt with one part per bone
python bake.py gorilla 14000 1024     # low-poly, 1024 px albedo and normal, skin weights
python sheet.py gorilla out/g.png 8   # every move's key frames with its hitboxes on top
python export.py gorilla              # writes fighters/roster/gorilla/ (model, moveset, stats)

for part in deck plat tree boa; do python stage_amazon.py sculpt $part; done
python stage_amazon.py build && python stage_amazon.py boa && python stage_amazon.py export

(cd ../concept_art && python stages.py arctic)       # sculpts the scenery of the approved picture
python stage_sculpts.py g_ar_deck g_ar_plug          # the ground that fighters stand on
./ship_stages.sh arctic                              # writes stages/arctic/ (art, .tscn, .tres); no name: all but the Amazon
```

- `<fighter>_moves.py`: every clip's poses plus the move data (frames, hitboxes, knockback). Frame `f` of a move is frame `f` of its clip, so the pose and the hitbox are written side by side.
- `rig.py`: poses, two-bone IK, looping. `glbout.py`: static and skinned meshes to GLB. `cast.py` holds each fighter's stats, name, colour, CPU profile and `power` (scales the damage of all its moves).
- `moods.py`: what each fighter does while it waits (`fidget`) and how it shows off (`flourish`); see [docs/reactions.md](../../docs/reactions.md).
- `dances.py`: how each fighter celebrates on the results screen (`dance`): eight beats of 28 frames, on the beat of the victory music.
- `clips.py [name...]` puts changed clips of `moods.py` and `dances.py` into the models in the game, without sculpting and baking them again.
- `visuals.py` lists what a move shows besides the fighter (props, effects, another body), with a path for every frame. `props.py frisbee pat drop toaster pot stream venom shed fish nut bone vine` makes the props. `mog_moves.py`, `driveby_moves.py` and `joey_moves.py` are the clips of bodies that only one move shows.
- `scenes.py` reads a concept scene as data (what stands where, haze, lights, sky), so the stage in the game is the picture that was approved. `stage_specs.py` adds what the picture can't say: ledges, platforms, moving pieces, blast zone, camera, hazard, light levels. `stage_build.py` bakes light and haze into the scenery's vertex colours, textures the ground and writes the scene. `ship_stages.sh scene arctic` rewrites only the scene, which takes a second.
- Those stages' `.tscn` and `.tres` files are generated too: change `stage_specs.py`, not the scenes.
- Each stage instances `stages/<name>/ambience/ambience.tscn` for hand-authored scenic detail and looping wildlife. Edit those subscenes directly; the exporter leaves them in place. Keep their nodes visual-only and separate from hazards and platform collision.
- Running `export.py` overwrites the `.tres` files, so balance changes belong in `cast.py` and `<fighter>_moves.py`. Afterwards run `ai_ladder.gd -- --balance` (see `docs/fighter-stats.md`).
