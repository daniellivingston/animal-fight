# Animal Fight 2

A Smash Bros-style platform fighter with animals, built with **Godot 4.7** (GDScript). It targets desktop, mobile and the web, and touch controls are first-class.

> Current state: twelve animals, four guests (somebody's pets, mostly) and nine places (eight real ones and a ballpark that is almost real), hand-painted ([docs/art-direction.md](docs/art-direction.md)). Every fighter has its own model, stats and moves: 24 for the twelve, who have all four specials, and 22 for the guests; every stage has its own layout and a hazard that can be switched off. Smash Ultimate physics and combat, matches with stocks, a clock and sudden death, a field guide to the animals, CPU opponents at levels 1-9, online matches between two devices, training, and desktop, gamepad and touch controls.
> Not there yet: side and down specials for the guests.

| Fighters | Stages (hazard) |
|---|---|
| Gorilla, tiger, puma, black rhino, saltwater crocodile, wolverine, grizzly bear, chimpanzee, red kangaroo, cassowary, golden eagle, king cobra | Amazon canopy (tree boa), Serengeti kopje (stampede), Arctic ice shelf (breaking ice, gusts), Himalayan ridge (crumbling ledges), Outback gorge (flash flood), Yellowstone geysers (geyser), Flooded Angkor (sinking stones), Tokyo rooftops (arcing neon sign), Fenway Bark (fly balls from a green monster) |

## Running

- **Editor:** open the folder in Godot 4.7 and press <kbd>F5</kbd>.
- **CLI:** `/Applications/Godot.app/Contents/MacOS/Godot --path .`
- **Touch controls on desktop:** `Godot --path . -- --touch` (the mouse acts as one finger).
- **Tests:** `Godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd` (about half a minute; exits with 1 on failure). Append `-- --shard=1/4` to `4/4` to split it over four processes, or `-- --only=ledge,stage` to run the tests with one of these words in their names.
- **Menu tests:** `Godot --headless --path . --fixed-fps 60 res://tests/menu_tests.tscn` plays through the title, the main menu and its pages, the select screen, a fight, the results and the online menus with input events, including a portrait playthrough and mid-match rotation (about 25 seconds, or 7 with `-- --shard=1/4` to `4/4` in four processes).
- **Straight into a fight:** `Godot --path . -- --fight` (or `-- --train`) skips the title and the menus and uses the last choices.
- **CPU ladder and benchmark** (slow, by hand): `Godot --headless --path . --fixed-fps 60 --script res://tests/ai_ladder.gd -- --matches=20` plays CPU levels against each other; `-- --balance` plays the whole roster on every stage; `-- --bench` times the CPUs (see [docs/ai.md](docs/ai.md)).
- **Smoke check:** `Godot --headless --path . --quit-after 120` should print only the version banner.

## Playing

The game opens on its title screen; any button goes on to the main menu, where five slices show the game's places and animals. Swipe up and down on a phone in portrait, or left and right in landscape, to look around. Tap a slice or press attack to go in. Special goes back.

- **Campaign** takes you through nine fights from the Serengeti to Fenway Bark, host of the first World Animal Fight. Pick a teammate at each stop. Hazards are always on. Each first victory recruits the rival immediately, even if you quit before the results. You can retry, replay earlier fights or come back later. Quick Match and Training keep their own settings.
- **Fight** opens three more slices: **Quick Match**, **Training** and **Online PvP**. Back leads to the main menu again.
- **Quick Match** and **Training** lead to the select screen: pick both animals, then the stage, its hazard and the rules. The bars compare the animals with each other: power, speed, weight, reach and air, worked out from their stats and moves. **Back**, Escape or B leads to the previous screen. Everything chosen is remembered.
- **Online PvP** opens a room, or joins one (see [Online play](#online-play)).
- **Field guide:** every animal up close, to turn around and to rile up with a tap; what's true about it, how it compares, and all of its moves to watch, done by a real fighter in a small world of its own.
- **Options:** screen shake, tap jump, fullscreen, the size and places of the touch buttons, and a page with every control. The pause menu has them too.
- **Credits**, with the licences of what the game is built with.

Everyone starts with Tiger, Kangaroo, Chimpanzee, Gorilla, Cassowary, Sammy and Toast, including players with older saves. Campaign recruits join the roster in Quick Match, Training and Online PvP, including for local opponents, CPUs and dummies. Highlight a locked animal to see where to recruit it. Online opponents bring their own roster. Every stage and field guide entry is available from the start.

A fight has:

- **Rules.** 1-9 stocks or none, 1-9 minutes or no clock, but never neither. Three stocks and seven minutes to begin with. Without stocks, or when time runs out, the fewest falls win.
- **Sudden death.** A tie is settled with one more life each, at 300%. After 15 seconds the blast zone closes in on the stage, so somebody has to go.
- **Choosing.** The fighting controls work in the menus: stick or movement keys to move, attack to choose, special to go back. One person can use any device and picks both fighters, one after the other. Two humans on one device each have a cursor of their own (tap the button next to "P2" to switch between CPU and human; on a touch screen, player 2 needs a gamepad).
- **Arrivals.** Animals are delivered in crates, and after a knockout by balloon. How they take hits, blocks and knockouts is in [docs/reactions.md](docs/reactions.md).
- **Afterwards**, the winner dances to the music, each animal in its own way, and the results show who did what: falls, knockouts, self-destructs, damage and the move that did the most of it. Then a rematch, new fighters or another stage. After a first win in the campaign, the new teammate bursts out of a crate on a screen of its own.

## Controls

| Action  | Keyboard P1 | Keyboard P2 | Gamepad (P1 = pad 0, P2 = pad 1) | Touch (P1) |
|---------|-------------|-------------|----------------------------------|------------|
| Move    | WASD        | Arrows      | Left stick / d-pad               | Floating stick (left side) |
| Attack  | J           | , or Num 4  | A (bottom)                       | Attack |
| Special | K           | . or Num 5  | B (right)                        | Special |
| Jump    | Space       | Enter or Num 0 | X / Y                            | Jump, or flick up |
| Shield / dodge | L    | / or Num 6  | LB / triggers                    | Shield |
| Grab    | U           | ' or Num 7  | RB                               | Grab |
| Smash attack | I (+ direction) | ; or Num 8 | Right stick (C-stick)            | Flick + Attack |
| Walk / tilt | Left Shift | Right Shift or Num + | (analog)                      | (analog) |

Global keys: Esc / Start pauses, F1 toggles hitboxes, F2 toggles the training overlay, F3 toggles the AI debug view, F5 / Back starts over in training.

Options → **Controls** shows all of this on a picture of the keyboard, the gamepad or the phone.

**Smash-style inputs.** Flick the stick to dash; flick and press attack together for a smash attack, or tilt gently for a tilt attack. Hold attack to charge a smash.
Tap down in the air to fast fall. Flick down on a platform to drop through. Shield and flick sideways to roll, or flick down to spot dodge. Shield in the air to air dodge, toward a direction for a directional air dodge.
Press shield just before landing while tumbling to tech.

**Grabs.** Grabs go through shields. Press grab, or attack while shielding; from a dash you get a longer dash grab. While holding someone, attack pummels and a direction throws (forward, back, up or down); let go of the stick first if you were still holding it.
If you're grabbed, mash buttons and stick directions to escape sooner. You're held longer the more damage you have.

**Keyboards.** Every key press goes straight to full tilt, so a direction plus attack would always be a flick. Hold **Shift** to walk and tilt, and use **I** for smash attacks.
**Arrow keys, when alone.** Options → **Keyboard, when alone** moves player 1 to the arrow keys, with Z attack, X special, C shield, A grab and S smash (jump and walk stay on Space and Left Shift). With two people on one device, player 1 has WASD regardless.

Tap jump (jumping by flicking up) is off on keyboards by default and on for gamepad and touch; the options can change it.

**Touch layout.** A floating analog stick on the left appears under your thumb and follows it, so a quick swipe is a flick (dash, smash attack, tap jump).
Five buttons sit on the right: Attack, Special, Jump, Shield, Grab. Options → **Touch buttons** changes their size, and drags them to where your thumb is. Pause is top-right. Multi-touch works, so you can move and press buttons at the same time.
In portrait the meters sit above the fight and the controls stay near the bottom. The roster and stages use four columns. Turn the phone at any point to switch layouts without restarting. The game remembers button positions separately for each orientation. Size and Reset apply to both.

## Online play

Main menu → **Fight** → **Online PvP**. One player hosts a room and sends its six-letter code (`ABC-XYZ`) to the other, who enters it to join. In the room each picks their own fighter, the host also the stage and the rules, and the fight starts when both are ready. The devices connect directly over WebRTC, without a game server. The netcode is rollback, built for slow and lossy mobile connections.

- The code only finds the other device, through free public MQTT brokers that see nothing but encrypted messages. One of the three has to answer.
- A dropped connection comes back by itself, in the same round, for up to a minute. Pausing isn't possible online.
- Some pairs of networks, mostly strict mobile carriers, don't allow direct connections. Wi-Fi on one side usually helps. The complete fix is a TURN relay, which this project doesn't have (see `NetConfig.ICE_SERVERS`).
- The Web version works as it is. **Other builds, and the editor, need the WebRTC extension once:** run `tools/get_webrtc_native.sh`, then restart the editor.

[docs/netcode.md](docs/netcode.md) explains how it works, with diagrams and measurements.

## Training tools

**Training** has no stocks, clock or end. Its pause menu (Esc, Start, or the touch pause button) has a few more settings than that of a match:

- Player 2 can be a human, a CPU (level 1-9, as in Smash; the hidden level 10 is a frame-perfect debug CPU in debug builds), a training dummy (stand / shield / jump), or a CPU that walks back and forth or runs away. It starts as the stand dummy, or on touch devices as a CPU.
- The dummy's DI (none / survival / combo).

In every pause menu:

- The options.
- The tap jump mode.
- Toggle hitboxes and the training overlay.
- A side-by-side **stats comparison** of the two fighters.

With hitboxes on (default), active hitboxes show as red spheres and hurtboxes as faint capsules (blue while intangible).
The training overlay (F2) shows each fighter's state, frame, frames until it can act (and the frame advantage), velocities, jumps and shield, and the numbers behind the last hit: damage, staleness, knockback, angle before and after DI, launch speed, hitstun, hitlag, and tumble.
The AI debug view (F3) adds each CPU's level, situation, tactic, plan, reaction delay and seed, and draws where it perceives its opponent (a ghost box), the opponent's predicted path, its planned recovery and the hitboxes of the attack it chose. The match seed at the top reproduces the CPUs' choices.

## Project layout

Folders are grouped by feature. Each scene sits next to its script.

```
ai/              CpuController (computer players), AiWorld (what CPUs see), MoveBook/MoveProfile,
                 StageModel, Predict, RecoveryPlanner, InputPlan, difficulty curves, profiles
  situations/    The CPU's routines: recover, ledge, defend, punish, edgeguard, neutral, ...
audio/           Sounds (plays every effect and the music), sfx/ (made by tools/audio), music/ (also made there; CC BY, see its README), SOURCES.md (origins of sfx/, all CC0)
camera/          FightCamera: frames every fighter, clamped to the stage's camera bounds
combat/          SmashFormulas (all ported constants and formulas), HitboxData, MoveData,
                 HitResolver (hit detection), StaleMoveQueue, HitInfo
core/            Units (Smash units <-> meters), PhysicsLayers, DebugSettings, GameOptions (the options, saved with
                 the other choices)
docs/            physics.md (what's ported and how), fighter-stats.md (every stat, ranges),
                 ai.md (how the CPUs work, their levels and tuning), netcode.md (online play),
                 reactions.md (how hits, shields and knockouts look)
fighters/        Fighter (CharacterBody3D), FighterStats, Moveset, FighterData,
                 FighterModel (poses simple meshes), KeyframedFighterModel (one clip per move,
                 frame-exact: the whole roster), MoveVisual (props and effects of one move), VineVisual (a vine to swing on),
                 BodySquash, FighterEyes and ShieldBubble (how it takes a hit)
  effects/       The effects' shaders and the props' paint
  states/        One FighterState per Smash action (idle, dash, jumpsquat, hitstun, ledge, ...)
  roster/        One folder per fighter, written by tools/game_art: <name>.tres (stats), model, textures, moveset
input/           GameInput autoload (device tracking), InputTracker (buffer, flicks),
                 PlayerController, InputActions, InputCodec (an input as 24 bits)
  touch/         TouchStick, VirtualButton, touch controls scene
journey/         The campaign: journey.tres (starters and ordered fights), JourneyProgress (wins and last pick)
match/           Match: owns the simulation loop, fighters, camera and UI, and goes from the title and the main menu
                 to the select screen, the fight and the results; FightSimulation (a fight, frame by frame: countdown, end, sudden
                 death); MatchRules (stocks, minutes); PlayerSlot (who plays each fighter)
  effects/       FightEffects: impacts, dust, crates and knockouts, painted sprites in one draw call;
                 FightSounds: what a fight sounds like
net/             OnlineSession (rooms, rounds, reconnecting), RollbackSession, RtcLink (WebRTC),
                 room codes, NetConfig (brokers, STUN servers, protocol version)
stages/          Stage base, SoftPlatform, StageLedge, StagePiece (ground that moves), StageHazard,
                 TimedHazard, StageData (the stage list)
  amazon/ ...    One folder per stage: scene, hazard, art/. All but Amazon are written by tools/game_art
  shared/        Shaders and effects that several stages use
tests/           Headless test suite (run_tests.gd), menu tests (menu_tests.tscn), CPU ladder, balance run and benchmark (ai_ladder.gd)
  fixtures/      Fighters and a plain stage that only the tests use
tools/           get_webrtc_native.sh: downloads the WebRTC extension for non-Web builds
  audio/         build_sfx.py: cuts and mixes the sound effects from CC0 sources
  concept_art/   Generators of the images in concepts/
  game_art/      Sculpt to game model: low-poly, baked paint, rig, moves, stage geometry
ui/              Training overlay, pause and online menus
  common/        Look (colours, display font, building blocks), MenuInput (fighting controls in menus),
                 MenuPage (base of the main menu's pages), LivingAnimal (a fighter's model on a menu), AnimalWorld
                 (light and camera for one), painted backdrops, SlamWord (large words that hit the screen), Confetti, SafeArea
  credits/       CreditsScreen
  guide/         GuideScreen (the field guide), GuideStage (one real fighter in a world of its own)
  hud/           Damage meters with stocks, clock, Announcer (3, 2, 1, go wild)
  journey/       The campaign: JourneyScreen (route and team selection), JourneyPoster (animated matchups and trophy),
                 RecruitScreen (a new teammate comes out of its RecruitCrate), UnlockBadge
  menu/          MainMenu, MenuSlice (one entry: scenery, animals and words, cut at the logo's angle), MainMenuEntry
  options/       OptionsScreen, ControlNames (what the keys of an action are called)
  results/       ResultsScreen
  select/        SelectScreen (fighters, stage, rules), VersusCard
  theme/         Theme and font (Lilita One, OFL)
  title/         TitleScreen: the logo, its intro and the picture shown while the game loads
```

## Architecture

### Simulation loop

`Match._physics_process` runs once per Smash frame (physics is fixed at 60 Hz). Steps 1-3 and the blast-zone check are `FightSimulation.step()`:

0. The match's phase: countdown, fight, break before sudden death, over. Outside of the fight, fighters are locked: they stand, fall and land, but ignore their controllers.
1. `Fighter.tick()` for each fighter: poll the controller → `InputTracker` → hitlag or state update → move.
2. `HitResolver.resolve()` detects every hit for the frame, then applies them all, so simultaneous hits trade. Grabs come after hits (a hit beats a grab), then pummels, throws and escapes.
3. Overlapping grounded fighters are pushed apart.
4. Blast-zone check and the verdict (`FightSimulation._judge()`), then `AiWorld.capture()` (what CPUs will see) and `Fighter.sync_visuals()`.

Fighters never run their own `_physics_process`. The order is fixed and deterministic.

Online, `RollbackSession` steps the simulation instead. It saves a snapshot every frame, and when the other player's real input differs from its guess, it goes back and plays those frames again before `sync_visuals()`.

### Key principles

- **Smash units everywhere.** Stats, moves and formulas use Ultimate's units and frame timing, so community frame data copies over directly. `Units` converts at the boundary (10 units = 1 m).
- **Data-driven characters.** A character is a `FighterData` resource with a model scene, `FighterStats` and a `Moveset` of `MoveData` / `HitboxData`. No character-specific code.
- **States as small classes.** `FighterState` subclasses (`fighters/states/`) hold behaviour. `Fighter` holds physical state and shared helpers (`try_jump`, `try_ground_attack`, `apply_air_drift`, ...). States can't drift apart in how they handle a jump or an aerial.
- **Controllers drive fighters.** `FighterController.poll()` returns an `InputFrame`. `PlayerController` reads the Input Map (keyboard, gamepad and touch all press the same `p1_*` actions). `CpuController` is a computer player (and the training dummy, as a CPU mode): it plays through the same inputs and sees other fighters only through delayed snapshots (see [docs/ai.md](docs/ai.md)). Online, `NetController` plays the inputs `RollbackSession` hands it.
- **Visuals are separate from gameplay.** `FighterModel.sync()` poses the model from the fighter's state each frame: facing, tumble spin, hit flash and intangibility tint.
  `KeyframedFighterModel` shows frame `f` of a move's clip on frame `f` of the move, so the picture always lines up with the hitboxes and freezes in hitlag.

### Rendering & physics

- **Renderer:** Compatibility (OpenGL / WebGL 2) everywhere, so the painted stages look the same on every platform.
- **Physics:** Jolt, fixed 60 ticks per second, physics interpolation on. Fighters use `CharacterBody3D` on the XY plane.
- **Physics layers:** 1 `world` (solid ground), 2 `platform` (soft platforms), 3 `fighter`. Fighters don't collide with each other; they're pushed apart instead. Mirrored in `core/physics_layers.gd`.

## Web export

The Web build is hosted on Netlify. Every push to `master` deploys it: `.github/workflows/deploy-web.yml` pulls the Git LFS assets, runs the tests, exports the build with headless Godot on a GitHub runner and uploads it with the Netlify CLI. Netlify itself does not run Godot.

**CI setup (once):** create the site (`npx netlify-cli login`, then `npx netlify-cli sites:create`). Don't connect the site to the Git repo in Netlify; GitHub Actions does the building. Add two GitHub repository secrets: `NETLIFY_AUTH_TOKEN`, a personal access token from *User settings → Applications*, and `NETLIFY_SITE_ID`, the site's *Project ID*. The workflow pins the Godot version (`GODOT_VERSION`). Bump it there whenever the project's Godot version changes. It caches Godot and the Web export templates between runs. You can also start it by hand from the Actions tab (*Run workflow*).

To export and deploy by hand instead:

```sh
mkdir -p build/web
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-release "Web" build/web/index.html
npx netlify-cli deploy           # draft URL, to check first
npx netlify-cli deploy --prod    # publish
```

The first time, run `npx netlify-cli login`, then `npx netlify-cli link` (or let `deploy` create a site). The site link is stored in `.netlify/`, which is git-ignored.

The Web preset uses the **single-threaded** build (`variant/thread_support=false`), so it needs no cross-origin isolation headers and runs on any static host (itch.io, GitHub Pages, Netlify), including iOS Safari.
The preset also adds CSS that stops the browser from scrolling, zooming or selecting text on touch, and enables a fullscreen PWA that follows the device orientation for "Add to Home Screen".

Test locally with `python3 -m http.server -d build/web`. The PWA service worker caches aggressively: after re-exporting, hard-reload or clear the site data. Another Godot project served earlier on the same port can also leave a stale worker that breaks loading.

Other presets (Windows, macOS, Linux, Android, iOS) are set up with bundle ids. Android needs the SDK and a keystore configured in the editor; iOS needs a team id.

## Conventions

- Static typing everywhere; tabs for indentation; `##` doc comments on public API.
- The official GDScript style guide: `snake_case` files, `PascalCase` class names, `_private` members.
- Use `%UniqueName` or exported references rather than long node paths.
- Stage geometry lives on the XY plane. Fighter facing is `1` (right) or `-1` (left), and angles are relative to facing.
- Commit `*.uid` files; never commit `.godot/` or `build/`.

## Likely next steps

- Side and down specials for the guests ([docs/physics.md](docs/physics.md#special-moves) lists what a move can do).
- Ultimate's balloon knockback and parry (see [docs/physics.md](docs/physics.md#not-ported-yet)).
- More than two fighters (the simulation counts them, the menus and CPUs don't).
- Sound and hit effects.
- A TURN relay for players whose networks refuse direct connections.
