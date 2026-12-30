"""Makes audio/sfx/ and audio/SOURCES.md from the CC0 sounds in the npm package game-sound-effects.
Run: python3 tools/audio/build_sfx.py (needs ffmpeg with libvorbis; downloads 40 MB). Change sounds here, not in audio/sfx/."""
import hashlib, io, pathlib, subprocess, tarfile, tempfile, urllib.request

VERSION = "0.2.6"
URL = f"https://registry.npmjs.org/game-sound-effects/-/game-sound-effects-{VERSION}.tgz"
OUT = pathlib.Path(__file__).resolve().parents[2] / "audio"
P, S, O, F, R, I, J = "impact-sounds/", "sci-fi-sounds/", "opengameart/", "freesound/", "rpg-audio/", "interface-sounds/", "music-jingles/"

# name: (what it is, stands in for something else?, [(source, pitch, start, length), ...]). Start and length are in
# seconds of the source; pitch also changes the speed. Several sources are mixed.
SOUNDS = {
    "swing": ("Swing whoosh", "", [(O+"whoosh-4", 1.3, 0, .45)]),
    "hit_light": ("Light hit", "", [(P+"impactPunch_medium_001", 1.15, 0, 1)]),
    "hit_heavy": ("Heavy hit", "", [(P+"impactPunch_heavy_000", .9, 0, 1), (O+"slap-1", .8, 0, 1)]),
    "slam": ("Ground slam", "", [(O+"ground_slam-1", .85, 0, 1), (P+"impactSoft_heavy_000", .8, 0, 1)]),
    "shield_hit": ("Shield hit", "", [(S+"forceField_002", 1.5, .05, .6), (P+"impactPlate_light_000", 1, 0, 1)]),
    "shield_break": ("Shield break", "", [(P+"impactGlass_heavy_001", .8, 0, 1), (P+"impactGlass_medium_000", 1, 0, 1), (S+"forceField_001", .8, 0, 1)]),
    "knockout": ("Knockout blast", "", [(S+"explosionCrunch_000", .9, 0, 2), (S+"lowFrequency_explosion_000", 1, 0, 2)]),
    "special": ("Projectile / special whoosh", "", [(O+"whoosh-4", .8, 0, 1), (O+"magic-2", 1.2, 0, .8)]),
    "jump": ("Jump", "", [(O+"whoosh-5", 1, 0, 1), (R+"cloth1", 1.3, 0, .4)]),
    "land": ("Landing thud", "", [(P+"impactSoft_medium_001", 1, 0, 1), (P+"footstep_grass_000", .9, 0, 1)]),
    "dodge": ("Dodge", "", [(R+"cloth3", 1.2, 0, .5)]),
    "voice_gorilla": ("Gorilla", "a monkey, pitched down", [(F+"monkey-1", .55, 1.2, .9)]),
    "voice_tiger": ("Tiger", "", [(O+"roar-1", 1, 0, 2)]),
    "voice_puma": ("Puma", "a cat, pitched down", [(O+"cat-3", .65, .5, 1.1)]),
    "voice_rhino": ("Rhino", "a pig, pitched down", [(F+"pig-2", .6, 0, .85)]),
    "voice_croc": ("Crocodile", "a zombie growl, pitched down", [(O+"zombie-2", .75, 0, 1.3)]),
    "voice_wolverine": ("Wolverine", "a roar, pitched up", [(O+"roar-4", 1.35, 0, 1)]),
    "voice_grizzly": ("Grizzly", "a roar, pitched down", [(O+"roar-3", .85, 0, 1.6)]),
    "voice_chimp": ("Chimp", "", [(F+"monkey-1", 1, 1.2, 1.4)]),
    "voice_kangaroo": ("Kangaroo", "a breath, pitched down", [(O+"breath-1", .65, 0, 1)]),
    "voice_cassowary": ("Cassowary", "an owl's hoot, pitched far down", [(F+"owl-2", .35, .2, .65)]),
    "voice_eagle": ("Golden eagle", "a seagull, pitched up", [(O+"seagull-4", 1.15, 0, 1)]),
    "voice_cobra": ("King cobra", "", [(O+"hiss-1", .7, 0, 1)]),
    "voice_sammy": ("Sammy", "", [(O+"dog-1", 1, 0, 1)]),
    "voice_toast": ("Toast", "", [(O+"cat-2", .9, 0, 1.4)]),
    "voice_gnocci": ("Gnocci", "", [(O+"cat-1", 1, 0, 1)]),
    "voice_huss": ("HussHussHuss", "a pig's squeal, pitched far up", [(F+"pig-4", 2.2, 0, .9)]),
    "hazard_warning": ("Hazard warning rumble (1.75 s, like the warning)", "", [(S+"spaceEngineLow_000", .8, 0, 1.4)]),
    "hazard_strike": ("Hazard strike", "", [(S+"explosionCrunch_001", .9, 0, 1.3), (O+"ground_slam-1", .8, 0, 1)]),
    "menu_move": ("Menu: move", "", [(I+"select_002", 1, 0, 1)]),
    "menu_confirm": ("Menu: confirm (lower the pitch for back)", "", [(I+"confirmation_001", 1.2, 0, 1)]),
    "countdown": ("Countdown", "", [(P+"impactBell_heavy_000", 1, 0, .6)]),
    "go": ("Go! / Game!", "", [(J+"jingles_HIT11", 1, 0, 1)]),
}


