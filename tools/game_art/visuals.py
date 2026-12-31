"""What the guests' moves show besides the fighter: props, effects and another body. Read by export.py.
A visual: dict(name, slot, frames (first, last), at: frame -> (x, y, z, pitch, yaw, roll, size) in units from the feet, and what hangs below it:
glb='frisbee' (a prop), glb='vine' with vine=dict(hands, palm, grab_frame, let_go_frame, length, clearance) (held and bent, see VineVisual; at is where it hangs from), model='mog' (a rigged body), or shader='waves', quad=(w, h), left=True (the quad starts at its left edge), set=dict(parameters)."""
import importlib, numpy as np
from common import S, C
from scipy.spatial.transform import Rotation as Ro
ease = lambda f, a, b: (lambda t: t*t*(3-2*t))(float(np.clip((f-a)/(b-a), 0, 1)))
pop = lambda f, a, n=5: (lambda t: 1+2.7*(t-1)**3+1.7*(t-1)**2 if t > 0 else 0.)(float(np.clip((f-a)/n, 0, 1)))                                     # grows past its size and settles
mix = lambda a, b, w: tuple(p*(1-w)+q*w for p, q in zip(a, b))
def bone(n):
    r = importlib.import_module(n+'_moves').animate(); return lambda slot, f, b, off=(0,0,0): tuple(r.tip(slot, f, b, off)*10)
def sammy():
    at = bone('sammy'); mouth = lambda f: at('up_special', f, 'jaw', BITE)
    def frisbee(f):
        """Sails above him all the way up, until he has it by the rim."""
        bite = np.array(mouth(f))+(1.9,.3,0); w = ease(f, 13, 23); sky = np.array((5+7*ease(f, 1, 12), 20+6*ease(f, 1, 11), 0)); p = sky*(1-w)+bite*w
        turn = Ro.from_euler('zx', (12+4*w, 24*(1-w)), degrees=True)*Ro.from_euler('y', -34*min(f, 23), degrees=True); yaw, pitch, roll = turn.as_euler('YZX', degrees=True)
        return (*map(float, p), float(pitch), float(yaw), float(roll), pop(f, 0, 5) if f < 40 else 1-ease(f, 40, 44))
    m = at('neutral_special', 15, 'jaw', BITE)
    return [dict(name='Rings', slot='neutral_special', frames=(14, 30), at=lambda f: (m[0]-1, m[1]+.6, 4, 4, 0, 0, 1), shader='waves', quad=(3.5, 3.5), left=True, set=dict(half_angle=.50)),
            dict(name='Frisbee', slot='up_special', frames=(1, 44), at=frisbee, glb='frisbee', on_body=True),
            dict(name='Bone', slot='forward_smash', frames=(1, 15), at=lambda f: (*at('forward_smash', f, 'jaw', (.52,-.04,0)), 0, 90, 0, pop(f, 0, 4)), glb='bone', on_body=True)], \
           [dict(name='bone', glb='bone', tumble=(0,0,-30), bursts=False)]
BITE = (.47, -.03, 0)                                                                    # from the hinge of the jaw to between the front teeth
def toast():
    return [dict(name='Toaster', slot='up_special', frames=(1, 24), at=lambda f: (3.8, -.8*(5 < f <= 8), 0, 0, 90+5*S(f/3)*(f > 8)*(1-ease(f, 9, 18)), 0, 1.2*pop(f, 0, 4)*(1-ease(f, 17, 24))), glb='toaster', stays=True, on_body=True),
            dict(name='Swirl', slot='neutral_special', frames=(9, 47), at=lambda f: (0, 11.4, 6, 0, 0, 0, .55+.5*ease(f, 9, 36)), shader='swirl', quad=(2.3, 2.3))], \
           [dict(name='pat', glb='pat', tumble=(0,0,-17), drop_color=(1.,.88,.42), drop_size=.15)]
