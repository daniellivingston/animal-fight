# Art direction

**Status: concepts approved.** The gorilla, the tiger and the Amazon are in the game; the rest follow the same recipe. The images are in [`concepts/`](../concepts), which Godot ignores.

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
| Old roster | The 12 Quaternius animals and the placeholder Cat and Bear are retired as new fighters land |
| Build order | Gorilla, tiger and the Amazon finished and playable first; the rest follow that recipe |

## Cast

Names and weights are proposals. Heights are of the concept pose, in Smash units (10 = 1 m).

| Fighter | Name | Role | Weight | Height | Mark |
|---|---|---|---|---|---|
| Gorilla | Silver Lining | Grappler | 118 | 19.5 | Scarred, cocked brow |
| Tiger | Symmetry | Rushdown | 100 | 14 | To add: cheek scar |
| Chimpanzee | Shenanigan | Trickster | 82 | 17.5 (arm raised) | Torn ear |
| Puma | Hush | Hit and run | 84 | 13 | Claw rake on the shoulder |
| Grizzly bear | Overbear | Bruiser | 128 | 23 (reared) | To add: visible chest scars |
| Golden eagle | Talon Show | Flyer | 72 | 21 (wings raised) | To add: missing flight feather |
| Saltwater crocodile | Snap Judgment | Trapper | 110 | 11.5 | To add: gap in the teeth |
| Black rhino | Moot Point | Super-heavy | 135 | 18.5 | Snapped second horn, oxpecker |
| Red kangaroo | Jab Hopkins | Boxer | 96 | 22 | Notched ear, chest scar |
| King cobra | Hoodwink | Zoner | 80 | 17 | To add: broken band |
| Wolverine | Short Fuse | Berserker | 78 | 10.5 | Blond mask and blaze |
| Cassowary | Kick Drum | Kicker | 92 | 21 | Chipped casque |

## Stages

| Stage | Colour key | Layout | Hazard |
|---|---|---|---|
| Amazon canopy | Teal, gold; dawn | 16 m log, two hung platforms | Tree boa strikes from a branch |
| Serengeti kopje | Orange, plum; dusk | Dome, low ledge, high acacia crown | Wildebeest stampede |
| Arctic ice shelf | Violet, mint; polar night | 18 m low-traction slab, drifting floes | Gusts, a hole opening in the ice |
| Himalayan ridge | Cobalt, rose; sunrise | 11 m floor, two far, high ledges | Ledges crumble and refreeze |
| Outback gorge | Ochre, turquoise; noon | Two cliffs, 4 m gap, log bridge | Flash flood in the gap |
| Yellowstone geysers | Sulphur, sky blue; morning | Terrace, triangle of platforms | Geyser launches whoever is over it |
| Flooded Angkor | Jade, moonlight; midnight | Causeway, one wide lintel | Paving stones sink |
| Tokyo rooftop | Magenta, cyan; rain | Three rooftops: 11 m centre, a 4 m roof each side, 1 m lower, across 3 m gaps; two scaffolds and a moving beam over the centre | Neon sign arcs across a scaffold |

Angkor's stone faces and the Himalayan prayer flags are scenery only: never platforms, targets or breakable.

## How the first slice does it

- **Hurtboxes.** Long animals lie down: `FighterStats.body_length` turns the capsule sideways. The rhino (about 3.9 m long) and crocodile (3.3 m) should still be shortened by about a fifth.
- **Fighters.** 14,000 triangles, one 1024 px albedo and normal map with the brushwork baked in, lit by the stage's sun and backlight.
- **Scenery.** Light and haze are baked into vertex colours, and the whole forest is a few merged, unshaded meshes. Only the log, platforms and fighters are lit in the game. The Amazon draws about 200,000 triangles in 28 draw calls, shadow pass included. No real phone has been measured.
- **Camera.** Comes in to 15 m (it was 19).
- **Hazards.** `StageHazard` is simulation state: saved, loaded and replayed with the rest of `FightSimulation`. Online, the host's stage and hazard switch count for both.

`tools/game_art/` turns sculpts into game assets. See its README.

## Regenerating the concepts

`tools/concept_art/` holds the generators: each animal and stage is a Python script of blended shapes (`sculpt.py`), painted per vertex and rendered in Blender. See its README.
