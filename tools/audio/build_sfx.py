"""Makes audio/sfx/ and audio/SOURCES.md from CC0 sounds: two npm packages, game-sound-effects and sfx-brain-kit, and single files.
Run: python3 tools/audio/build_sfx.py (needs numpy, and ffmpeg with libvorbis; downloads 65 MB). Change sounds here, not in audio/sfx/."""
import hashlib, io, pathlib, subprocess, tarfile, tempfile, urllib.request
import numpy as np

PACKAGES = {"game-sound-effects": "0.2.6", "sfx-brain-kit": "1.0.1"}
# Single files: name: (address, page with the licence, author).
FILES = {
    "file:some animal noise": ("https://opengameart.org/sites/default/files/some%20animal%20noise.wav", "https://opengameart.org/content/some-animal-noise", "OpenGameArt"),
    # Freesound's previews: the originals need an account.
    "file:monkey scream": ("https://cdn.freesound.org/previews/219/219816_4092545-hq.mp3", "https://freesound.org/s/219816/", "Freesound"),
    "file:Ratites - Cassowary; Grunts": ("https://cdn.freesound.org/previews/867/867853_15895934-hq.mp3", "https://freesound.org/s/867853/", "Freesound"),
}
RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "audio"
P, S, O, F, R, I, J = "impact-sounds/", "sci-fi-sounds/", "opengameart/", "freesound/", "rpg-audio/", "interface-sounds/", "music-jingles/"

# name: (what it is, stands in for something else?, [(source, pitch, start, length), ...]). Start and length are in
# seconds of the source; pitch also changes the speed. Several sources are mixed.
SOUNDS = {
    "hit_light": ("Light hit", "", [(P+"impactPunch_medium_001", 1.15, 0, 1)]),
    "hit_heavy": ("Heavy hit", "", [(P+"impactPunch_heavy_000", .9, 0, 1), (O+"slap-1", .8, 0, 1)]),
    "slam": ("Ground slam", "", [(O+"ground_slam-1", .85, 0, 1), (P+"impactSoft_heavy_000", .8, 0, 1)]),
    "shield_hit": ("Shield hit", "", [(S+"forceField_002", 1.5, .05, .6), (P+"impactPlate_light_000", 1, 0, 1)]),
    "shield_break": ("Shield break", "", [(P+"impactGlass_heavy_001", .8, 0, 1), (P+"impactGlass_medium_000", 1, 0, 1), (S+"forceField_001", .8, 0, 1)]),
    "land": ("Landing thud", "", [(P+"impactSoft_medium_001", 1, 0, 1), (P+"footstep_grass_000", .9, 0, 1)]),
    "dodge": ("Dodge", "", [(R+"cloth3", 1.2, 0, .5)]),
    "voice_tiger": ("Tiger", "", [(O+"roar-1", 1, 0, 2)]),
    "voice_puma": ("Puma", "a cat, pitched down", [(O+"cat-3", .65, .5, 1.1)]),
    "voice_rhino": ("Rhino", "a pig, pitched down", [(F+"pig-2", .6, 0, .85)]),
    "voice_croc": ("Crocodile", "a zombie growl, pitched down", [(O+"zombie-2", .75, 0, 1.3)]),
    "voice_wolverine": ("Wolverine", "a roar, pitched up", [(O+"roar-4", 1.35, 0, 1)]),
    "voice_grizzly": ("Grizzly", "a roar, pitched down", [(O+"roar-3", .85, 0, 1.6)]),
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
}


# Mixed in numpy, with levels and delays: name: (what it is, [(source, pitch, gain, delay[, start, length]), ...]). Start and
# length are in seconds of the source. A name without a folder is a sound of sfx-brain-kit, one with "file:" is in FILES.
MIXES = {
    "swing": ("Swing whoosh", [("swish-medium", .9, 1, 0)]),
    "knockout": ("Knockout blast", [("boom-hit-strong", 1, 1, 0), ("impact-heavy-hard", 1.3, .8, 0), (O+"ground_slam-5", .9, .5, 0)]),
    "special": ("Projectile / special whoosh", [("zip-out-hard", .8, 1, 0)]),
    "jump": ("Jump", [("swish-soft", 1.35, 1, 0)]),
    "countdown": ("Countdown", [(O+"drum-2", 1, 1, 0)]),
    "go": ("Go! / Game!: a tiger's roar and a drum", [(O+"roar-1", 1.05, 1, 0, 0, 1.5), ("cinematic-drum-big", 1.3, .8, 0, 0, 1.6)]),
    "start": ("Tap to start: the tiger roars, the eagle answers", [("boom-hit-strong", .9, .9, 0), (O+"roar-3", 1, 1, .02, 0, 1.6), (O+"seagull-4", 1.05, .55, .5, 0, 1)]),
    "voice_chimp": ("Chimp (the source says monkey)", [("file:monkey scream", 1.15, 1, 0, 1.15, 2.3)]),
    "voice_cassowary": ("Cassowary", [("file:Ratites - Cassowary; Grunts", 1, 1, 0, .08, .62)]),
    "voice_kangaroo": ("Kangaroo (the source doesn't say which animal it is)", [("file:some animal noise", 1, 1, 0, 0, 1.5)]),
    "voice_gorilla": ("Gorilla: beats its chest", "chest_beat"),
}


