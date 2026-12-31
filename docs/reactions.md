# Reactions

How animals take it: being hit, blocking, going down, being knocked out, and coming back. The tone is a silent
film: the bodies do the acting. No blood, no comic lettering, and no symbols where the eyes should be.

All of it is **visual only**. Nothing here is saved, sent or read by the simulation, and a test compares fights with and
without it (`_test_reactions_change_nothing`).

```mermaid
flowchart LR
  subgraph once["Once per event"]
    HT["Fighter.hit_taken<br/>(HitInfo with .at)"]
    KO["Fighter.knocked_out"]
  end
  subgraph drawn["Derived from the state every tick"]
    ST["state, frame, hitlag,<br/>last_hit, arriving, cheering"]
  end
  HT --> FX[FightEffects]
  KO --> FX
  ST --> FX
  ST --> KM[KeyframedFighterModel]
  ST --> SB[ShieldBubble]
  HT --> HUD[DamageMeter]
  HT --> FS[FightSounds]
  KO --> FS
  ST --> FS
  FS --> SO["Sounds<br/>(audio/)"]
  FX --> SP[EffectSprites]
  FX --> IL[ImpactLines]
  FX --> KD[KnockoutDouble]
  FX --> CAM["FightCamera<br/>shake, punch"]
  KM --> BQ[BodySquash]
  KM --> FE[FighterEyes]
```

Rollback decides which side something belongs on. What happens once must come from a signal, since `Fighter` sends those only
the first time a frame is simulated. What lasts (a halo, a crate, a squashed body) is worked out from the state on every
tick, so a rewind corrects it by itself.

## What happens when

| Moment | Body | Around it |
| --- | --- | --- |
| Light hit | springy recoil, eyes shut | a small burst, streaks, a star or two |
| Hit that sends it tumbling | flattened against the hit during hitlag, then stretched along its flight | a larger burst behind it, a ring |
| Wallop (from 135 knockback) | the same, more | speed lines from the edge of the picture, the camera jumps closer, a trail of clouds |
| Flight | one of four: cartwheel, helicopter, somersault, or running on thin air (`Flight`) | clouds and stars |
| Down | flat out, eyes closed | a thud of dust, a halo |
| Shield | the bubble dents where it was hit and wobbles | sparks and chips; sweat when little is left |
| Shield broken | up it goes, then dizzy and hardly able to keep its eyes open | shards, a halo of its favourite things |
| Into the water and out again (Angkor) | | drops, mist and rings by speed and size, ripples around whoever wades (`Stage.water_at()`) |
| Knocked out, sides and below | | a fan of light, everything it held dear |
| Knocked out over the top | takes turns: off into the sky until there's a twinkle, or splat against the screen, holding on, sliding down (`KnockoutDouble`) | cracks in the glass |
| Next life | sits up in a crate that comes down on balloons | bursts when it leaves |
| A fight begins | rattles in a crate, jumps out and shows off (`Delivery` is the timetable) | planks |
| Nothing | blinks; after seven seconds it finds something to do | |
| Victory | shows off until the results come, and dances there | confetti with every beat |

The portrait in the corner feels all of it too (`DamageMeter`, `Spring`): it jolts, hangs crooked after a knockout, and a lost
life tumbles out of the row.

## Per animal

A trinket (`tools/concept_art/effects.py`), which is what it sees when it's dizzy and drops when it's knocked out. In
`tools/game_art/moods.py`: `fidget` (what it does while it waits) and `flourish` (how it shows off). In `tools/game_art/dances.py`: `dance` (how it celebrates). Where its eyes are
and the colours of the fur around them are measured from the sculpt by `export.py`: `FighterEyes` closes them with real lids,
small domes in those colours and lit like the body. The eyes themselves are the painted ones, always.

The select screen uses the same model and the same two clips (`LivingAnimal`): it hops in, breathes, blinks, fidgets, shows
off when it's chosen, and notices being poked. In the field guide, a tap makes the animal show off (`GuideStage.show_off()`).
Gnocci mogs the camera instead, also when his page opens (`FighterData.show_off_move`).

## After the fight

- **The results** (`ResultsScreen`): the winner dances. `LivingAnimal.dance()` counts the beats itself and follows `Sounds.beat()`
  while the victory music plays, so every step lands on it. Every third round is a flourish. The name hits the screen with the first
  beat, confetti (`Confetti`: scraps, stars, the winner's trinket) falls with each one, and the light behind the winner pulses.
  With `is_dancer`, the animal's size on the screen comes from its dance, not from how it stands.
- **A new teammate** (`RecruitScreen`, after the results of a first win in the campaign): silence, a crate (`RecruitCrate`) falls into
  the dark, something inside wants out, and it bursts on the first beat of the music. The animal's colour tears through the dark, it
  lands on the second beat, its name hits, and the buttons are there after 3.1 seconds. What happens when is in `_cues`. Any press
  skips to the end, and never presses a button that wasn't there yet. The crate's pictures: `tools/concept_art/effects.py crate ../..`.

## Limits

- One draw call for all sprites: 256 at most, the oldest make room. The atlas is `match/effects/effect_atlas.webp`, made by
  `tools/concept_art/effects.py`, which also prints the table for `EffectSprites.TILES`.
- "Screen shake" in the options turns off shaking and the camera's jump. The rest stays.

## Sounds

`FightSounds` listens the way `FightEffects` looks: hits and knockouts from the signals, the rest by comparing with the
last tick. A correction online can move something by a few frames, so the same sound of the same fighter within 6 ticks counts as one
(`_test_fight_sounds` plays a match with and without replays and compares what was heard).

| Heard | When |
| --- | --- |
| `hit_light`, `hit_heavy` | a hit; heavy if it tumbles, deeper still from 135 knockback; quieter for little damage |
| the victim's voice | knocked out, always; launched from 135 knockback; about every third tumble; at most every 100 ticks |
| `shield_hit`, `shield_break` | louder for more damage |
| `swing`, `special` | 2 frames before each part of a move can hit, deeper for slow moves; a special as it starts |
| `jump`, `land`, `dodge`, `slam` | a jump in the air is higher; `land` also for catching a ledge; `slam` for lying down hard and for the crate |
| `countdown`, `go` | with the numbers of the `Announcer`; `go` is deeper at the end |
| `hazard_warning`, `hazard_strike` | the stage's hazard, and the warning for the closing walls |
| the winner's voice | 24 frames after the end |
