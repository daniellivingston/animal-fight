# Animal Fight 2 — notes for Claude

Godot 4.7.2 + GDScript, Smash Bros-style platform fighter, desktop + mobile + web (touch is first-class).
Architecture and layout are in README.md; ported mechanics in docs/physics.md; stats in docs/fighter-stats.md;
CPU players in docs/ai.md; online play in docs/netcode.md; how hits, shields and knockouts look in docs/reactions.md.

## Git workflow
- Always create a new Git worktree when starting a task. Make and verify changes in that worktree.
- When the task is complete, commit the changes on the worktree's branch and merge that branch back into `master`.

## Commands
- Godot binary: `/Applications/Godot.app/Contents/MacOS/Godot`
- Re-import / refresh class cache after adding `class_name` scripts: `Godot --headless --path . --import`
- Tests (run after any gameplay change): `Godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd`
  (append `-- --shard=1/4` to `4/4` to run it as four parallel processes, or `-- --only=ledge,stage` for the tests with one of these words in their names; the online session test is skipped without the WebRTC extension).
- CPU ladder / benchmark (slow, by hand, after AI tuning): `Godot --headless --path . --fixed-fps 60 --script res://tests/ai_ladder.gd -- --matches=20`
  (`-- --balance --rounds=4 --shard=1/4` plays the whole roster on every stage; `-- --bench` for timings; `--levels=a,b` to split pairs over processes; `--log-sd` prints the frames before each self-destruct).
- Menu tests (run after any change to menus, match flow or online rounds): `Godot --headless --path . --fixed-fps 60 res://tests/menu_tests.tscn`
  (`-- --shard=1/4` to `4/4` for four parallel processes).
