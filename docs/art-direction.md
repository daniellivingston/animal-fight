# Art direction

**Status: built.** All twelve fighters, the four guests and nine stages are in the game. The images are in [`concepts/`](../concepts), which Godot ignores.

## Decisions

| Question | Decision |
|---|---|
| Style | Hand-painted and chunky: bold carved shapes, visible brushwork, flat painted planes |
| Anatomy | Heroic caricature: real anatomy, each species' weapon oversized |
| Posture | True to species. Quadrupeds stay on four legs, birds fly, and they rear, pounce or grapple to attack |
| Tone | Fierce with a wink. No blood |
| Identity | Individuals, told apart by natural marks only. No clothes or props |
| Scale | Compressed: the tallest concept pose is about 2.2x the shortest |
| Stages | One bold two-colour key and time of day each; low-contrast backgrounds so fighters stand out |
| Hazards | 1.5-2 s warning, a real effect, a menu switch to turn them off. Deterministic, for rollback |
| Old roster | Retired. Cat, Bear, Horse, Bull and the Meadow live on as test fixtures |
| Build order | Gorilla, tiger and the Amazon finished and playable first; the rest follow that recipe |

## Cast

The animals are called what they are, with no nicknames: only the guests have names of their own.

Heights are of the concept pose, in Smash units (10 = 1 m). In-game stats: [fighter-stats.md](fighter-stats.md#the-roster).

| Fighter | Role | Weight | Height | Mark |
|---|---|---|---|---|
| Silverback gorilla | Grappler | 118 | 19.5 | Scarred, cocked brow |
| Tiger | Rushdown | 100 | 14 | Scar through the cheek stripes |
| Chimpanzee | Trickster | 82 | 17.5 (arm raised) | Torn ear |
| Puma | Hit and run | 87 | 13 | Claw rake on the shoulder |
| Grizzly bear | Bruiser | 122 | 23 (reared) | Claw scars down both shoulders |
| Golden eagle | Flyer | 74 | 21 (wings raised) | Missing flight feather |
| Saltwater crocodile | Trapper | 110 | 11.5 | Gap where a tooth was knocked out |
| Black rhino | Super-heavy | 127 | 18.5 | Snapped second horn, oxpecker |
| Red kangaroo | Boxer | 96 | 22 | Notched ear, chest scar |
| King cobra | Zoner | 80 | 17 | One band broken on top |
| Wolverine | Berserker | 79 | 10.5 | Blond mask and blaze |
| Cassowary | Kicker | 92 | 21 | Chipped casque |

### Guests

Friends of the house, drawn from life and cuter than the rest: rounder, bigger heads and eyes, no scars. They keep their own names and have no stages of their own.

| Fighter | Who | Role | Weight | Height | Never without |
|---|---|---|---|---|---|
| Sammy | Aussiedoodle, blue merle | Keeps you at bark's length | 92 | 13.4 | The tip of the tongue |
| Toast | Black cat on a hovering slice of buttered toast | Fights from afar, unwillingly | 88 | 14 | That face. It never changes, not even in a toaster. |
| Gnocci | Tuxedo cat with a moustache and a monocle | Waits, sips, punishes | 86 | 15.4 | Black coffee. The mug stays level through every somersault. |
| HussHussHuss | Cream-white rat | Two numbers, one joke | 80 | 11.8 | A 6 in the right hand and a 7 in the left |

- **6 stays 6.** A fighter who turns around is rotated, not mirrored, and the numerals always face the camera, so they read from both sides.
- **Black fur on dark stages.** Toast and Gnocci have a stronger rim light than the others.
- **The mog.** For half a second Gnocci is a different sculpture, and the world goes black and white out of respect. It is a cat with a jaw, not anybody in particular. His dash attack has a third one, in passing: brows down, lips out, a paw framing the chin. The world keeps its colours for that.

## Stages

| Stage | Colour key | Layout | Hazard |
|---|---|---|---|
| Amazon canopy | Teal, gold; dawn | 16 m log, two vine rafts and a low root shelf under the left perch | The boa strikes and swings the right raft out, then toward the left raft |
| Serengeti kopje | Orange, plum; dusk | 17 m of flat rock, a low side ledge and two stepped acacia branches | Two packs of wildebeest stampede along the deck with a gap between them |
| Arctic ice shelf | Violet, mint; polar night | Slick 18 m slab with two grippy snow strips and a floe dock on either side | The middle sinks, then rises as a perch; on alternate visits, wind sweeps the shelf |
| Himalayan ridge | Cobalt, rose; sunrise | 11 m ridge with a raised east shoulder and two outboard cornices | A cornice can be claimed before it crumbles into a temporary inboard step |
| Outback gorge | Ochre, turquoise; noon | Two cliffs, a 4 m gap, a log above it and a sandstone shelf below the west rim | Flash flood in the gap carries the log sideways |
| Yellowstone geysers | Sulphur, sky blue; morning | 16 m terrace with a stepped mineral bowl below the crown platform | Geyser launches fighters, then a harmless updraft lets them ride above the crown |
| Flooded Angkor | Jade, moonlight; midnight | 15 m causeway, broken lintel with a high west piece and low east piece | Pavers sink; a counterweight step can rise over the dry side |
| Tokyo rooftops | Magenta, cyan; rain | 11 m centre roof, low ramen roof and raised penthouse across 3 m gaps; crane beam docks beside both alley rims | Neon sign arcs across a scaffold |
| Fenway Bark | Wall green, brick; a summer afternoon | 17 m infield on top of the park; a hot dog low on the left and a lobster roll higher on the right drift on balloons, a bat hangs between them | The wall wakes up and spits a giant baseball that bounces across. Any attack bats it back |

The numbers behind the hazards are in [physics.md](physics.md#stage-hazards).

Angkor's stone faces and the Himalayan prayer flags are scenery only: never platforms, targets or breakable.

Fenway Bark is the silly one, after Fenway Park in Boston. True: the wall with its scoreboard and ladder, the seats on top, the pole in right field, the one red seat in the bleachers, the brick front from 1912, and the ducklings from the Public Garden. Every sign is a joke of ours; there are no real logos or team names. It has more words and brighter toys than the other stages, so the wall and the stands behind the fighters stay hazy.

The stages' small wildlife and moving scenery follow the same rule. These details live in separate `ambience` scenes. Their loops are independent of the fight and still play when stage hazards are off.

## How it's built

- **Hurtboxes.** Long animals lie down: `FighterStats.body_length` turns the capsule sideways.
- **Fighters.** 14,000 triangles, one 1024 px albedo and normal map with the brushwork baked in, lit by the stage's sun and backlight.
- **Scenery.** The concept scenes are read as data and rebuilt, so a stage in the game is its approved picture. Light and haze are baked into vertex colours, and everything behind the fight is one merged, unshaded mesh. Only the ground, platforms and fighters are lit in the game.
- **Cost.** 90,000-210,000 triangles in 25-35 draw calls, shadow pass included, and about 200 MB of video memory. No real phone has been measured.
- **Camera.** Comes in to 15 m (it was 19).
- **Hazards.** `StageHazard` is simulation state: saved, loaded and replayed with the rest of `FightSimulation`. Online, the host's stage and hazard switch count for both.
- **Colours.** The painted shaders put out sRGB on the Compatibility renderer. Every platform uses it, so all of them show the same picture.

`tools/game_art/` turns sculpts into game assets. See its README.

## Regenerating the concepts

`tools/concept_art/` holds the generators: each animal and stage is a Python script of blended shapes (`sculpt.py`), painted per vertex and rendered in Blender. See its README.
