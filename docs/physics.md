# Physics and combat

What's ported from *Super Smash Bros. Ultimate*, how it works here, and what isn't ported yet.
The main sources are SmashWiki's [game physics](https://www.ssbwiki.com/Category:Game_physics) pages and [ultimateframedata.com](https://ultimateframedata.com/stats).

## Units and timing

Everything runs in Ultimate's own units, so you can copy community data without converting it:

| Quantity     | Unit           | Godot conversion                         |
|--------------|----------------|------------------------------------------|
| Distance     | unit           | 10 units = 1 m (`Units.PER_METER`)       |
| Speed        | units/frame    | × 60 / 10 → m/s (`Units.velocity_to_godot`) |
| Acceleration | units/frame²   | —                                        |
| Time         | frame (1/60 s) | one physics tick                         |

Physics runs at a fixed 60 Hz (`physics/common/physics_ticks_per_second`), and one tick is one Smash frame.
Physics interpolation is on, so rendering stays smooth at any refresh rate. Call `reset_physics_interpolation()` whenever you teleport something.

The simulation is **frame-exact and ordered**: `FightSimulation.step()` ticks every fighter, then calls `HitResolver.resolve`, then separates overlapping fighters, then checks blast zones. Fighters never run their own physics callbacks.
That keeps hits, trades and hitlag deterministic, and lets online play go back and simulate frames again (see [netcode.md](netcode.md)).

## Movement

Each fighter has three velocities. They're added together each frame and moved with `CharacterBody3D.move_and_slide` on the XY plane:

- `velocity_self`: the fighter's own motion (walking, jumping, gravity, drift).
- `velocity_knockback`: launch velocity, which decays separately (see Knockback).
- `velocity_push`: a one-frame push from overlapping fighters.

| Mechanic | Implementation |
|---|---|
| Walk | Speed follows stick tilt: `walk_speed × tilt`, approached at `walk_acceleration`. |
| Dash | A flick (stick from < 0.3 to ≥ 0.8 within 3 frames) starts a dash at `initial_dash_speed` for `dash_frames`. Flicking back re-dashes (dash dance). |
| Run | After the dash, accelerates to `run_speed` at `run_acceleration`. Releasing skids to a stop with traction; reversing does a run turnaround (`run_turn_frames`). |
| Traction | Grounded deceleration of `traction` units/frame², times the grip underfoot. Arctic ice has 0.4 grip; the packed snow strips have normal grip. Traction also slows grounded launches (see Knockback). |
| Wind | `Stage.wind`, in units/frame, is added to everyone's velocity on the ground and in the air. It isn't momentum: it stops when the gust does. Not from Ultimate's numbers. |
| Updraft | Yellowstone's aftersteam raises airborne fighters inside the vapor column. Lift tapers at the top, adds no momentum or damage, and doesn't spend a jump. |
| Jumpsquat | `jumpsquat_frames` (3) on the ground before leaving it. |
| Short hop / full hop | Releasing jump before jumpsquat ends gives a short hop. So does pressing attack during jumpsquat (short hop aerial). |
| Jump height | Initial velocity is solved from the height: `v₀ = (−g + √(g² + 8gh)) / 2` (`SmashFormulas.jump_velocity`). Tests check the measured peaks. |
| Air jumps | `jump_count` includes the ground jump. Leaving the ground without jumping uses up the first one, as in Smash. Air jumps reset horizontal speed to `stick × air_speed`. |
| Gravity / fall speed | `vy -= gravity` per frame, capped at `−fall_speed`. |
| Fast fall | Tapping down at or after the peak sets `vy = −fall_speed × 1.6`. |
| Air drift | Accelerates toward `air_speed × stick` at `air_acceleration_base + air_acceleration_additional × |stick|`. With no input, or above the cap, air friction slows the fighter. |
| Landing lag | Hard landing (`hard_landing_frames`) or light landing below half the fall speed (`soft_landing_frames`). Aerials use their own `landing_lag` unless they land inside an autocancel window. |
| Soft platforms | Solid only while falling onto them from above. Flick down to drop through; hold down in the air to fall through. Godot 3D has no one-way collision, so fighters toggle per-platform collision exceptions every frame. |
| Edges | Idle, attacks, shield, landing, crouch, jumpsquat and dodges stop at platform edges. Walk, dash, run and hitstun can go off. |
| Ledges | `StageLedge` markers are grabbed when falling near them (not while holding down). The first grab since touching the ground gives 40 frames of intangibility; a new grabber trumps the current one. From the ledge: climb (toward the stage or up), jump, roll (shield) or drop (away or down). Getup frame data comes from the stats. |

