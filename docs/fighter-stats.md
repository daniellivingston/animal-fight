# Fighter stats

Each character is a `FighterData` resource (`fighters/roster/<name>/<name>.tres`) with three parts: a model scene, `FighterStats` (attributes) and a `Moveset` (attacks).
Stats use *Super Smash Bros. Ultimate* units (see [physics.md](physics.md#units-and-timing)), so you can compare them with [ultimateframedata.com/stats](https://ultimateframedata.com/stats) and copy values from it.

`FighterStats` defaults to **Mario's Ultimate values**. Godot only saves values that differ from the defaults, so a `.tres` file lists what makes that character different from Mario.
Changing a default in `fighter_stats.gd` therefore changes every character that relies on it.

## Attributes

Ranges are the extremes across Ultimate's cast (holder in brackets), from ultimateframedata.

| Stat | What it does | Ultimate range | Cat (test fighter) | Bear (test fighter) |
|---|---|---|---|---|
| `weight` | Knockback resistance (`200/(w+100)` in the formula). | 62 (Pichu) – 135 (Bowser) | 98 | 130 |
| `height`, `radius` | Hurtbox and collision capsule (units). Bigger is easier to hit. | — | 15 × 4 | 20 × 6.2 |
| `body_length` | Length of a long body, nose to rump (units). Above 0 the hurtbox lies down along it, `height` tall. | — | 0 | 0 |
| `crouch_height_ratio` | Hurtbox height while crouching. | — | 0.6 | 0.6 |
| `walk_speed` | Max walk speed at full tilt. | 0.62 (Incineroar) – 1.575 (Marth) | 1.155 | 1.0 |
| `walk_acceleration` | How fast walking reaches its target speed. | — | 0.15 | 0.12 |
| `initial_dash_speed` | Speed on the first dash frame. | 1.45 (Steve) – 2.45 (Mythra) | 1.936 | 2.1 |
| `dash_frames` | Initial dash length; shorter means snappier dash dances. | 7 (Sheik) – 16 (Robin) | 10 | 14 |
| `run_speed` | Max run speed. | 1.18 (Incineroar) – 3.85 (Sonic) | 1.76 | 1.85 |
| `run_acceleration` | Dash speed → run speed per frame. | — | 0.1 | 0.09 |
| `run_turn_frames` | Run turnaround length. | — | 14 | 18 |
| `traction` | Ground deceleration; low traction slides further. | 0.076 – 0.138 (Sonic) | 0.102 | 0.11 |
| `jumpsquat_frames` | Frames before leaving the ground. | 3 for everyone | 3 | 3 |
| `full_hop_height` | Full hop peak (units). | 16.5 (Steve) – 50.51 (Falco) | 36.33 | 33 |
| `short_hop_height` | Short hop peak. | 10 (Steve) – 22.11 (Greninja) | 17.54 | 15.7 |
| `air_jump_height` | Each mid-air jump. | 19.79 (Jigglypuff) – 57.35 (Mewtwo) | 36.33 | 33 |
| `jump_count` | Total jumps including the ground jump. | 2 (most) – 6 (Jigglypuff) | 2 | 2 |
| `jump_momentum`, `jump_initial_x`, `jump_max_x` | Horizontal speed when leaving the ground: ground speed kept, stick boost, cap. | — | 0.85 / 0.35 / 1.5 | 0.85 / 0.3 / 1.4 |
| `air_jump_x` | Air jump horizontal speed (× air speed × stick). | — | 1.0 | 1.0 |
| `air_speed` | Max horizontal air speed. | 0.735 (Dedede) – 1.344 (Yoshi) | 1.208 | 1.1 |
| `air_acceleration_base` / `_additional` | Air accel = base + additional × tilt. | max 0.03 (Snake) – 0.13 (Jigglypuff) | 0.01 / 0.07 | 0.01 / 0.045 |
| `air_friction` | Air deceleration without input. | 0.00375 – 0.05 (Mega Man) | 0.015 | 0.0075 |
| `gravity` | Downward acceleration; high gravity means short, snappy jumps. | 0.053 (Jigglypuff) – 0.23 (Fox) | 0.087 | 0.11 |
| `fall_speed` | Terminal velocity; fast fallers escape juggles but die earlier to vertical hits and combos. | 0.98 (Jigglypuff) – 2.1 (Fox) | 1.5 | 1.75 |
| `fast_fall_multiplier` | Fast fall speed = fall speed × this. | 1.6 for everyone | 1.6 | 1.6 |
| `hard_landing_frames` / `soft_landing_frames` | Landing lag after a normal / light landing. | 4–6 / 2 | 4 / 2 | 6 / 2 |
| `shield_radius` | Bubble size at full HP (units). Bigger characters need a bigger shield. | — | 10 | 13.5 |
| `spot_dodge_*`, `*_roll_*`, `air_dodge_*` | Intangible window (first, last frame) and total frames. | per character | Mario's | Bowser-like |
| `roll_distance`, `air_dodge_speed` | Roll distance (units) and directional air dodge speed. | — | 28 / 2.6 | 32 / 2.3 |
| `ledge_*` | Ledge getup / roll / jump: intangible-until frame and total frames. | mostly universal | 33/34, 25/45, 12/14 | 33/34, 24/45, 12/14 |

Ultimate stats with no ultimateframedata figure (walk/run acceleration, jump momentum, run turnaround) are reasonable starting values. Tune them in playtests.

## The roster

`tools/game_art/cast.py` holds every fighter's stats and `<fighter>_moves.py` their moves. `export.py` writes the `.tres` files, so change balance there and export again.

| Fighter | Name | Style | Weight | Height × radius | Run | Gravity / fall | Jumps (full hop) | Power |
|---|---|---|---|---|---|---|---|---|
| Gorilla | Silver Lining | Grappler | 118 | 19.5 × 7.5 | 1.75 | 0.1 / 1.65 | 2 (34) | 0.98 |
| Tiger | Symmetry | Rushdown | 100 | 14 × 6.5, 23 long | 2.35 | 0.11 / 1.75 | 2 (35) | 1 |
| Puma | Hush | Hit and run | 87 | 12.4 × 5.5, 20 long | 2.6 | 0.105 / 1.7 | 2 (40) | 1.18 |
| Black rhino | Moot Point | Super-heavy | 127 | 17.6 × 8.5, 27 long | 2.05 | 0.112 / 1.85 | 2 (30) | 0.81 |
| Saltwater crocodile | Snap Judgment | Trapper | 110 | 10.6 × 6.5, 25 long | 1.85 | 0.1 / 1.65 | 2 (30.5) | 1.03 |
| Wolverine | Short Fuse | Berserker | 79 | 10.6 × 5, 17 long | 2.2 | 0.115 / 1.8 | 2 (34) | 1.04 |
| Grizzly bear | Overbear | Bruiser | 122 | 17.4 × 8, 23 long | 1.85 | 0.103 / 1.72 | 2 (32) | 0.9 |
| Chimpanzee | Shenanigan | Trickster | 82 | 14.2 × 5.2 | 2.05 | 0.1 / 1.62 | 2 (37) | 1.07 |
| Red kangaroo | Jab Hopkins | Boxer | 96 | 20.5 × 6 | 2.15 | 0.105 / 1.68 | 2 (42) | 1.08 |
| Cassowary | Kick Drum | Kicker | 92 | 18.4 × 5.6 | 2.42 | 0.108 / 1.72 | 2 (36) | 1.04 |
| Golden eagle | Talon Show | Flyer | 74 | 13.6 × 5, 13 long | 1.95 | 0.072 / 1.28 | 6 (33) | 1.1 |
| King cobra | Hoodwink | Zoner | 80 | 14.4 × 4.6 | 1.65 | 0.088 / 1.48 | 2 (34) | 1.14 |
| Aussiedoodle | Sammy | Keep-away | 92 | 13.4 × 6.2, 19 long | 2.15 | 0.1 / 1.62 | 2 (36) | 1.15 |
| Cat on buttered toast | Toast | Reluctant zoner | 88 | 14 × 5.8 | 1.75 | 0.088 / 1.5 | 2 (33) | 1.2 |
| Cat with a monocle | Gnocci | Counterpuncher | 86 | 15.4 × 5.4 | 2.05 | 0.095 / 1.58 | 2 (36) | 1.18 |
| Rat with two numbers | HussHussHuss | Rushdown | 80 | 11.8 × 5.2 | 2.1 | 0.1 / 1.62 | 2 (35) | 1.06 |

**Long bodies lie down.** With a `body_length`, `height` is measured at the back, so a tiger ducks under some attacks but is a big target from the side.
**Power** multiplies the damage of every move, and with it the knockback. It's the first dial to turn when a fighter wins too much.
**Specials.** The twelve have all four, listed with what they're made of in [physics.md](physics.md#special-moves). The guests have a neutral and an up special; Toast and Gnocci shoot with their jab.

### Balance

`ai_ladder.gd -- --balance` plays every fighter against every other one, level 9 CPUs on both sides, on all eight stages with hazards on. The last run (240 matches, 30 per fighter) put everyone between 30% and 63% wins, with 5 self-destructs in 1,141 falls. One fighter's figure is uncertain by about ±9 points. That's also how far luck alone would spread sixteen equal fighters. A Bradley-Terry fit over the last 708 fights, which allows for the power each fighter had at the time, puts everyone between 44% (HussHussHuss) and 54% (gorilla), ±6. One percent more power is worth about two points.

| Kangaroo | Gorilla | Gnocci | Cassowary | Toast | Croc | Rhino | Puma |
|---|---|---|---|---|---|---|---|
| 63% | 63% | 60% | 57% | 57% | 53% | 53% | 53% |

| Grizzly | Cobra | Eagle | Tiger | Wolverine | Sammy | Chimp | HussHussHuss |
|---|---|---|---|---|---|---|---|
| 47% | 47% | 47% | 43% | 43% | 43% | 40% | 30% |

This says how the fighters do in the hands of these CPUs. People will find other strengths, so treat it as a starting point for playtests.

## The bars in the menus

The select screen and the field guide show five bars, computed by `FighterRating` from stats and moves (never typed in by hand, so they follow every change). Each compares an animal with the rest of the roster: empty is the lowest value, full the highest.

| Bar | Measured by |
| --- | --- |
| Power | Knockback of the 13 normal attacks on an opponent of weight 98 at 100 %, on average |
| Speed | Half run speed, half how early the normal attacks hit |
| Weight | Weight |
| Reach | How far jab, forward and down tilt, forward smash, forward air and neutral special hit beyond the animal's own body, on average. Projectiles count up to 45 units |
| Air | Half air speed, half the height of all jumps together |

## Test fighters

`tests/fixtures/` holds Cat (every stat is Mario's), Bear, Horse and Bull, plus the plain Meadow stage. They were the first characters. Now only the tests use them: the physics tests compare against exact numbers, which mustn't move when the real fighters are tuned. They aren't exported.

## Moves

Each `MoveData` follows ultimateframedata conventions:

- `total_frames`: the move's length; the fighter acts again on `total_frames + 1`.
- `hitboxes`: `HitboxData` spheres with `start_frame`/`end_frame`, `offset` (units from the feet; +x is forward), `radius`, `damage`, `angle` (361 = Sakurai), `base_knockback`, `knockback_growth`, optional `set_knockback`, `reverse` (send backward), `hitlag_multiplier`, `sdi_multiplier`, `shield_damage` and `shieldstun_multiplier`.
- `anti_air_only`: marks a grounded attack that is meant to miss standing opponents. No move uses it yet.
- **Aerials**: `landing_lag`, `autocancel_before` and `autocancel_after`.
- **Smash attacks**: `charge_frame`.
- **Movement**: `motion_start`/`motion_end`, `motion_velocity`, `motion_steer` and `gravity_during_motion`.
- **Recovery**: `ends_in_helpless`, `ledge_grab_frame` and `reverse_frame` (B-reverse).
- **Grabs** (`grab`, `dash_grab`): hitboxes with `grab` on; only their timing and shape matter.
- **Pummel and throws**: one hitbox each. `start_frame` is when it hits or releases, `reverse` makes a back throw, and the shape is unused.

Dash grab motion is our own (about 1.3 units/frame until the grab comes out).

Grounded attacks have to work against every body in the roster, from the crocodile (10.6 high) to the kangaroo (20.5).
An overhead hitbox alone passes over the low ones, so up tilts and up smashes also have a low hitbox in front of the body.
The move-reach test fires every grounded attack from every fighter at every other one standing at resting distance (hurtboxes touching), and fails if one misses without being flagged `anti_air_only`. Specials are exempt.

## Adding a character

1. Sculpt it, bake it and write its moves as described in [tools/game_art](../tools/game_art/README.md), and add it to `cast.py`. `export.py` writes the whole folder `fighters/roster/<name>/`: model, textures, moveset and `<name>.tres`.
   Without that pipeline, make the folder by hand: a model scene with a `%Pivot` node (origin at the feet, nose toward +X), a `Moveset` and a `FighterData`. `FighterModel` poses simple meshes; `KeyframedFighterModel` plays one clip per state and move, where frame `f` of a move shows frame `f` of its clip.
2. Add the `.tres` to `Match.roster` in `match/match.tscn`. It then shows up in the pause menu.
3. Run the tests. They find every `<name>/<name>.tres` in the roster folder. For each one they check that it's listed in `match.tscn`, that its model has a clip for every state and move, and that its jump heights, speeds and fall speeds match its stats. The move-reach test then checks its grounded attacks against the whole roster, and the whole roster's against it.
4. Play the balance run (above).
