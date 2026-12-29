"""What the guests' moves show besides the fighter: props, effects and another body. Read by export.py.
A visual: dict(name, slot, frames (first, last), at: frame -> (x, y, z, pitch, yaw, roll, size) in units from the feet, and what hangs below it:
glb='ball' (a prop), model='mog' (a rigged body), or shader='waves', quad=(w, h), left=True (the quad starts at its left edge), set=dict(parameters)."""
import importlib, numpy as np
from common import S, C
ease = lambda f, a, b: (lambda t: t*t*(3-2*t))(float(np.clip((f-a)/(b-a), 0, 1)))
pop = lambda f, a, n=5: (lambda t: 1+2.7*(t-1)**3+1.7*(t-1)**2 if t > 0 else 0.)(float(np.clip((f-a)/n, 0, 1)))                                     # grows past its size and settles
mix = lambda a, b, w: tuple(p*(1-w)+q*w for p, q in zip(a, b))
def bone(n):
    r = importlib.import_module(n+'_moves').animate(); return lambda slot, f, b, off=(0,0,0): tuple(r.tip(slot, f, b, off)*10)
def sammy():
    at = bone('sammy'); mouth = lambda f: at('up_special', f, 'jaw', BITE)
    def ball(f):
        if f <= 4: p = mouth(f)
        elif f < 23: t = (f-4)/19; far = (10+4*S(t/2), 30, 0); p = mix(mix(mouth(4), far, ease(f, 4, 12)), mouth(f), ease(f, 12, 23))
        else: p = mouth(f)
        return (*p, 0, 0, -23*f if f < 23 else 0, 1-ease(f, 40, 44))
    m = at('neutral_special', 15, 'jaw', BITE)
    return [dict(name='Rings', slot='neutral_special', frames=(14, 30), at=lambda f: (m[0]-1, m[1]+.6, 4, 4, 0, 0, 1), shader='waves', quad=(3.5, 3.5), left=True, set=dict(half_angle=.50)),
            dict(name='Ball', slot='up_special', frames=(1, 44), at=ball, glb='ball', on_body=True)], []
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
            dict(name='Drain', slot='neutral_special', frames=(21, 66), at=lambda f: (0,0,0,0,0,0,1), screen='drain', turns=False),
            dict(name='Rush', slot='up_special', frames=(13, 27), at=lambda f: (-17, 7.7, 3, 0, 0, 0, 1), shader='dash', quad=(3.4, 1.5), aims=True)], \
           [dict(name='drop', glb='drop', follows_path=True, drop_color=(.36,.19,.08), drop_size=.10)]
def huss():
    at = bone('huss'); top = lambda f: at('up_special', f, 'tail5', (0,.0,0))
    return [dict(name='Star', slot='neutral_special', frames=(43, 60), at=lambda f: (0, 8.5, -7, 0, 0, 0, 1), shader='rays', quad=(4.6, 4.6), turns=False, set=dict(color=(1.,.80,.20,1), color_two=(1.,.95,.72,1), rays=13., opening=.16, closing=.5)),
            dict(name='Rotor', slot='up_special', frames=(6, 52), at=lambda f: (*top(f), 0, 0, -78, .35+.65*ease(f, 6, 12)), shader='rotor', quad=(1.9, 1.9), on_body=True)], []
ALL = dict(sammy=sammy, toast=toast, gnocci=gnocci, huss=huss)
def of(n): return ALL[n]() if n in ALL else ([], [])