## Knockback

Ultimate's formula, `SmashFormulas.knockback`:

```
KB = ((((p/10 + p·d/20) · 200/(w+100) · 1.4) + 18) · s + b) · r
```

- `p`: target's percent **after** the hit's damage.
- `d`: damage as knockback sees it. That includes the smash charge, plus 0.3× of the stale/fresh change (Ultimate rule).
- `w`: target weight.
- `s`: knockback growth / 100.
- `b`: base knockback.
- `r`: ratio. Currently only rage: 1.0 at ≤ 35% up to 1.1 at 150% of the attacker's damage.

With **set knockback** (`set_knockback > 0`), `p = 10` and `d = set_knockback`, so percent and damage don't matter but weight still does.

Then:

| Step | Rule |
|---|---|
| Crouch cancel | Knockback × 0.85 and hitlag × 0.67 when the target is crouching. |
| Angle | Degrees relative to the attacker's facing; `reverse` sends the target backward. **361 (Sakurai angle)**: grounded targets launch at 0° up to 60 KB, then lerp to 38° at 88 KB; aerial targets launch at 38°. |
| Launch speed | `KB × 0.03` units/frame, decaying by 0.051 per frame along the launch direction. Air friction doesn't apply while launched; gravity does. |
| Hitstun | `floor(KB × 0.4) − 1` frames. |
| Grounded slide | On the ground, a launch loses `traction + 0.051` units/frame of speed per frame. What's left is dropped when the fighter can act again, so nobody slides from knockback while actionable. |
| Tumble | KB ≥ 80. Tumbling fighters spin, bounce off walls and ceilings (× 0.8), and must tech or get knocked down on landing. |
| Ground bounce | A missed tech bounces (× 0.8) if the *downward* launch speed is at least 1.5 units/frame; shallower landings knock down, however fast they are sideways. A bounce isn't a landing: jumps, air dodge and ledge intangibility aren't restored. |
| Hitstun cancel | After 40 frames an air dodge can cancel hitstun if launch speed < 2.5; after 45 frames an aerial can if < 2.0. |
| Grounded launches | A downward launch on a grounded target bounces (× 0.8) if it tumbles, otherwise it slides. |
| Damage | `damage × charge × staleness × 1.2` (Ultimate's 1v1 multiplier). |

## Hitlag, DI and SDI

- **Hitlag**: `floor((d·0.65 + 6) · hitlag_multiplier)` frames, capped at 30. Both fighters freeze; shield hits use × 0.67.
- **DI**: on the last hitlag frame, the stick component perpendicular to the launch rotates it by up to 0.17 rad (~9.74°).
- **LSI**: on tumble launches, holding up multiplies launch speed by up to 1.095 and holding down by 0.92. No effect between 65°–115° and 245°–295°.
- **SDI**: during hitlag, each new stick direction (at most every 4 frames) moves the victim 2 units × the hitbox's `sdi_multiplier`.

## Hit detection

Hitboxes are spheres (`HitboxData`) and hurtboxes are capsules from the fighter's stats (lower while crouching or lying down): upright, or lying along the body for fighters with a `body_length`.
Each active hitbox sweeps from last frame's position to this frame's, so fast moves can't tunnel through a target. A move hits each target once, or once per hitbox `group`.
When several of its hitboxes touch the same target on one frame, the lowest `id` wins. All hits on a frame are found before any is applied, so simultaneous hits trade.

## Projectiles

Any `MoveData` can fire `projectiles` (`ProjectileData`). One in flight is a `Projectile`, a few plain values that belong to a fighter:

```
 AttackState, on spawn_frame          Fighter.tick()               HitResolver
 ───────────────────────────►  owner.projectiles  ──► advance ──►  1. an attack touches it: gone, or sent back (changes owner)
        fire()                 (saved, checksummed)                2. it touches a body or a shield: hits, used up
```

| Mechanic | Values |
|---|---|
| Flight | `velocity`, then `gravity` every frame, for `lifetime` frames. It keeps flying while its owner is in hitlag, hit or KO'd. |
| Ends | On solid ground (on soft platforms only while falling), outside the blast zone, on its first hit (unless it has `rehit`), when its owner catches it (`returns_after`). |
| Damage | Falls steadily to `end_strength` at the end of its life. Then staleness and the 1v1 multiplier, as usual. |
| Limit | `max_alive`: with that many of its maker's in the air, the move comes out without one. |
| Hitlag | Only the victim freezes. |
| Priority | An attack that touches a projectile knocks it away unless the projectile is more than 9% stronger. The 9 is Ultimate's ([Priority](https://www.ssbwiki.com/Priority)); that the attack never stops too is a simplification. |
| Reflecting | A hitbox with `reflects` sends it back: 1.2× the speed and damage (up to 2×), a whole new life, credit for whoever sent it. The multipliers are ours. |

`ProjectileViews` draws them. It only follows the simulation.

## Special moves

Neutral, side, up and down special are moveset slots like any other; an empty one does nothing. The twelve animals have all four, the guests a neutral and an up special. Whatever one of them needed is an option for every move, so nothing here is code for one character.

| Option | What it does |
|---|---|
| `HitboxData.group` | Each group can hit the same target once: a move with several swings. Staleness counts the move once. |
| `HitboxData.away` | Launches away from the attacker on both sides. |
| `HitboxData.exact_damage` | Takes off exactly `damage`: no staleness, freshness or 1v1 multiplier. |
| `HitboxData.jackpot_percent`, `jackpot` | Knockback × `jackpot` when the target's meter shows exactly that percent as the hit lands. |
| `HitboxData.only_if_watching` | Misses fighters who look away. |
| `HitboxData.reflects` | Sends projectiles back. |
| `MoveData.supply`, `Moveset.refill`, `refill_frame` | After `supply` shots the refill comes out instead. A KO refills too. |
| `MoveData.motion_aim_speed`, `motion_end_speed` | The motion is a dash wherever the stick points on its first frame, and keeps that share of its speed afterwards. |
| `MoveData.continues_on_landing` | Landing doesn't interrupt it. |
| `MoveData.grown`, `grown_from`, `grown_to` | A bigger hurtbox for a while. |

**Catching and holding**

| Option | What it does |
|---|---|
| `HitboxData.special_catch`, `Moveset.special_throw` | Whoever this grab box catches goes straight into the special throw, without a hold to mash out of. |
| `MoveData.carry_speed` | In a special throw: walks around with the catch first, until a button is pressed. |
| `MoveData.held_path` | Where a throw has the other fighter on each frame, tilted and rolled. |
| Motion in a throw | Takes off with whoever it holds. |

**Taking and answering hits**

| Option | What it does |
|---|---|
| `armor_from`, `armor_to`, `armor_hits` | So many hits do their damage and nothing else. Grabs still work. |
| `counter_from`, `counter_to`, `counter_frame`, `counter_takes`, `counter_power` | A hit on these frames is answered: the move jumps to `counter_frame`, turned toward the attacker, and does at least `counter_power` times the damage. |
| `low`, `low_from`, `low_to` | Lies flat: high attacks miss. |
| `intangible_from`, `intangible_to`, `passes_through` | Nothing touches it; it doesn't push others along. |
| `weak`, `weak_from`, `weak_to` | Damage taken is multiplied. |

**Holding and pressing again**

| Option | What it does |
|---|---|
| `charge_max`, `charge_power`, `charge_reach`, `charge_hover` | A charge as for smash attacks, for as long and as much as you like. It can also stretch the motion, or hang in the air. |
| `charge_trigger` | A trap: the charge ends when somebody touches this circle. |
| `charge_speed` | Creeps along while charging. |
| `parts` | The move goes on only if the button is pressed again in a window. `on_the_beat`: an early press spoils it. Presses during hitlag count. |
| `loop_from`, `loop_to`, `loop_rehits`, `heal_every` | Goes round while the button is held or tapped (a tap counts for 14 frames), for `charge_max` frames at most. Letting go ends it after a full round. Healing stops at 20% per stock. |

**Conditions**

| Option | What it does |
|---|---|
| `boost`, `boost_frame` | The next hit that lands is this much harder. |
| `fade` | Hardly visible until the next hit, given or taken. The boost goes with it. |
| `rage`, `rage_speed`, `rage_power`, `self_damage` | Faster and stronger for a while, at a price. |
| `HitboxData.stun`, `poison` | Stands there for so many frames without being launched; 1% every 30 frames afterwards. |

**Moving**

| Option | What it does |
|---|---|
| `more_motions`, `air_from` | More stretches of motion: hops, an arc, a leap before a dive. Begun in the air, the move can skip the leap. |
| `one_motion_in_air` | The motion works once per airtime. |
| `act_on_hit` | A hit ends the move at once. |
| `HitboxData.only_grounded` | A quake: both have to stand on the ground. |
| `HitboxData.wind` | Pushes everybody in it, shields included, and hits nobody. |

**Projectiles** (`ProjectileData`): `drag`, `bounces` and `bounce`, `rolls` (follows the ground, falls off edges), `rehit` (stays and hits everybody again), `returns_after` (a boomerang: slows down for so many frames, then flies back to its owner through everything and is caught; hits everybody once on each way), `solid` (can be knocked out of the air), `decoy` (an empty skin: hits stop at it).

| Special | Fighter | Made of |
|---|---|---|
| Pound for Pound | Gorilla (neutral) | Three drumbeats `away`, then a `boost` of 1.3 |
| Carry-On | Gorilla (side) | `special_catch`, then `carry_speed` 1 |
| Ground Rules | Gorilla (down) | A slam, and an `only_grounded` quake running outward |
| Distant Deeps | Tiger (neutral) | `stun` 44 |
| Seize the Fire | Tiger (side) | A pounce with `act_on_hit` |
| Threw Down Their Spears | Tiger (down) | Leap, dive, `air_from` |
| Hold That Thought | Puma (neutral) | A pounce with `charge_reach` 1.75 |
| Not a Peep | Puma (side) | `passes_through`, intangible, then a cut behind it |
| Lights Out | Puma (down) | `fade` 120 with a `boost` of 1.35 |
| Dust-Up | Rhino (neutral) | A projectile that `rolls` |
| Get to the Point | Rhino (side) | A looping charge, up to twice the damage, `armor_hits` 2 |
| Agree to Disagree | Rhino (down) | A counter: takes the hit, gives back 1.2 times as much |
| Open and Shut Case | Crocodile (neutral) | `charge_trigger` |
| You've Been Served | Crocodile (side) | `low` slide with a `special_catch`; the death roll is a `held_path` |
| Lying in Wait | Crocodile (down) | `charge_speed`, very `low` |
| Raise a Stink | Wolverine (neutral) | A projectile with `drag` and `rehit`, not `solid` |
| Throw a Fit | Wolverine (side) | `loop_rehits` |
| See Red | Wolverine (down) | `rage` 360, `self_damage` 8 |
| Catch of the Day | Grizzly (neutral) | A salmon that `bounces` twice |
| Bear Market | Grizzly (side) | `armor`, a slam and a quake |
| Bear Nap | Grizzly (down) | A loop with `heal_every` 9 and `weak` 1.3; wakes up swinging |
| Tough Nut | Chimp (neutral) | A nut that `bounces` twice |
| Swing By | Chimp (side) | An arc of `more_motions` |
| Monkey See, Monkey Do | Chimp (down) | A counter: takes nothing, gives back exactly as much |
| Punch Line | Kangaroo (neutral) | A long charge, `charge_power` 2.1 |
| Hop, Skip and a Thump | Kangaroo (side) | Three `parts`, `more_motions`, a quake at the end |
| Junior Featherweight | Kangaroo (down) | A plain uppercut. Only it isn't hers |
| Low End Theory | Cassowary (neutral) | Three `parts`, `on_the_beat` |
| Blast Beat | Cassowary (side) | Five `set_knockback` kicks on the run, then a launch |
| More Cowbell | Cassowary (down) | Three `parts` |
| Blown Away | Eagle (neutral) | `wind`, `reflects` |
| Steal the Show | Eagle (side) | `special_catch`; the throw takes off and drops it |
| Cliffhanger | Eagle (down) | Leap, `charge_hover`, an aimed dive |
| Spit Take | Cobra (neutral) | A projectile with `poison` |
| Slip of the Tongue | Cobra (side) | A `low` dash along the ground into a bite |
| No Skin Off My Nose | Cobra (down) | Intangible, leaves a `decoy` |
| Headstrong | Sammy (forward smash) | A bone that `returns_after` 16 frames. Sent back, it returns to whoever sent it |
| Bark | Sammy | Three hitboxes further and further out, all pushing `away` and `reflects`; the one at the nose barely pushes |
| Buttered Cat Paradox | Toast | Four groups of `set_knockback` hits that hold the victim, a launching fifth, `continues_on_landing` |
| Frame Mog | Gnocci | One very big hitbox, `only_if_watching`, `grown` |
| Drive-By Mogging | Gnocci (dash attack) | Another body for its length, `grown` |
| 67 | HussHussHuss | Four held hits, then a launch with `jackpot_percent` 67 |
| Espresso Shot | Gnocci (jab) | A projectile with gravity, `supply` 3, `refill` |
| Caffeine Rush | Gnocci (up) | `motion_aim_speed` |

A special's props and effects are `MoveVisual` nodes in the fighter's scene: a toaster, a frisbee, the rings of a bark, another body. They're placed by the move's frame like the clips, so rollbacks and hitlag need no care. The chimp's vines (side and up special) are `VineVisual`s: they hang from a spot above the move's start, bend from there to the hand, and swing away when it lets go. They're only a picture; the path of the move is in its motions.

## Stage hazards

Not from Ultimate. A `StageHazard` acts after the fighters' hits have been resolved. It warns for 1.5-2 seconds first, hits like a move without staleness or rage, and can be shielded and dodged. Nobody gets credit for its hit, so a KO counts for the last fighter who hit the victim.

They all share `TimedHazard`: 14-24 s of quiet (varied by a fixed formula, so every fight has the same rhythm), 105 frames of warning, the strike, and again.

| Hazard | Warning | Strike (frames) | Where (units) | Hit |
|---|---|---|---|---|
| Tree boa (Amazon) | Falling leaves; the right raft moves outward | 9 | x 62-78, up to 46 high; the outer tip of the raft enters the bite lane, then the raft swings left | 9%, angle 68 inward, base 48, growth 66 |
| Stampede (Serengeti) | Dust at the entry edge; each pack raises its own dust trail | 187 | Two packs of three run along the deck, separated by a gap; the other way next time | 9%, angle 58 along the run, base 50, growth 70, once per visit |
| Breaking ice (Arctic, even visits) | Cracks before the break; frost before the lift | 330 for the break, then the refreeze and lift | The middle 30 of the deck sinks by 10, refreezes, rises by 16, then settles flush | Water: 8%, angle 82, base 74, growth 38, again after 50 frames; can't be shielded |
| Gust (Arctic, odd visits) | Snow streaks | 230 | Everywhere: wind of 0.42, right and left in turn | None |
| Crumbling ledge (Himalaya) | Frosted tips offer a claim, then shaking and falling snow show the chosen side | 420 | One cornice disappears and a fragment becomes a low pass-through step until refreeze | None |
| Flash flood (Outback) | Foam shows the current in the gap | 190 | The gap (x ±19), up to 5 above the cliffs; the log drifts 18 units toward alternating banks and returns as the water drains | 9%, angle 80, base 72, growth 48, again after 60 frames; can't be shielded |
| Geyser (Yellowstone) | The mineral bowl bubbles and steams | 70 for the jet; 120 for the harmless updraft after the jet collapses | x ±12, up to 78 above the bowl floor, through the crown | 7%, angle 90, base 82, growth 46, once per visit |
| Sinking stones (Angkor) | Bubbles over a sinking paver, gold dust over a rising step | 420 including the return | One or both paving stones sink by 9; if only one sinks, a one-way step rises over the dry paver | None |
| Neon sign (Tokyo) | Sparks, flicker | 26 | On top of one of the two scaffolds (x 17-51 on either side) | 10%, angle 72, base 50, growth 68, once per visit |
| Fly ball (Fenway Bark) | The wall opens its eyes, three lamps count down, a shadow marks the first bounce | 160, or 72 more once it's batted | A ball of radius 11 bounces at x -63, -21, 21 and 63 (the other way next time), 36 high in between: there's room to run under it | 10%, angle 60, base 52, growth 68, once per visit. Batted: 14%, angle 42, base 60, growth 80 |

**Batting.** An attack that comes within 7 units of the fly ball (grabs and wind don't count) sends it the way the attacker faces, at 4.6 units/frame after 8 frames on the bat. It dives by 1.8 units/frame until it skims the ground. It can't hit whoever batted it last, and the other fighter can bat it back. Who, when and where are saved with the hazard's counters. As with every hazard, nobody gets the credit for its hit. A `StagePiece` (a floe, a paving stone, Tokyo's beam) takes along whoever stands on it. The Arctic's two floes take turns sailing out and returning to their docks. Tokyo's crane waits at either alley before rising back over the roofs. Fenway Bark's snacks drift 9 units to either side, in opposite directions. Where a piece is follows from the hazard's saved counters (`StageHazard.pose()`), so it has no state of its own to save. With hazards off, moving routes stay in their resting positions and there is no wind.
If the platform under a fighter disappears, they fall. States that stop at edges don't hold them there.

## Shield, dodges, techs

| Mechanic | Values |
|---|---|
| Shield HP | 50. Decays 0.15/frame while held, regenerates 0.08/frame otherwise. Bubble scale is `hp/50 × 0.85 + 0.15`. |
| Shield damage | `(damage + shield_damage) × 1.19`. |
| Shieldstun | `floor(d × 0.8 × shieldstun_multiplier + 2)`. |
| Pushback | `min((stun + 1) × 0.09, 1.3)` units/frame, then traction. |
| Shield drop | Held at least 3 frames; dropping takes 11 frames. |
| Out of shield | Jump, up special, grab (grab, or attack while shielding), jump-cancelled up smash, roll (flick sideways), spot dodge (flick down). |
| Shield break | Pops the fighter up, then dizzy (placeholder: `max(120, 400 − 2×percent)` frames); shield resets to 37.5. |
| Spot dodge / rolls | Per-character frame data in the stats (values from ultimateframedata). |
| Air dodge | One per airtime, restored on landing, ledge grab or getting hit. Neutral: keeps falling. Directional: a burst at `air_dodge_speed` that ignores gravity, then slows. Landing lag 11 / 19. |
| Tech | Press shield within 11 frames before landing while tumbling; the press locks teching out for 40 frames. Tech in place, or tech roll with the stick. Missing the tech knocks the fighter down; getup / getup roll from there. |

## Grabs and throws

Constants are in `SmashFormulas` ("Grabs"); sources are SmashWiki's [Grab](https://www.ssbwiki.com/Grab), [Button mashing](https://www.ssbwiki.com/Button_mashing), [Grab release](https://www.ssbwiki.com/Grab_release), [Pummel](https://www.ssbwiki.com/Pummel) and [Throw](https://www.ssbwiki.com/Throw) pages.

| Mechanic | Values |
|---|---|
| Grab | A `MoveData` whose hitboxes have `grab` set. It ignores shields and tests the hurtbox only. Standing and dash grab. |
| Who can't be grabbed | Intangible, lying down, on a ledge, in hitlag, already held, or held within the last 60 frames. |
| Airborne targets | Grab boxes are half as big. |
| Priority | A hit beats a grab on the same frame. Two fighters grabbing each other cancel out: 1% each (1.2% in 1v1) and a release. |
| Hold time | `floor(90 + 1.7 × percent)` frames, never under 19. The percent is the victim's when the grab connects. |
| Mashing | A button press takes off 14.4 frames, a new stick direction 8. One input per frame, at most every 2 frames for the same action or 3 when switching. |
| Release | Both fighters are stuck for 29 frames, so neither has the advantage. Past an edge, the victim pops off into the air with its double jump and air dodge. |
| Pummel | Damage and hitlag, no knockback. 5-7 frames plus 14 of hitlag (`hitlag_multiplier` about 2). Stales. |
| Throws | Forward, back, up, down. The hitbox's `start_frame` is the release; its damage, angle and knockback go through the normal formula with staleness and rage, and no hitlag. DI is read on the release frame. |
| Thrower | Invincible until the release. The victim can't escape once a throw starts. Throw speed doesn't depend on weight (Ultimate dropped that). |
| Throw input | A stick or C-stick direction pressed after the grab connects. One held from before (a dash grab) doesn't count. |

`HoldingState` (hold, pummel, throw) owns the pair and carries the victim; `GrabbedState` counts the hold down. Either side leaving any other way (hit by a third fighter, KO, reset) releases the other.
Catches, pummels, throws and escapes are all applied in `HitResolver`, after both fighters have ticked, so player order doesn't matter.

## Match rules

`FightSimulation` decides with `MatchRules`: stocks (or none) and minutes (or none). Sources: SmashWiki's [Sudden Death](https://www.ssbwiki.com/Sudden_Death) and [Stock](https://www.ssbwiki.com/Stock).

| Rule | Values |
|---|---|
| Default | 3 stocks, 7 minutes (Ultimate's usual tournament rules). |
| Time up | The fewest falls win. Ultimate compares stocks and then calls sudden death; with equal stocks per fighter that's the same. |
| Sudden death | On a tie, also when both lose their last stock on the same frame: everybody at 300%, one life. If they go together again, once more. |
| Hurry-up | Ultimate drops Bob-ombs after a while. Here the blast zone shrinks instead: from 15 s to 35 s it closes in to 3 m beside the outer ledges, 5 m below and 10 m above them (`Stage.inner_zone()`). |
| Countdown | 2.5 s, before sudden death 1 s. Fighters stand and don't listen. Nothing counts then, or after the end: whoever flies out just leaves. |
| Credit | Every hit's damage counts for its move (`Fighter.dealt`). Poison counts for whoever hit last. |

## Stale moves

The last 9 moves that connected, newest first. Each occurrence of a move reduces its damage by `0.09, 0.08545, 0.07635, 0.0679, 0.05945, 0.05035, 0.04255, 0.03345, 0.025`.
A move not in the queue gets a 1.05× freshness bonus. Shield hits count 0.85×.

## Input

- **Stick**: gamepad and touch sticks reach `InputTracker` as raw deflections (0 to 1), and all stick thresholds live there. Below 0.2 the stick reads as centered; above it nothing is rescaled, so walking starts at 0.2 and a flick ends at 0.8 of the physical travel.
- **Buffer**: presses stay buffered for 9 frames (Ultimate) until a state can use them.
- **Flicks** (3-frame window) drive dash, smash attacks (attack within 4 frames of a flick), tap jump, spot dodge and platform drops.
- **Smash attacks** also come from the C-stick (right stick) or the keyboard smash key.
- **Smash charge**: holding attack at the move's `charge_frame` charges for up to 60 frames, up to 1.4× damage.

## Not ported yet

Listed so nobody assumes they exist:

- Pivot grabs, tether grabs, air releases by jumping, throws that hit bystanders, and the 3% a held fighter takes when its holder is hit.
- Side and down specials for the guests, jab combos and rapid jabs.
- Perfect shield (parry), shield tilting and shield poking accuracy.
- Ultimate's "balloon knockback" (launch speed-up when hitstun > 32 frames). Strong hits currently fly at Smash 4 speed.
- Ultimate's fixed 1.8 fall speed during hitstun for 70°–110° launches.
- Ledge regrab limits, ledge attack and ledge intangibility scaling.
- Wall/ceiling techs, jab locks, footstools, crouch-walk, teetering, items.
- Electric and flame effects, and armor that depends on how hard a hit is.

## Known differences from Ultimate

- **Grabs**: the 8 frames before a new grab can throw or pummel, and the push-off speeds of a release, are guesses. Ground releases use the 29 frames SmashWiki gives for air releases.
  Hold time and mashing stop during pummel hitlag.

- **Full-hop airtime**: jump heights match the stats exactly (tests measure them) and short-hop airtime matches ultimateframedata (Mario 40 frames).
  But constant gravity gives longer full hops than Ultimate lists, 61 vs 56 frames for Mario's stats (the test suite prints it).
  Ultimate seems to treat full hops differently. Revisit this if full hops feel floaty.
- Shield break stun, tech/getup timings, air dodge landing lag and directional air dodge speed are approximations; SmashWiki doesn't list exact Ultimate values.
- **Grounded slide**: SmashWiki says low-traction fighters slide further when hit on the ground, but gives no formula.
  Adding traction to the launch decay, and cutting the slide off at the end of hitstun, are approximations. So is the ground bounce threshold (1.5).
- The 1v1 damage multiplier applies to damage dealt (and so to percent), not to the knockback formula's `d`.