def gnocci():
    at = bone('gnocci'); cup = lambda f: at('refill', f, 'cup', (0,.22,0))
    def pot(f):
        c = cup(f); w = ease(f, 8, 13)*(1-ease(f, 31, 36)); return (c[0]+2.9+1.5*(1-w), c[1]+1.9+2.2*(1-w), c[2]-.4, 62*w, 180, 0, .9*pop(f, 2, 5)*(1-ease(f, 37, 42)))
    def pour(f): c = cup(f); return (c[0]+.3, c[1]+2.2, c[2]-.2, 0, 0, 0, .8)
    beat = lambda f: 1+.05*(f == 37)
    return [dict(name='Pot', slot='refill', frames=(2, 42), at=pot, glb='pot', on_body=True), dict(name='Stream', slot='refill', frames=(13, 31), at=pour, glb='stream', on_body=True),
            dict(name='Mog', slot='neutral_special', frames=(27, 63), at=lambda f: (0, 0, 6, 0, -90, 0, 1.12*pop(f, 25, 6)*beat(f)*(1-.65*ease(f, 58, 63))), model='mog', turns=False, replaces_body=True),
            dict(name='Rays', slot='neutral_special', frames=(27, 63), at=lambda f: (0, 13, -9, 0, 0, 0, .55+.45*ease(f, 34, 38)), shader='rays', quad=(8.4, 8.4), turns=False, set=dict(color=(1,1,1,1), color_two=(.58,.58,.58,1), rays=16., opening=.18, closing=.15)),
            dict(name='DriveBy', slot='dash_attack', frames=(4, 32), at=lambda f: (0, 0, 6, 0, -90, 0, pop(f, 2, 6)*(1-.65*ease(f, 28, 32))), model='driveby', turns=False, replaces_body=True),
            dict(name='Passing', slot='dash_attack', frames=(4, 24), at=lambda f: (-17, 9.5, -3, 0, 0, 0, 1), shader='dash', quad=(3.8, 1.9), set=dict(color=(1,1,1,1), color_two=(.35,.52,.86,1))),
            dict(name='Drain', slot='neutral_special', frames=(21, 66), at=lambda f: (0,0,0,0,0,0,1), screen='drain', turns=False),
            dict(name='Rush', slot='up_special', frames=(13, 27), at=lambda f: (-17, 7.7, 3, 0, 0, 0, 1), shader='dash', quad=(3.4, 1.5), aims=True)], \
           [dict(name='drop', glb='drop', follows_path=True, drop_color=(.36,.19,.08), drop_size=.10)]
def huss():
    at = bone('huss'); top = lambda f: at('up_special', f, 'tail5', (0,.0,0))
    return [dict(name='Star', slot='neutral_special', frames=(43, 60), at=lambda f: (0, 8.5, -7, 0, 0, 0, 1), shader='rays', quad=(4.6, 4.6), turns=False, set=dict(color=(1.,.80,.20,1), color_two=(1.,.95,.72,1), rays=13., opening=.16, closing=.5)),
            dict(name='Rotor', slot='up_special', frames=(6, 52), at=lambda f: (*top(f), 0, 0, -78, .35+.65*ease(f, 6, 12)), shader='rotor', quad=(1.9, 1.9), on_body=True)], []
quake = lambda name, slot, at, n=16, w=6., h=1.1, **k: dict(name=name, slot=slot, frames=(at, at+n), at=lambda f: (0, h*5-.6, 7, 0, 0, 0, 1), shader='quake', quad=(w, h), stays=True, turns=False, set=dict(aspect=round(w/2/h, 2), **k))
def gorilla():
    ring = lambda i, f0, sg: dict(name=f'Drum{i}{"AB"[sg < 0]}', slot='neutral_special', frames=(f0, f0+11), at=lambda f: (1*sg, 17, 5, 0, 0 if sg > 0 else 180, 0, 1), shader='waves', quad=(2.1, 2.1), left=True, set=dict(color=(1.,.97,.88,1), edge_color=(.40,.36,.42,1), half_angle=.72))
    return [ring(i, f, sg) for i, f in enumerate((11, 23, 35)) for sg in (1, -1)]+[quake('Quake', 'down_special', 20, 24, 6.4, 1.3, crest=.20)], []
def cobra(): return [], [dict(name='venom', glb='venom', follows_path=True, drop_color=(.72,.86,.20), drop_size=.10), dict(name='skin', glb='skin', drop_color=(.90,.84,.66), drop_size=.16)]
def cassowary():
    return [dict(name=f'Boom{i+1}', slot='neutral_special', frames=(f, f+20+4*i), at=lambda f, h=h: (0, h*5-.3, 7, 0, 0, 0, 1), shader='ripple', quad=(w, h), stays=True, turns=False, set=dict(arcs=float(i+2), thickness=.075+.012*i, **(dict(color=(1.,.80,.62,1), color_two=(.78,.16,.12,1)) if i == 2 else {})))
            for i, (f, w, h) in enumerate(((12,3.4,1.0), (62,5.0,1.5), (112,7.0,2.3)))], []
def tiger():
    ring = lambda i, f0: dict(name=f'Roar{i}', slot='neutral_special', frames=(f0, f0+13), at=lambda f: (13, 11.4, 5, 3, 0, 0, 1), shader='waves', quad=(2.8, 2.8), left=True, set=dict(color=(1.,.93,.70,1), edge_color=(.85,.36,.08,1), half_angle=.62))
    return [ring(i, f) for i, f in enumerate((14, 19, 24))]+[dict(name='Spear', slot='down_special', frames=(18, 30), at=lambda f: (-9, 16.5, -3, -58, 0, 0, 1), shader='dash', quad=(2.6, 1.3), turns=True)], []
def puma():
    return [dict(name='Passing', slot='side_special', frames=(9, 21), at=lambda f: (-13, 6.0, 3, 0, 0, 0, 1), shader='dash', quad=(3.2, 1.0)), dict(name='Cut', slot='side_special', frames=(21, 31), at=lambda f: (-17, 7.5, 7, 0, 0, 0, 1), shader='slash', quad=(4.4, 2.0), stays=True)], []