def ffmpeg(*args):
    return subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", *args], check=True, capture_output=True, text=True).stderr


def make(sounds, name, parts):
    inputs, chains = [], []
    for i, (source, pitch, start, length) in enumerate(parts):
        inputs += ["-i", str(sounds / f"{source}.mp3")]
        # Short fades, so that a cut never clicks. areverse finds the end whatever the length.
        chains.append(f"[{i}]aresample=44100,aformat=channel_layouts=mono,atrim={start}:{start+length},asetpts=PTS-STARTPTS,"
                      f"asetrate={round(44100*pitch)},aresample=44100,afade=d={.4 if name == 'hazard_warning' else .003},"
                      f"areverse,afade=d={.25 if name == 'hazard_warning' else .05},areverse[a{i}]")
    mix = ";".join(chains) + ";" + "".join(f"[a{i}]" for i in range(len(parts))) + f"amix={len(parts)}:duration=longest:normalize=0"
    # Measuring clips at 0 dB, so do it 20 dB lower and undo it.
    peak = float(ffmpeg(*inputs, "-filter_complex", mix+",volume=-20dB,volumedetect", "-f", "null", "-").split("max_volume: ")[1].split(" dB")[0])+20
    ffmpeg("-y", *inputs, "-filter_complex", f"{mix},volume={-3-peak}dB", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
           "-c:a", "libvorbis", "-q:a", "4", str(OUT / "sfx" / f"{name}.ogg"))


def main():
    (OUT / "sfx").mkdir(parents=True, exist_ok=True)
    data = urllib.request.urlopen(URL).read()
    with tempfile.TemporaryDirectory() as folder:
        tarfile.open(fileobj=io.BytesIO(data)).extractall(folder, filter="data")
        for name, (_, _, parts) in SOUNDS.items():
            make(pathlib.Path(folder) / "package/public/sounds", name, parts)
    author = lambda s: "Kenney" if not s.startswith((O, F)) else "OpenGameArt" if s.startswith(O) else "Freesound (FSD50K)"
    rows = [f"| `{n}` | {what} | {', '.join(f'`{s}` ({author(s)})' for s, *_ in parts)} | {stand} |" for n, (what, stand, parts) in SOUNDS.items()]
    (OUT / "SOURCES.md").write_text(f"""# Where the sounds come from

Generated by `tools/audio/build_sfx.py`: change it there.

Everything in `sfx/` is made from [game-sound-effects {VERSION}](https://www.npmjs.com/package/game-sound-effects/v/{VERSION})
(SHA-256 of the package: `{hashlib.sha256(data).hexdigest()}`).
Its README says that all its sounds are [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/): free to use, also commercially,
without credit. They are by [Kenney](https://kenney.nl) and by authors on OpenGameArt and Freesound.

| File | Sound | Made from | Stands in: really |
|---|---|---|---|
""" + "\n".join(rows) + "\n")


if __name__ == "__main__":
    main()
