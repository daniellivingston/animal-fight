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
```

- `<fighter>_moves.py`: every clip's poses plus the move data (frames, hitboxes, knockback). Frame `f` of a move is frame `f` of its clip, so the pose and the hitbox are written side by side.
- `rig.py`: poses, two-bone IK, looping. `glbout.py`: static and skinned meshes to GLB. `export.py` holds the stats.
- Running `export.py` overwrites the `.tres` files, so balance changes belong in `export.py` and `<fighter>_moves.py`.