CLOUD = dict(color=(.93,.82,.60,1), color_two=(.55,.38,.22,1))
def rhino(): return [], [dict(name='dust', shader='cloud', quad=(1.35, 1.15), lasts=70, drop_color=(.86,.73,.50), drop_size=.18, set=dict(**CLOUD, turns=-5., puffs=8., squash=.9, closing=.35))]
def wolverine():
    return [dict(name='Fury', slot='down_special', frames=(24, 40), at=lambda f: (0, 8, -7, 0, 0, 0, 1), shader='rays', quad=(4.6, 4.6), turns=False, set=dict(color=(.86,.10,.05,1), color_two=(1.,.55,.18,1), rays=15., opening=.16, closing=.5))], [dict(name='musk', shader='cloud', quad=(2.1, 2.1), lasts=150, bursts=False, set=dict(color=(.82,.85,.34,.92), color_two=(.44,.52,.16,.92), turns=1.6, puffs=10., opening=.07, closing=.16))]
def grizzly():
    at = bone('grizzly'); paw = lambda f: at('neutral_special', f, 'handR', (.06,-.02,0))
    def fish(f):                                                                             # comes out of nowhere in particular, tail first and furious
        p = paw(f); w = 24*S(f/5); return (p[0]+1.2, p[1]+1.6, p[2]+.6, 60+w-(f > 18)*30, 0, 0, pop(f, 9, 4))
    return [dict(name='Catch', slot='neutral_special', frames=(10, 22), at=fish, glb='fish', on_body=True),
            dict(name='Crash', slot='side_special', frames=(26, 48), at=lambda f: (13, 1.35*5-.6, 7, 0, 0, 0, 1), shader='quake', quad=(5.2, 1.35), stays=True, turns=False, set=dict(aspect=1.93, crest=.18)),
            dict(name='Doze', slot='down_special', frames=(30, 69), at=lambda f: (11, 20, 6, 0, 0, 0, 1), shader='doze', quad=(1.7, 2.2), left=True, turns=False)], \
           [dict(name='fish', glb='fish', tumble=(0,0,-14), drop_color=(.86,.93,.96), drop_size=.12)]
PALM = np.array((.05, -.03, 0))
def chimp():
    at = bone('chimp'); hand = lambda f: at('neutral_special', f, 'handR', (.05,-.03,0))
    return [dict(name='InHand', slot='neutral_special', frames=(2, 15), at=lambda f: (*hand(f), 0, 0, 30, .95*pop(f, 1, 3)), glb='nut', on_body=True),
            dict(name='Swing', slot='side_special', frames=(1, 44), at=lambda f: (25, 92, 0, 0, 0, 0, 1), glb='vine', stays=True, vine=dict(hands=['handR'], palm=PALM, grab_frame=7, let_go_frame=28, length=88., clearance=4.)),
            dict(name='Climb', slot='up_special', frames=(1, 46), at=lambda f: (5, 118, 0, 0, 0, 0, 1), glb='vine', stays=True, vine=dict(hands=['handR','handL'], palm=PALM, grab_frame=6, let_go_frame=31, length=114.))], [dict(name='nut', glb='nut', tumble=(0,0,-24), drop_color=(.72,.48,.26), drop_size=.12)]
def kangaroo():
    at = bone('kangaroo')
    def junior(f): p = at('down_special', f, 'spine', (.17,-.02,0)); w = ease(f, 3, 8)*(1-ease(f, 31, 38)); u = ease(f, 6, 9)*(1-ease(f, 16, 24)); return (p[0]-1.0-3.4*(1-w)+1.4*u, p[1]-3.6-4.2*(1-w)+2.6*u, .8, -44*w+16*u, 0, 0, 1.12*(.45+.55*w))
    return [dict(name='Junior', slot='down_special', frames=(3, 38), at=junior, model='joey', on_body=True), quake('Thump', 'side_special', 95, 24, 5.4, 1.2, crest=.18)], []
def eagle():
    gust = lambda i, f0, y: dict(name=f'Gust{i}', slot='neutral_special', frames=(f0, f0+14), at=lambda f: (8+2.1*(f-f0), y, 5, 0, 0, 0, .8+.03*(f-f0)), shader='dash', quad=(3.6, 1.7), stays=True)
    return [gust(0, 11, 9.5), gust(1, 15, 6.), gust(2, 25, 9.), gust(3, 29, 6.5), dict(name='Dive', slot='down_special', frames=(18, 34), at=lambda f: (-13, 8., -3, 0, 0, 0, 1), shader='dash', quad=(3.2, 1.3), aims=True)], []
ALL = dict(grizzly=grizzly, chimp=chimp, kangaroo=kangaroo, eagle=eagle, tiger=tiger, puma=puma, rhino=rhino, wolverine=wolverine, gorilla=gorilla, cobra=cobra, cassowary=cassowary, sammy=sammy, toast=toast, gnocci=gnocci, huss=huss)
def of(n): return ALL[n]() if n in ALL else ([], [])