- Smoke run (should print only the banner; add `-- --fight` to skip the select screen): `Godot --headless --path . --quit-after 120`
- WebRTC for online play outside the browser (once, git-ignored): `tools/get_webrtc_native.sh`
- Desktop run with touch controls: `Godot --path . -- --touch`
- Web export: `Godot --headless --path . --export-release "Web" build/web/index.html`
- Visual check (opens a window, writes PNG frames): `Godot --path . --write-movie <dir>/frame.png --quit-after 120`
  (scripts run via `--script` don't load autoloads, so use a temporary scene for scripted demos).

## Rules of thumb
- All gameplay values are Smash Ultimate units (units, units/frame, frames). Convert only at the
  Godot boundary through `Units`. Don't put meters or seconds in stats or move data.
- Fighters are ticked by `Match` (or the test world), never by their own `_physics_process`.
  New per-frame gameplay goes into `Fighter.tick()`, a state's `update()` or the match loop, in order.
- Gameplay reads input only through `Fighter.input` (`InputTracker`); controllers produce `InputFrame`s.
  Never poll `Input` from fighters or states.
- CPUs (`ai/`) act only through `InputFrame`s and see other fighters only through `AiWorld` snapshots
  (never their live state, inputs or controllers). `RecoveryPlanner`/`Predict` mirror the fighter physics frame
  by frame: when movement, air dodge, up special or ledge-grab rules change, update them too (the recovery
  fidelity test catches drift). docs/ai.md has the rules (R0-R7) and the level table.
- Projectiles are plain values in `Fighter.projectiles` (`ProjectileData` on a move, `Projectile` in flight): moved by their owner's tick, resolved in `HitResolver`, drawn by `ProjectileViews`. The options for special moves are listed in docs/physics.md ("Special moves"); add new ones as data on `HitboxData`/`MoveData`, not as code for one character.
- A grab is a pair of states (`HoldingState` on the holder, `GrabbedState` on the victim). Start and end it only through
  `Fighter.catch_fighter()`, `hand_over()`, `release()` and `let_go()`, so both sides always agree.
  A state that holds somebody and leaves the ground on purpose overrides `on_left_ground()`, or the hold is dropped.
- Online play rewinds and replays frames, so all simulation state must be saved: a new field in `Fighter` goes into
  `save_state()`/`load_state()`, a new field of a state into its `save_fields()`/`load_fields()`, a new state into `FighterStateCodec`.
  No `randf()` in the simulation; effects it triggers mustn't repeat on replay (see `Fighter._announce_hit()`).
- Raise `NetConfig.PROTOCOL` when simulation code or network packets change behaviour (stats and moves are checked automatically).
- The rules of a fight live in `FightSimulation.step()`, shared by training, online play and tests. `Match` only adds controllers, camera and UI.
  Start a fight with `simulation.begin(rules)`; phases, clock and winner are in the last entry of a snapshot, the hazard in the one before. `Fighter.locked` and `out` are set from the phase each step, not saved.
- Whether the game is paused follows from which menus are open: open and close them through their methods, which call `Match.refresh_menus()`. Never set `get_tree().paused` elsewhere.
- Player 1's keys can change while the game runs (`KeyboardLayout`), and the arrow keys are only theirs while one person plays. After changing who plays, call `Match.refresh_keyboard()`. Name keys through `ControlNames`, never by hand.
- The page about the controls (`ui/options/controls/`) draws a keyboard, a gamepad and a phone from the Input Map and `TouchControls`, so they're never out of date. A new action needs a name, a colour and a tip in `ControlGuide`; an action has the same colour on every device.
- Menus are driven by the fighting controls (`MenuInput`) and by touch. Colours, font and buttons come from `Look` and the theme.
- Online, players meet in a room by a six-letter code (`RoomCode`), and that's the only way in. What `OnlineMenu` shows follows from `OnlineSession.status`. The host's stage and rules count, and every round needs both players (`OnlineSession.request_round()` is a vote). When the guest leaves, the host's room stays open (`interrupted`); `ended` means there's no room any more.
- y is up in all gameplay math. `Vector2.UP` is `(0, -1)` in Godot, so write `Vector2(0, 1)`.
- New combat constants and formulas go in `SmashFormulas` with a source comment; record what's
  ported (or approximated) in docs/physics.md.
- `FighterStats` defaults are Mario's Ultimate stats, and .tres files store only differences:
  changing a default changes every character that relies on it.
- Stage hazards extend `TimedHazard` (or `StageHazard`): stepped by `FightSimulation`, deterministic, saved, 1.5-2 s of warning, and off when `enabled` is false. Stages are listed in `Match.stages` as `StageData`.
- A hazard's state is only its counters. Ground that moves (`StagePiece`), wind and the like are *derived* from them in `StageHazard.pose()`, which also runs after a load. `StageModel.refresh()` shows CPUs the result.
- A stage can have several grounds; each needs a `StageLedge` at both ends, listed from left to right. Don't assume that x = 0 is over ground: ask `StageModel` (`ground_at()`, `home_center()`).
- The game starts with `TitleScreen`, made by `Match.open_title()` and freed when it's left; it leads to `MainMenu`, whose entries (words, stage, animals) are in `MainMenu.entries()` and what they open in `Match._on_menu_chosen()`. `FIGHT` holds a row of its own (`_FIGHTS`: Quick Match, Training, Online PvP). A room link and `-- --fight` skip both. Its pictures in `ui/title/art/`, and `ui/common/logo.webp`, (logo, animals, loading picture) are generated by `tools/concept_art/logo.py` and `title.py`: change them there.
- Pages of the main menu extend `MenuPage` and open with `Match.open_page()`, over the menu or the pause menu; it handles devices, focus, Back and fading. Options that count for the whole game are statics in `GameOptions`, saved by `Match.save_settings()`; effects must respect them (screen shake).
- Animals are called what they are ("Black Rhino"), never by a nickname. Only the guests (Sammy, Toast, Gnocci, Huss) have names; see `FighterData.is_guest()`.
- The field guide shows a real `Fighter` (`GuideStage`), so new moves appear there by themselves. Its texts (`latin_name`, `home`, `wild_note`) are in `WILD` in `tools/game_art/cast.py`: natural history there has to be true.
- The game was called "Animal Fight" before; `GameOptions.adopt()` takes the settings along from the folder with the old name. Keep the bundle ids, the web address, and the online topic and keys (`net/room_code.gd`, `net/web_page.gd`) as they are.
- Pictures: `<name>_head.webp` and `<name>_hero.webp` are rendered by `tools/concept_art/portraits.py`; `<stage>_picture.webp` are screenshots of the stages.
- Everything in `fighters/roster/`, `stages/amazon/art` and the scenes and art of the other eight stages (not their hazard scripts) is generated by `tools/game_art/` (see its README): change moves, stats, layouts and meshes there and export again.
- Tests measure with the fighters in `tests/fixtures/` (Cat has Mario's stats), so tuning the roster doesn't break them. Don't use those in the game.
- Unshaded painted shaders must write `OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2))` to `ALBEDO`: vertex colours are sRGB.
- Models are visual only. `KeyframedFighterModel` places one-shot clips by state frame (move frame f = clip frame f). Never read animation state in gameplay. Props and effects of a move are `MoveVisual` nodes beside the model, listed in `tools/game_art/visuals.py`: placed by state frame too, no timers or tweens. `VineVisual` is one that hangs from a fixed spot and follows a hand.
- Reactions (`match/effects/`, `BodySquash`, `FighterEyes`, `ShieldBubble`, HUD) never touch the simulation. What happens once comes from `Fighter.hit_taken`/`knocked_out`, never from comparing percent or falls; what lasts is derived from the state each tick. `Fighter.arriving`/`cheering` are set from the phase for the models and not saved.
- Sounds go through `Sounds` (`audio/sounds.gd`), whose static methods do nothing when there's no `Match`. A new effect is a file in `audio/sfx/`, made by `tools/audio/build_sfx.py`, with its loudness in `Sounds._LEVELS`; a new animal needs a `voice_<folder>.ogg`. Fights are listened to by `FightSounds`, with the same rules as other reactions. Buttons and focus are heard by themselves: only call `Sounds.move()`, `confirm()` or `back()` for menu steps that have neither.
- Music is found by name in `audio/music/` (a stage's theme is `stage_<folder>`) and made by `tools/audio/build_music.py`: change loops there. Which track is on follows from the open menus and the stage (`Match._choose_music()`). It's CC BY: every piece has to be in `CreditsScreen._MUSIC`.
- New sprites go into `tools/concept_art/effects.py` (`ship`), then into `EffectSprites.TILES`. Don't add particle nodes: everything goes through `EffectSprites`, one draw call. Every animal has a trinket in it, a `fidget` and a `flourish` in `moods.py`, and a dance. No comic lettering and no symbols for eyes: reactions are acted by the bodies.
- The campaign is called "Campaign" on screen and `Journey` in code and saved settings. Its route and starters live in `journey/journey.tres`. Keep each animal and stage listed once. `JourneyProgress.is_unlocked()` gates local choices, including Random. Never filter remote opponents or the field guide. Save wins when the simulation ends, before the results delay.
- Read `Match.setup` for an active offline fight. The campaign uses its own slots and rules so saving Options preserves the select screen. Training shares its slots with the pause menu. Online rounds clear the setup.
- A first win in the campaign (`Match.first_win`) goes from the results to `RecruitScreen`, made by `Match.open_recruit()` and freed by `_close_results()`. Its steps are cues in seconds, tied to the beats of the victory music; keep it under 5 seconds and skippable.
- Every animal needs a `dance` (`tools/game_art/dances.py`): 8 beats of 28 frames, a loop. After changing it, or `moods.py`, run `clips.py`. Dances follow `Sounds.beat()`: with another victory track, change `Sounds.VICTORY_TEMPO` (its first beat has to be at its start).
- The select screen leans like the logo (`Look.LEAN`): tiles in a `LeanGrid`, words in a `LeanBox`, large buttons as `SlantButton`. Leaning tiles overlap as rectangles, so set their focus neighbours by hand (`SelectScreen._link()`). It has no way to other modes: those are in the main menu.
- The bars for power, speed, weight, reach and air come from `FighterRating`, which measures stats and moves against the roster. Never type ratings in.
- An animal on a menu is a `LivingAnimal`, or a real `Fighter` if it has to do moves (`GuideStage`); both light it with `AnimalWorld`.
- Static typing everywhere; tabs; `##` doc comments on public API. Avoid naming enums after
  native classes (e.g. `Button`): GDScript rejects it.
- Commit `*.uid` files; `.godot/` and `build/` are ignored.