def fade(x, start=.003, end=.04):
    x = x.copy(); i, j = int(start*RATE), min(int(end*RATE), len(x)//2)
    x[:i] *= np.linspace(0, 1, i); x[-j:] *= np.linspace(1, 0, j)
    return x


def clip(folder, source, pitch, gain, start=0, length=9):
    path = folder / source.replace(":", "_") if source in FILES else folder / f"game-sound-effects/package/public/sounds/{source}.mp3" if "/" in source else next(folder.glob(f"sfx-brain-kit/package/audio/*/{source}.wav"))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], check=True, capture_output=True).stdout
    x = np.frombuffer(raw, "f4").astype(float)[int(start*RATE):int((start+length)*RATE)]
    x = np.interp(np.arange(0, len(x)-1, pitch), np.arange(len(x)), x)
    return fade(x/abs(x).max()*gain)


def chest_beat():
    """Ten hollow poks of a cupped hand, swelling and dying away."""
    rng = np.random.default_rng(7)
    def beat(gain, f):
        t = np.arange(int(.13*RATE))/RATE
        return gain*(np.sin(2*np.pi*(f*t+1.2*np.exp(-t*60)))*np.exp(-t*34)+.5*np.sin(2*np.pi*f*2.7*t)*np.exp(-t*60)+.25*rng.normal(size=len(t))*np.exp(-t*220))
    return [(beat(.55+.45*np.sin(np.pi*(i+1)/11), 150+(i % 2)*22), .085*i) for i in range(10)]


def make_mix(folder, name, parts):
    parts = chest_beat() if parts == "chest_beat" else [(clip(folder, source, pitch, gain, *cut), delay) for source, pitch, gain, delay, *cut in parts]
    out = np.zeros(max(int(delay*RATE)+len(x) for x, delay in parts))
    for x, delay in parts: out[int(delay*RATE):][:len(x)] += x
    out = fade(out); out *= 10**(-3/20)/abs(out).max()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT / "sfx" / f"{name}.ogg")], input=out.astype("f4").tobytes(), check=True)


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
    hashes = {}
    with tempfile.TemporaryDirectory() as temp:
        folder = pathlib.Path(temp)
        for package, version in PACKAGES.items():
            data = urllib.request.urlopen(f"https://registry.npmjs.org/{package}/-/{package}-{version}.tgz").read()
            hashes[package] = hashlib.sha256(data).hexdigest()
            tarfile.open(fileobj=io.BytesIO(data)).extractall(folder / package, filter="data")
        for name, (address, _, _) in FILES.items():
            data = urllib.request.urlopen(urllib.request.Request(address, headers={"User-Agent": "build-sfx/1.0"})).read()
            hashes[name] = hashlib.sha256(data).hexdigest()
            (folder / name.replace(":", "_")).write_bytes(data)
        for name, (_, _, parts) in SOUNDS.items(): make(folder / "game-sound-effects/package/public/sounds", name, parts)
        for name, (_, parts) in MIXES.items(): make_mix(folder, name, parts)
    author = lambda s: FILES[s][2] if s in FILES else "SFX Kit by Wyzowl" if "/" not in s else "OpenGameArt" if s.startswith(O) else "Freesound (FSD50K)" if s.startswith(F) else "Kenney"
    made_from = lambda parts: "made by the script" if isinstance(parts, str) else ", ".join(f"`{p[0]}` ({author(p[0])})" for p in parts)
    everything = {**SOUNDS, **{name: (what, "", parts) for name, (what, parts) in MIXES.items()}}
    rows = [f"| `{name}` | {what} | {made_from(parts)} | {stand} |" for name, (what, stand, parts) in sorted(everything.items())]
    packages = "\n".join(f"- [{p} {v}](https://www.npmjs.com/package/{p}/v/{v}), SHA-256 of the package: `{hashes[p]}`" for p, v in PACKAGES.items())
    files = "\n".join(f"- [{n[5:]}]({page}), SHA-256: `{hashes[n]}`" for n, (_, page, _) in FILES.items())
    (OUT / "SOURCES.md").write_text(f"""# Where the sounds come from

Generated by `tools/audio/build_sfx.py`: change it there.

{packages}
{files}

Their pages say that all of it is [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/): free to use, also commercially, without credit.
They are by [Kenney](https://kenney.nl), by authors on OpenGameArt and Freesound, and from the SFX Kit by Wyzowl.

| File | Sound | Made from | Stands in: really |
|---|---|---|---|
""" + "\n".join(rows) + "\n")


if __name__ == "__main__":
    main()
