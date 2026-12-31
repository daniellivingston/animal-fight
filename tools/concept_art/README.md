# Concept art generators

Python (numpy, scipy, scikit-image, opencv-python-headless, pillow) and Blender 5.3. Run from this folder, with `BLENDER` set to the Blender binary (default: `blender` on the path).

```sh
mkdir -p mesh out
python cats.py tiger          # sculpt one animal into mesh/ (also gorilla.py, beasts.py, birds.py)
python final.py portrait tiger
python amazon.py af           # a: build the stage's assets, f: render the full frame
python stages.py arctic hi    # needs the animals that appear in it; angkor also needs amazon.py a
python guests.py toast        # the guest fighters: sammy, sammy_bark, toast, gnocci, mog, huss
python guest_scenes.py mog    # their pictures: portrait <name>, lineup, bark, butter, six, mog
python portraits.py render tiger  # the menus' close-up of its head; "ship ../.." puts heads and portraits into the game
```

```sh
python logo.py                # the logo: grows fur, feathers and bristles into the lettering of logo_source.png
python title.py render        # the tiger and the eagle of the title screen
python title.py ship ../..    # puts all of it into the game
```

```sh
python effects.py render star ring   # tiles for the fight's effects: puffs, planks, balloons, everyone's trinket
python effects.py ship ../..         # packs them into match/effects/effect_atlas.webp and prints EffectSprites.TILES
python effects.py crate ../..        # the large crate that new teammates come in (ui/journey/art/)
```

- `logo.py` prints where each part of the logo is; `ui/title/title_screen.gd` has the same numbers in `_PARTS`.
- `sculpt.py`: signed-distance sculpting, brush-dab painting. `kit.py`: foliage, mountains, haze, skies, compositing.
- `render.py` runs inside Blender. `paintfx.py` is the painterly filter.
- `ballpark.py`: the props, stands, crowd and skyline of Fenway Bark (`stages.py fenway`).
- Stage frames use the game's camera (30° FOV, 5° pitch, 19 m) and platform sizes in meters. `final.py` holds every fighter's in-game height.
