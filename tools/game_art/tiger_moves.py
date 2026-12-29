"""Symmetry: frame data and performance. Move frame f plays at animation frame f."""
import numpy as np
from rig import Rig
S, C = lambda t: float(np.sin(2*np.pi*t)), lambda t: float(np.cos(2*np.pi*t))
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-1,-.1,.18)), hL=dict(chain=['armL','foreL','handL'], pole=(-1,-.1,.18)), fR=dict(chain=['thighR','shinR','hockR','footR'], pole=(1,.2,.22), hock=True), fL=dict(chain=['thighL','shinL','hockL','footL'], pole=(1,.2,.22), hock=True))
HR, FT = (.50,.23,.30), (-.85,.10,.25)
def limb(n, rest, x, y, z, sg, g, k): o = (x-rest[0], y-rest[1], 0 if z is None else (z-rest[2])*sg); return {n: o, n+'g': g, **{n+a: b for a, b in k.items()}}
R = lambda x, y, z=None, g=0., **k: limb('hR', HR, x, y, z, 1, g, k)
L = lambda x, y, z=None, g=0., **k: limb('hL', HR, x, y, z, -1, g, k)
def H(x, y, z=None, g=0., **k): return {**R(x, y, z, g, **k), **L(x, y, z, g, **k)}
FR = lambda x, y, z=None, g=0., **k: limb('fR', FT, x, y, z, 1, g, k)
FL = lambda x, y, z=None, g=0., **k: limb('fL', FT, x, y, z, -1, g, k)
def F2(x, y, z=None, g=0., **k): return {**FR(x, y, z, g, **k), **FL(x, y, z, g, **k)}
BASE = dict(jaw=13., head=(0,0,0), chest=-1., tail1=(-6,0,0), tail2=(4,0,0), tail3=(4,0,0), tail4=(6,0,0), tail5=(8,0,0))
AIR = dict(hips=10., chest=2., neck=-4, head=(-6,0,0), jaw=8., root=(0,.05,0), **H(.92,.40,.26), **F2(-.98,.14,.24,k=-20), tail1=(8,0,0))
REAR = dict(hips=50., spine=6., chest=2., neck=-26., head=(-26,0,0), root=(-.02,.02,0), tail1=(-52,0,0), tail2=(10,0,0))          # up on the hind legs
HOLD = dict(hips=8., chest=6., neck=4., head=(-6,0,0), jaw=-6., **R(1.05,.72,.26), **L(1.02,.20,.30,g=1.), tail1=(6,0,0))

def moves():
    hb = lambda s, e, x, y, r, dmg, ang=361, bk=20., kg=100., **k: dict(start_frame=s, end_frame=e, offset=(x, y), radius=r, damage=dmg, angle=ang, base_knockback=bk, knockback_growth=kg, **k)
    grab = lambda s, e, x, y, r: dict(start_frame=s, end_frame=e, offset=(x, y), radius=r, grab=True)
    return dict(
        jab=dict(display_name='Paw Swat', total_frames=19, hitboxes=[hb(4,5,15.5,8,4.6,3.5,361,22.,45.)]),
        forward_tilt=dict(display_name='Crescent Claw', total_frames=28, hitboxes=[hb(7,9,17,8.5,5.,9.,361,12.,95.)]),
        up_tilt=dict(display_name='Burning Bright', total_frames=29, hitboxes=[hb(6,10,9,18,6.,7.,92,32.,100.), hb(6,8,13,8,5.,7.,92,32.,100.)]),
        down_tilt=dict(display_name='Ankle Rake', total_frames=21, hitboxes=[hb(5,6,16.5,2.5,4.6,6.,72,38.,55.)]),
        dash_attack=dict(display_name='Forest of the Night', total_frames=37, hitboxes=[hb(7,12,14,7,5.6,9.,55,55.,70.), hb(7,12,5,7,5.4,9.,55,55.,70.)], motion_start=1, motion_end=14, motion_velocity=(2.3,0.)),
        forward_smash=dict(display_name='Fearful Symmetry', total_frames=47, charge_frame=8, hitboxes=[hb(15,17,18,8,6.2,17.,361,28.,98.), hb(15,17,10,9,5.4,15.,361,28.,95.)]),
        up_smash=dict(display_name='Deadly Terrors', total_frames=43, charge_frame=6, hitboxes=[hb(11,14,5,22,6.8,15.,88,32.,96.), hb(11,13,11,9,5.6,15.,88,32.,96.)]),
        down_smash=dict(display_name='Twist the Sinews', total_frames=45, charge_frame=4, hitboxes=[hb(6,8,15.5,3.5,5.4,12.,30,30.,92.), hb(10,12,-16,4,6.,12.,30,30.,92.,reverse=True)]),
        neutral_air=dict(display_name='Cat Scan', total_frames=42, landing_lag=7, autocancel_before=4, autocancel_after=34, hitboxes=[hb(5,8,0,8,10.,8.,361,18.,90.), hb(9,22,0,8,8.6,5.5,361,18.,90.)]),
        forward_air=dict(display_name='Pounce Rake', total_frames=38, landing_lag=10, autocancel_before=4, autocancel_after=32, hitboxes=[hb(10,13,14.5,6.5,5.8,11.,361,20.,95.)]),
        back_air=dict(display_name='Parting Shot', total_frames=36, landing_lag=9, autocancel_before=4, autocancel_after=29, hitboxes=[hb(8,11,-15.5,8,5.6,12.,361,15.,98.,reverse=True)]),
        up_air=dict(display_name='Sky Bite', total_frames=33, landing_lag=7, autocancel_before=4, autocancel_after=27, hitboxes=[hb(7,10,8.5,19,6.6,9.,82,28.,95.)]),
        down_air=dict(display_name='Death From Above', total_frames=44, landing_lag=13, autocancel_before=4, autocancel_after=37, hitboxes=[hb(13,17,8,-1,6.2,13.,275,20.,80.)]),
        up_special=dict(display_name='What the Paw', total_frames=42, landing_lag=20, motion_start=5, motion_end=22, motion_velocity=(.35,2.0), motion_steer=.75, ends_in_helpless=True, ledge_grab_frame=10, reverse_frame=3, hitboxes=[hb(5,20,5,13,7.6,8.,65,55.,75.), hb(5,9,8,6,6.6,8.,65,55.,75.)]),
        grab=dict(display_name='Jaw Clamp', total_frames=34, hitboxes=[grab(6,7,16,8,4.8), grab(6,7,7,8,4.8)]),
        dash_grab=dict(display_name='Running Bite', total_frames=42, motion_start=1, motion_end=9, motion_velocity=(1.7,0.), hitboxes=[grab(9,11,17,7,4.6), grab(9,11,6,7,4.6)]),
        pummel=dict(display_name='Gnaw', total_frames=6, hitboxes=[dict(start_frame=1, end_frame=1, damage=1.2, hitlag_multiplier=1.9)]),
        forward_throw=dict(display_name='Shake and Take', total_frames=36, hitboxes=[hb(15,15,6,8,4,9.,45,58.,62.)]),
        back_throw=dict(display_name='Cast Aside', total_frames=36, hitboxes=[hb(16,16,6,8,4,10.,45,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Toss Up', total_frames=36, hitboxes=[hb(12,12,6,8,4,7.,88,70.,48.)]),
        down_throw=dict(display_name='Pinned', total_frames=38, hitboxes=[hb(18,18,6,8,4,6.,78,62.,40.)]))

def animate(r=None):
    r = r or Rig('tiger', LIMBS, BASE, (-.10,.75,0), tail=['tail1','tail2','tail3','tail4','tail5']); A = r.anim; D = lambda *a, **k: {q: v for d in (*a, k) for q, v in d.items()}
    sway = lambda t, a=1.: {f'tail{i+1}': (BASE[f'tail{i+1}'][0]+a*5*S(t-.09*i), a*(9+3*i)*S(t*1-.12*i+.2), 0) for i in range(5)}
    A('idle', 96, lambda t: D(sway(t), chest=(-1+1.2*S(t),0,0), spine=-.8*S(t+.04), neck=(1.5*S(t-.05),3*S(t+.25),0), head=(-1.6*S(t-.05),4*S(t+.25),0), root=(.010*S(t),-.012+.012*C(t),0), jaw=13+1.2*S(t)), loop=True)
    def walk(t):
        o = {}
        for n, ph, a, up in (('fR',0,.34,.12), ('hR',.25,.34,.14), ('fL',.5,.34,.12), ('hL',.75,.34,.14)):
            u = (t+ph) % 1; st = .60
            if u < st: x, y, k = a*(1-2*u/st), 0, -16*(u/st)
            else: v = (u-st)/(1-st); x, y, k = -a*np.cos(np.pi*v), up*np.sin(np.pi*v), -26*np.sin(np.pi*v)-16*(1-v)
            o[n] = (x, y, 0); o[n+'k'] = k
            if u >= st: o[n+'g'] = 1-.7*np.sin(np.pi*(u-st)/(1-st))
        return D(sway(t), o, root=(0,-.03+.014*C(2*t),0), hips=(1.2*S(2*t),-4*C(t),4*S(t)), spine=(0,3*C(t),0), chest=(-2,5*C(t+.1),-4*S(t+.1)), neck=(-3+2*S(2*t),-3*C(t),0), head=(2,-3*C(t),0), hRs=(0,.035*S(t+.35),0), hLs=(0,.035*S(t+.85),0))
    A('walk', 30, walk, loop=True)
    def run(t):                                                                                      # rotary gallop: gathers under the belly, then stretches flat out
        o = {}
        for n, ph, a, c, up in (('hR',.0,.66,.18,.30), ('hL',.09,.66,.14,.30), ('fR',.50,.66,.22,.26), ('fL',.60,.66,.18,.26)):
            u = (t+ph) % 1; st = .30
            if u < st: x, y, k = a*(1-2*u/st), 0, -34*(u/st)
            else: v = (u-st)/(1-st); x, y, k = -a*np.cos(np.pi*v), up*np.sin(np.pi*v)**.8, -34+44*v-46*np.sin(np.pi*v)
            o[n] = (x+c, y, 0); o[n+'k'] = k; o[n+'g'] = 1. if u < st else .15
        g = S(t+.42)                                                                                  # +1 gathered, -1 stretched
        return D(o, root=(0,.0+.075*S(t+.18),0), hips=(-12*g,0,0), spine=(-9-9*g,0,0), chest=(12+13*g,0,0), neck=(-3+7*g,0,0), head=(1,0,0), jaw=6, tail1=(16+14*g,0,0), tail2=(-2,0,0), tail3=(-8,0,0), tail4=(-14,0,0), tail5=(-16,0,0))
    A('run', 19, run, loop=True, tail=.7)
    A('brake', 16, [(0,'l',D(H(.98,.23,.30,g=1), chest=-4)), (4,'x',D(H(.94,.23,.32,g=1), F2(-.42,.10,.28,g=1), root=(-.16,-.13,0), hips=16, chest=-10, neck=6, head=(-4,0,0), tail1=(30,0,0))), (16,'s',{})])
    A('jumpsquat', 6, [(0,'l',{}), (3,'o',D(F2(-.72,.10,g=1), root=(-.06,-.24,0), hips=-2, chest=4, neck=8)), (6,'l',D(F2(-.72,.10,g=1), root=(-.06,-.24,0), hips=-2, chest=4, neck=8))])
    A('jump', 44, [(0,'l',D(AIR, H(.98,.62,.24), F2(-1.36,-.02,.22,k=-60), hips=34, chest=2, neck=-14, root=(0,.10,0), tail1=(-20,0,0))), (10,'o',D(AIR, H(1.02,.70,.24), F2(-1.24,.10,.22,k=-50), hips=24, neck=-10, tail1=(-8,0,0))), (24,'s',D(AIR, H(.86,.44,.26), F2(-.74,.26,.24,k=-10), hips=6, tail1=(10,0,0))), (44,'s',D(AIR, hips=2))])
    A('air_jump', 40, [(0,'l',D(AIR, H(.62,.46,.26), F2(-.48,.34,.26), hips=-14, spine=-14, chest=-14, neck=14, spin=0)), (6,'x',D(AIR, H(1.02,.80,.24), F2(-1.34,.06,.22,k=-60), hips=30, neck=-12, root=(0,.12,0), jaw=0, tail1=(-20,0,0))), (22,'s',D(AIR, H(.86,.44,.26), F2(-.74,.26,.24,k=-10), hips=6)), (40,'s',D(AIR, hips=2))])
    A('fall', 40, lambda t: D(AIR, H(.90+.03*S(t),.34+.04*S(t+.3),.32), F2(-.96+.04*S(t+.2),.10+.04*S(t+.5),.30,k=-24), hips=-4+2*S(t), chest=-3, neck=2, head=(-2,0,0), tail1=(26+4*S(t),0,0), tail2=(10,8*S(t),0)), loop=True)
    A('helpless', 40, lambda t: D(AIR, H(.80+.07*S(2*t),.30+.05*S(2*t+.3),.42), F2(-.92-.07*S(2*t),.16+.05*S(2*t+.5),.38), hips=-10+4*S(t), chest=-4, neck=-8, head=(-8,0,8*S(t)), jaw=0, tail1=(30,20*S(2*t),0)), loop=True)
    A('land', 14, [(0,'l',D(root=(0,-.05,0), hips=-3)), (3,'o',D(H(.58,.23,.36,g=1), F2(-.78,.10,.30,g=1), root=(.02,-.25,0), hips=2, chest=-4, neck=10, head=(-2,0,0), hRs=(0,.05,0), hLs=(0,.05,0), tail1=(20,0,0))), (14,'s',{})])
    A('crouch', 80, lambda t: D(sway(2*t,1.3), H(.66,.23,.34,g=1), F2(-.70,.10,.30,g=1), root=(-.02,-.34+.008*S(t),0), hips=(4,0,2.5*S(3*t)), chest=-3+S(t), neck=8, head=(-6,0,0), hRs=(0,.10,0), hLs=(0,.10,0), jaw=9), loop=True)
    A('shield', 60, lambda t: D(H(.40,.23,.32,g=1), F2(-.66,.10,.28,g=1), root=(-.10,.03+.005*S(t),0), hips=10, spine=-16, chest=-10, neck=4, head=(2,0,0), jaw=-4, tail1=(40,0,0), tail2=(14,0,0), tail3=(10,0,0)), loop=True)      # back arched, hissing
    tuck = D(H(.18,.40,.22), F2(-.20,.34,.22), hips=20, spine=-34, chest=-34, neck=-30, head=(-24,0,0), root=(.12,-.06,0), tail1=(60,0,0), tail2=(30,0,0), tail3=(30,0,0), tail4=(30,0,0))
    A('roll', 30, [(0,'l',{}), (4,'o',tuck), (22,'s',D(tuck, spin=-360)), (30,'s',D(spin=-360))], tail=0)
    A('spot_dodge', 26, [(0,'l',{}), (5,'x',D(H(.34,.23,.10,g=1), F2(-.80,.10,.10,g=1), root=(-.16,-.16,-.34), hips=(0,-14,16), chest=(0,-18,10), neck=(4,-10,0), head=(4,30,0), jaw=2)), (16,'l',D(H(.34,.23,.10,g=1), F2(-.80,.10,.10,g=1), root=(-.16,-.17,-.34), hips=(0,-14,16), chest=(0,-18,10), neck=(4,-10,0), head=(4,30,0), jaw=2)), (26,'s',{})])
    A('air_dodge', 40, [(0,'l',AIR), (5,'x',D(AIR, H(.60,.50,.22), F2(-.52,.38,.22), hips=-8, spine=-18, chest=-16, neck=6, head=(-4,0,0), roll=-70)), (26,'l',D(AIR, H(.60,.50,.22), F2(-.52,.38,.22), hips=-8, spine=-18, chest=-16, neck=6, head=(-4,0,0), roll=-90)), (40,'s',AIR)])
    A('hurt1', 24, [(0,'l',D(H(.72,.36,.36), hips=8, chest=10, neck=10, head=(12,-22,0), root=(-.14,.04,0), jaw=-6)), (4,'o',D(H(.60,.52,.38), F2(-.74,.10,g=1), hips=16, chest=12, neck=10, head=(10,-28,0), root=(-.24,.04,0), jaw=-10, tail1=(30,0,0))), (24,'s',D(jaw=4))])
    A('hurt2', 24, [(0,'l',D(hips=-2, spine=-4, chest=(-5,16,0), neck=-6, head=(-8,20,0), root=(-.10,-.06,0), jaw=-4)), (4,'o',D(H(.34,.23,.34,g=1), hips=-2, spine=-6, chest=(-7,22,0), neck=-7, head=(-9,26,0), root=(-.20,-.10,0), jaw=-8, tail1=(24,0,0))), (24,'s',D(jaw=4))])
    A('tumble', 30, lambda t: D(H(.98+.08*S(t),.62+.06*C(t),.38), F2(-1.12-.08*S(t+.3),.40+.06*C(t+.2),.34), hips=-6+4*S(t), chest=10, neck=10, head=(10,8*S(t),0), jaw=-8, tail1=(20+16*S(t),0,0)), loop=True)
    lie = D(H(.98,.10,.40,g=.7), F2(-1.06,.10,.36,k=-30,g=.6), root=(-.02,-.56,0), hips=(0,0,8), chest=-2, neck=-8, head=(4,0,20), jaw=4, tail1=(-20,0,0), tail2=(8,0,0), tail3=(4,20,0))
    A('ko', 30, [(0,'l',D(AIR, root=(0,-.1,0), jaw=-8)), (7,'i',lie), (11,'o',D(lie, root=(-.02,-.48,0), head=(12,0,20))), (16,'i',lie), (30,'l',lie)])
    A('getup', 30, [(0,'l',lie), (12,'s',D(H(.64,.23,.34,g=1), F2(-.78,.10,.28,g=1), root=(-.04,-.28,0), neck=6)), (30,'s',{})])
    A('dizzy', 80, lambda t: D(sway(t,1.5), H(.44,.23,.42,g=1), F2(-.80,.10,.34,g=1), root=(.05*S(t),-.10,.05*C(t)), hips=(4,0,5*S(t)), chest=(-2,0,-6*S(t)), neck=(-14+7*C(t),12*S(t),0), head=(-10+6*C(t),10*S(t),16*S(t)), jaw=2), loop=True)
    A('ledge_hang', 60, lambda t: D(H(.72,1.14,.24,g=.7), F2(-.12+.05*S(t),-.62,.22,k=-50), hips=66+2*S(t), chest=8, neck=-26, head=(-24,0,0), root=(.60,-.62,0), jaw=6, tail1=(-60,0,0)), loop=True)
    A('ledge_climb', 34, [(0,'l',D(H(.72,1.14,.24,g=.7), F2(-.12,-.62,.22,k=-50), hips=66, chest=8, neck=-26, head=(-24,0,0), root=(.60,-.62,0), tail1=(-60,0,0))), (12,'s',D(H(.80,.40,.28,g=.7), F2(-.50,.30,.26), hips=18, root=(.05,.0,0))), (34,'s',{})])
    A('hold', 60, lambda t: D(sway(t), HOLD, neck=4+2*S(t), root=(0,.006*S(t),0)), loop=True)
    A('held', 30, lambda t: D(H(.80+.07*S(t),.45+.08*S(t+.25),.34), F2(-.94+.08*S(t+.5),.14+.04*S(t),.28), hips=12+4*S(t), chest=6, neck=8, head=(8+6*S(2*t),14*S(t),0), jaw=-6, tail1=(20+14*S(2*t),0,0)), loop=True)
    # --- attacks
    A('jab', 19, [(0,'l',{}), (2,'o',D(R(.62,.78,.36), root=(-.04,.0,0), chest=(4,-8,0), head=(0,6,0))), (4,'x',D(R(1.46,.86,.14), hips=(4,5,0), chest=(4,12,0), root=(.12,.02,0), head=(-2,-10,0), jaw=0)), (6,'l',D(R(1.42,.66,.08), hips=(4,5,0), chest=(0,14,0), root=(.13,.0,0), head=(-2,-10,0), jaw=0)), (12,'s',D(R(.90,.42,.26), chest=(0,5,0), root=(.05,.0,0))), (19,'s',{})])
    A('forward_tilt', 28, [(0,'l',{}), (5,'o',D(R(.30,1.18,.66), L(.62,.23,.26,g=1), F2(-.76,.10,g=1), hips=(12,-8,0), chest=(8,-20,-8), root=(-.12,.04,0), neck=-6, head=(-4,18,0), jaw=4)), (7,'x',D(R(1.58,.96,.10), L(.62,.23,.26,g=1), hips=(6,10,0), chest=(2,20,6), root=(.24,.04,0), head=(0,-22,0), jaw=-6)), (10,'l',D(R(1.40,.42,-.26), L(.62,.23,.26,g=1), hips=(2,12,0), chest=(-6,28,8), root=(.26,-.02,0), head=(4,-26,0), jaw=-4)), (18,'s',D(R(.92,.30,.10), chest=(-3,12,0), root=(.10,-.02,0))), (28,'s',{})])
    A('up_tilt', 29, [(0,'l',{}), (4,'o',D(R(.86,.36,.30), F2(-.70,.10,g=1), root=(-.06,-.12,0), hips=6, neck=6)), (6,'i',D(R(1.40,1.10,.22), L(.80,.70,.26), F2(-.66,.10,g=1), hips=30, chest=6, neck=-10, head=(-6,0,0), root=(.02,.04,0), jaw=0, tail1=(-30,0,0))), (8,'l',D(R(1.02,2.05,.20), L(.62,1.05,.28), F2(-.66,.10,g=1), hips=46, chest=10, neck=-14, head=(-6,0,0), root=(.02,.10,0), jaw=-8, tail1=(-46,0,0))), (11,'o',D(R(.42,2.10,.26), L(.62,1.05,.28), F2(-.66,.10,g=1), hips=50, chest=12, neck=-12, head=(-4,0,0), root=(.0,.10,0), jaw=-6, tail1=(-50,0,0))), (19,'s',D(H(.72,.60,.28), hips=22, neck=-6, root=(0,.03,0), tail1=(-20,0,0))), (29,'s',{})])
    A('down_tilt', 21, [(0,'l',{}), (3,'o',D(R(.44,.40,.44), root=(-.04,-.24,0), chest=(2,-12,0), neck=10, head=(-2,10,0), hLs=(0,.06,0))), (5,'x',D(R(1.46,.16,.14), root=(.14,-.28,0), chest=(-2,16,0), neck=10, head=(0,-14,0), jaw=0)), (8,'l',D(R(1.34,.16,-.14), root=(.14,-.28,0), chest=(-2,24,0), neck=10, head=(0,-18,0), jaw=0)), (21,'s',{})])
    leap = D(H(1.44,.62,.20), F2(-1.52,.32,.20,k=-70), root=(.10,.06,0), hips=4, chest=6, neck=-4, head=(-2,0,0), jaw=-10, tail1=(14,0,0), tail2=(0,0,0), tail3=(-6,0,0), tail4=(-10,0,0), tail5=(-10,0,0))
    A('dash_attack', 37, [(0,'l',D(H(.92,.30,.28), F2(-.60,.16,.26))), (4,'o',D(H(.58,.46,.28), F2(-.44,.10,.26,g=1), root=(-.02,-.20,0), hips=8, spine=-10, chest=-4, neck=8)), (7,'x',leap), (13,'l',D(leap, H(1.40,.34,.20), root=(.12,.0,0), chest=0)), (19,'i',D(H(1.02,.23,.30,g=1), F2(-.70,.14,.26), root=(.10,-.16,0), hips=6, chest=-8, neck=8)), (37,'s',{})])
    cock = D(REAR, H(.42,1.56,.42), F2(-.60,.10,.28,g=1), jaw=0)
    A('forward_smash', 47, [(0,'l',{}), (8,'o',cock), (9,'l',cock), (12,'o',D(cock, H(.26,1.72,.46), hips=58, root=(-.08,.06,0), jaw=-10)), (15,'I',D(H(1.66,.78,.16), F2(-.78,.10,.28,g=1), hips=14, chest=-6, neck=2, head=(0,0,0), root=(.36,.02,0), jaw=-14, tail1=(10,0,0))), (18,'l',D(H(1.50,.26,.16), F2(-.80,.10,.28,g=1), hips=-4, chest=-14, neck=10, head=(4,0,0), root=(.36,-.14,0), jaw=-10, tail1=(20,0,0))), (24,'o',D(H(1.40,.23,.20,g=.5), F2(-.80,.10,.28,g=1), hips=-4, chest=-12, neck=8, root=(.32,-.14,0), jaw=0, tail1=(20,0,0))), (34,'s',D(H(.95,.24,.28,g=.8), root=(.14,-.06,0), chest=-6)), (47,'s',{})])
    A('up_smash', 43, [(0,'l',{}), (6,'o',D(H(.52,.23,.32,g=1), F2(-.62,.10,.28,g=1), root=(-.06,-.28,0), hips=8, chest=-2, neck=10, head=(6,0,0))), (7,'l',D(H(.52,.23,.32,g=1), F2(-.62,.10,.28,g=1), root=(-.06,-.29,0), hips=8, chest=-2, neck=10, head=(6,0,0))), (9,'i',D(H(.90,1.10,.40), F2(-.52,.10,.28,g=1), hips=48, root=(.10,.0,0), neck=-8, jaw=0, tail1=(-40,0,0))), (11,'l',D(H(.60,2.34,.24), F2(-.44,.08,.26,g=.6), hips=72, chest=10, neck=-8, head=(-6,0,0), root=(.34,.20,0), jaw=-16, tail1=(-70,0,0))), (15,'o',D(H(.40,2.28,.30), F2(-.44,.08,.26,g=.6), hips=74, chest=10, neck=-8, head=(-6,0,0), root=(.34,.18,0), jaw=-12, tail1=(-70,0,0))), (28,'s',D(H(.74,.70,.30), hips=26, neck=-6, root=(.05,.0,0), tail1=(-20,0,0))), (43,'s',{})])
    A('down_smash', 45, [(0,'l',{}), (4,'o',D(R(.30,.70,.60), root=(-.08,-.10,0), hips=(4,-8,0), chest=(4,-20,0), head=(0,16,0), tail1=(10,-40,0), tail2=(0,-20,0))), (6,'x',D(R(1.44,.20,.06), root=(.10,-.24,0), hips=(0,8,0), chest=(-2,24,0), neck=8, head=(0,-20,0), jaw=-8, tail1=(0,-50,0), tail2=(0,-30,0), tail3=(0,-20,0))), (8,'l',D(R(1.30,.18,-.24), root=(.10,-.24,0), hips=(0,4,0), chest=(-2,20,0), neck=8, head=(0,-14,0), jaw=-6, tail1=(-14,-40,0), tail2=(0,-20,0))), (10,'x',D(H(.50,.23,.30,g=1), F2(-1.52,.40,.16,k=-75), root=(.06,-.10,0), hips=(-20,0,0), spine=6, chest=14, neck=6, head=(2,34,0), jaw=-8, tail1=(40,0,0), tail2=(0,0,0))), (13,'l',D(H(.50,.23,.30,g=1), F2(-1.48,.36,.16,k=-75), root=(.06,-.10,0), hips=(-18,0,0), spine=6, chest=12, neck=6, head=(2,34,0), jaw=-6, tail1=(40,0,0))), (24,'s',D(H(.52,.23,.32,g=1), F2(-.90,.12,.26,g=.8), root=(0,-.14,0))), (45,'s',{})])
    ball = D(H(.92,.62,.44), F2(-1.04,.52,.40), hips=-8, spine=-10, chest=-8, neck=0, root=(0,.0,0), jaw=-8, tail1=(30,0,0))
    A('neutral_air', 42, [(0,'l',AIR), (4,'o',D(tuck, spin=-20)), (6,'l',D(ball, spin=-110)), (22,'o',D(ball, spin=-720)), (30,'s',D(AIR, spin=-720)), (42,'l',D(AIR, spin=-720))], tail=.5)
    A('forward_air', 38, [(0,'l',AIR), (7,'o',D(AIR, H(.40,1.42,.40), F2(-1.10,.10,.24,k=-40), hips=26, chest=8, neck=-14, head=(-10,0,0), jaw=0)), (10,'x',D(AIR, H(1.54,.86,.18), F2(-1.20,.30,.24,k=-50), hips=6, chest=0, neck=-2, root=(.10,.05,0), jaw=-14)), (14,'l',D(AIR, H(1.26,.10,.18), F2(-1.10,.36,.24,k=-40), hips=-10, chest=-10, neck=8, root=(.10,.02,0), jaw=-10)), (22,'o',D(AIR, H(.96,.12,.24), hips=-6, chest=-6, neck=6)), (38,'s',AIR)])
    A('back_air', 36, [(0,'l',AIR), (5,'o',D(AIR, H(.80,.44,.26), F2(-.40,.52,.22), hips=-4, spine=-20, chest=4, neck=6)), (8,'x',D(AIR, H(.98,.34,.28), F2(-1.66,.86,.15,k=-80), hips=-16, spine=8, chest=10, neck=8, head=(4,36,0), jaw=-10, root=(-.12,.10,0), tail1=(40,0,0))), (12,'l',D(AIR, H(.98,.34,.28), F2(-1.62,.82,.15,k=-80), hips=-15, spine=8, chest=10, neck=8, head=(4,36,0), jaw=-8, root=(-.12,.10,0), tail1=(40,0,0))), (22,'s',D(AIR, F2(-1.0,.30,.22,k=-30))), (36,'s',AIR)])
    A('up_air', 33, [(0,'l',AIR), (4,'o',D(AIR, H(.66,.40,.28), hips=-2, chest=-8, neck=-16, head=(-8,0,0), jaw=9, root=(0,-.04,0))), (7,'x',D(AIR, H(.72,.62,.40), F2(-1.00,-.06,.22,k=-50), hips=46, chest=12, neck=8, head=(4,0,0), jaw=-22, root=(.16,.20,0), tail1=(-46,0,0))), (8,'l',D(AIR, H(.72,.62,.40), F2(-1.00,-.06,.22,k=-50), hips=47, chest=12, neck=10, head=(4,0,0), jaw=14, root=(.16,.21,0), tail1=(-46,0,0))), (12,'l',D(AIR, H(.72,.60,.40), F2(-1.00,-.06,.22,k=-50), hips=46, chest=12, neck=8, head=(4,0,0), jaw=14, root=(.16,.20,0), tail1=(-46,0,0))), (22,'s',D(AIR, hips=18)), (33,'s',AIR)])
    A('down_air', 44, [(0,'l',AIR), (9,'o',D(AIR, H(.74,1.34,.30), F2(-.70,.36,.24), hips=28, chest=0, neck=-24, head=(-18,0,0), jaw=0, root=(0,.10,0))), (13,'x',D(AIR, H(.92,-.10,.16), F2(-1.06,.86,.24,k=-60), hips=-34, spine=-6, chest=-10, neck=6, head=(2,0,0), jaw=-14, root=(-.10,.18,0), tail1=(50,0,0))), (18,'l',D(AIR, H(.90,-.10,.16), F2(-1.06,.86,.24,k=-60), hips=-34, spine=-6, chest=-10, neck=6, head=(2,0,0), jaw=-12, root=(-.10,.18,0), tail1=(50,0,0))), (30,'s',D(AIR, hips=-8)), (44,'s',AIR)])
    soar = D(AIR, H(1.02,1.62,.22), F2(-.78,-.10,.20,k=-70), hips=62, chest=8, neck=-18, head=(-14,0,0), root=(.24,.10,0), jaw=-12, tail1=(-62,0,0), tail2=(0,0,0))
    A('up_special', 42, [(0,'l',{}), (4,'o',D(F2(-.66,.10,.28,g=1), root=(-.06,-.28,0), hips=10, chest=0, neck=10)), (6,'x',soar), (20,'l',D(soar, H(.86,1.72,.22), roll=360)), (28,'s',D(AIR, roll=360, hips=10)), (42,'s',D(AIR, roll=360, hips=-8))])
    A('grab', 34, [(0,'l',{}), (4,'o',D(root=(-.10,-.04,0), neck=(8,0,0), head=(4,0,0), chest=2, jaw=-14)), (6,'x',D(R(1.30,.62,.30), L(1.20,.40,.30), root=(.30,.02,0), hips=4, chest=2, neck=-6, head=(-2,0,0), jaw=-20)), (8,'l',D(R(1.24,.58,.22), L(1.14,.36,.24), root=(.30,.0,0), hips=4, chest=2, neck=-6, head=(-4,0,0), jaw=14)), (18,'s',D(root=(.12,-.02,0))), (34,'s',{})])
    A('dash_grab', 42, [(0,'l',D(H(.92,.30,.28), F2(-.60,.16,.26))), (5,'o',D(H(.60,.40,.30), F2(-.50,.10,.26,g=1), root=(-.02,-.14,0), neck=8, jaw=-14)), (9,'x',D(R(1.34,.50,.30), L(1.24,.34,.30), F2(-1.24,.10,.24,k=-40,g=.6), root=(.34,-.08,0), chest=2, neck=-4, jaw=-20)), (12,'l',D(R(1.28,.46,.22), L(1.18,.30,.24), F2(-1.20,.10,.24,k=-40,g=.6), root=(.34,-.10,0), chest=2, neck=-6, jaw=14)), (24,'s',D(H(.80,.23,.30,g=1), root=(.10,-.08,0))), (42,'s',{})])
    A('pummel', 6, [(0,'l',HOLD), (1,'x',D(HOLD, neck=-6, head=(-12,0,0), jaw=14)), (6,'s',HOLD)])
    A('forward_throw', 36, [(0,'l',HOLD), (4,'s',D(HOLD, neck=(4,24,0), head=(-4,20,0), chest=(6,10,0))), (8,'s',D(HOLD, neck=(4,-26,0), head=(-4,-22,0), chest=(6,-12,0), root=(-.10,0,0))), (15,'I',D(H(1.16,.40,.30), hips=6, chest=(6,8,0), neck=10, head=(8,0,0), root=(.24,.04,0), jaw=-18)), (20,'l',D(H(1.14,.36,.30), hips=6, chest=(6,8,0), neck=10, head=(8,0,0), root=(.24,.02,0), jaw=-14)), (36,'s',{})])
    A('back_throw', 36, [(0,'l',HOLD), (6,'s',D(HOLD, H(.80,.70,.30), hips=34, neck=0, head=(0,0,0), tail1=(-30,0,0))), (11,'l',D(H(.50,1.20,.34), F2(-.62,.10,.28,g=1), hips=62, chest=16, neck=18, head=(18,0,0), root=(.10,.12,0), jaw=9, tail1=(-60,0,0))), (16,'l',D(H(.20,1.30,.40), F2(-.62,.10,.28,g=1), hips=70, chest=20, neck=30, head=(30,0,0), root=(.12,.10,0), jaw=-16, tail1=(-60,0,0))), (22,'o',D(H(.40,1.0,.36), F2(-.66,.10,.28,g=1), hips=52, chest=12, neck=10, head=(10,0,0), root=(.06,.06,0), jaw=-6, tail1=(-40,0,0))), (36,'s',{})])
    A('up_throw', 36, [(0,'l',HOLD), (6,'o',D(H(.62,.23,.32,g=1), F2(-.70,.10,g=1), root=(-.02,-.22,0), neck=-8, head=(-14,0,0), jaw=12)), (12,'I',D(H(.86,.86,.34), F2(-.62,.10,.28,g=1), hips=48, chest=12, neck=14, head=(14,0,0), root=(.10,.14,0), jaw=-18, tail1=(-46,0,0))), (18,'l',D(H(.84,.84,.34), F2(-.62,.10,.28,g=1), hips=46, chest=12, neck=12, head=(12,0,0), root=(.10,.12,0), jaw=-14, tail1=(-46,0,0))), (36,'s',{})])
    A('down_throw', 38, [(0,'l',HOLD), (9,'o',D(REAR, H(.66,1.40,.34), F2(-.62,.10,.28,g=1), hips=44, jaw=0)), (18,'I',D(H(1.24,.24,.20), F2(-.72,.10,.28,g=1), root=(.22,-.14,0), hips=0, chest=-12, neck=4, head=(-2,0,0), jaw=-16, tail1=(24,0,0))), (24,'l',D(H(1.22,.22,.20), F2(-.72,.10,.28,g=1), root=(.22,-.17,0), hips=0, chest=-12, neck=4, head=(-2,0,0), jaw=-12, tail1=(24,0,0))), (38,'s',{})])
    return r
if __name__ == '__main__': animate().glb('glb/tiger/tiger.glb')
