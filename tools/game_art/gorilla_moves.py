"""Silverback Gorilla: frame data and performance. Move frame f plays at animation frame f."""
import numpy as np
from rig import Rig
S, C = lambda t: float(np.sin(2*np.pi*t)), lambda t: float(np.cos(2*np.pi*t))
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-1,-.1,.75)), hL=dict(chain=['armL','foreL','handL'], pole=(-1,-.1,.75)), fR=dict(chain=['thighR','shinR','footR'], pole=(1,.35,.55)), fL=dict(chain=['thighL','shinL','footL'], pole=(1,.35,.55)))
def at(rest): return lambda x, y, z=None: ((x-rest[0], y-rest[1], (0 if z is None else z-rest[2])))
def both(k, rest, x, y, z=None): o = at(rest)(x, y, z); return {k+'R': o, k+'L': (o[0], o[1], -o[2])}
HR, FT = (.74,.27,.66), (-.60,.16,.43)
R = lambda x, y, z=None, **k: hand('hR', x, y, z, 1, **k)
L = lambda x, y, z=None, **k: hand('hL', x, y, z, -1, **k)
def hand(n, x, y, z, sg, g=0., **k): o = at(HR)(x, y, z); return {n: (o[0], o[1], o[2]*sg), n+'g': g, **{n+a: b for a, b in k.items()}}
def H(x, y, z=None, **k): return {**R(x, y, z, **k), **L(x, y, z, **k)}
def foot(n, x, y, z=None, r=0., sg=1): o = at(FT)(x, y, z); return {n: (o[0], o[1], o[2]*sg), n+'r': r}
FR = lambda x, y, z=None, r=0.: foot('fR', x, y, z, r); FL = lambda x, y, z=None, r=0.: foot('fL', x, y, z, r, -1)
F2 = lambda x, y, z=None, r=0.: {**FR(x, y, z, r), **FL(x, y, z, r)}
BASE = dict(jaw=9., head=(2,0,0))
AIR = dict(hips=16., chest=-4., head=(-8,0,0), jaw=6., root=(0,.04,0), **H(.98,.98,.86), **F2(-.62,.08,.36,-28))
UP = dict(hips=44., chest=6., neck=-20., head=(-24,0,0), root=(-.10,.20,0))                              # reared up on the hind legs
HOLD = dict(hips=16., chest=-6., head=(-6,0,0), root=(.02,.02,0), jaw=2., **H(1.34,1.02,.34))
RUNP = dict(chest=-8., root=(.05,-.03,0), jaw=4.)

def moves():
    hb = lambda s, e, x, y, r, dmg, ang=361, bk=20., kg=100., **k: dict(start_frame=s, end_frame=e, offset=(x, y), radius=r, damage=dmg, angle=ang, base_knockback=bk, knockback_growth=kg, **k)
    grab = lambda s, e, x, y, r: dict(start_frame=s, end_frame=e, offset=(x, y), radius=r, grab=True)
    return dict(
        jab=dict(display_name='Backhand', total_frames=24, hitboxes=[hb(5,7,12.5,11,5.2,6.,361,25.,60.)]),
        forward_tilt=dict(display_name='Barroom Hook', total_frames=34, hitboxes=[hb(9,11,14,10.5,5.6,11.5,361,12.,100.)]),
        up_tilt=dict(display_name='Fly Swatter', total_frames=37, hitboxes=[hb(8,13,4,21,7.,9.5,88,35.,105.), hb(8,10,9,10,5.4,9.5,88,35.,105.)]),
        down_tilt=dict(display_name='Knuckle Drag', total_frames=26, hitboxes=[hb(6,8,12.5,3,5.2,7.5,75,45.,55.)]),
        dash_attack=dict(display_name='Shoulder to Cry On', total_frames=45, hitboxes=[hb(9,12,10,10,6.2,12.,45,60.,75.), hb(9,12,2,9,6.,12.,45,60.,75.)], motion_start=1, motion_end=14, motion_velocity=(1.75,0.)),
        forward_smash=dict(display_name='Silver Hammer', total_frames=58, charge_frame=12, hitboxes=[hb(20,22,14,6,7.,22.,361,30.,100.), hb(20,22,7,10,5.5,19.,361,30.,95.)]),
        up_smash=dict(display_name='Standing Ovation', total_frames=51, charge_frame=7, hitboxes=[hb(13,15,3.5,24.5,7.4,18.,88,35.,97.), hb(13,15,8,10,5.4,18.,88,35.,97.)]),
        down_smash=dict(display_name='Turf War', total_frames=52, charge_frame=5, hitboxes=[hb(9,11,12,3,6.2,16.,30,30.,97.), hb(9,11,-11.5,3,6.2,16.,30,30.,97.,reverse=True)]),
        neutral_air=dict(display_name='Barrel Roll', total_frames=47, landing_lag=9, autocancel_before=4, autocancel_after=40, hitboxes=[hb(7,10,0,11,9.5,11.,361,15.), hb(11,25,0,11,8.2,7.5,361,15.)]),
        forward_air=dict(display_name='Gavel', total_frames=57, landing_lag=15, autocancel_before=4, autocancel_after=50, hitboxes=[hb(18,19,13,8,6.4,17.,285,20.,80.), hb(20,22,12,4,6.,15.,45,25.,95.)]),
        back_air=dict(display_name='Mule Kick', total_frames=38, landing_lag=9, autocancel_before=4, autocancel_after=30, hitboxes=[hb(7,10,-12,9,6.2,13.,361,12.,100.,reverse=True)]),
        up_air=dict(display_name='Headline', total_frames=42, landing_lag=9, autocancel_before=4, autocancel_after=34, hitboxes=[hb(8,12,2.5,20.5,7.,13.,80,30.,95.)]),
        down_air=dict(display_name='Put Your Foot Down', total_frames=52, landing_lag=16, autocancel_before=4, autocancel_after=45, hitboxes=[hb(14,17,-1,-1,6.6,16.,270,25.,80.)]),
        up_special=dict(display_name='Swing State', total_frames=55, landing_lag=25, motion_start=4, motion_end=40, motion_velocity=(0.,.92), motion_steer=1.3, ends_in_helpless=True, ledge_grab_frame=12, reverse_frame=2, hitboxes=[hb(6,40,0,12,9.4,7.,50,50.,80.)]),
        # drums on his chest, and the next hit has it coming
        neutral_special=dict(display_name='Pound for Pound', total_frames=60, continues_on_landing=True, boost=1.3, boost_frame=46, hitboxes=[hb(f,f+2,x,10,7.,3.,361,38.,30.,away=True,group=g) for g, f in enumerate((11,23,35)) for x in (8,-8)]),
        side_special=dict(display_name='Carry-On', total_frames=50, continues_on_landing=True, motion_start=8, motion_end=16, motion_velocity=(1.5,0.), motion_end_speed=.4, one_motion_in_air=True, hitboxes=[dict(grab(13,16,14.5,8,5.6), special_catch=True), dict(grab(13,16,5,8,5.6), special_catch=True)]),
        special_throw=dict(display_name='Lost Luggage', total_frames=42, carry_speed=1.0, held_path=[1,0,10,-7,-84,0, 9,-9,13,-5,-110,0, 17,15,13,0,-50,0], hitboxes=[hb(17,17,6,8,4,13.,40,62.,70.)]),
        down_special=dict(display_name='Ground Rules', total_frames=60, continues_on_landing=True, hitboxes=[hb(20,22,9,4,6.4,14.,78,50.,78.)]+[hb(a,b,sg*x,1.5,4.6,d,80,k,60.,only_grounded=True,away=True) for a, b, x, d, k in ((20,21,11,12.,56.), (22,24,18,10.,52.), (25,27,25,8.,48.)) for sg in (1,-1)]),
        grab=dict(display_name='Come Here', total_frames=38, hitboxes=[grab(8,10,14.5,9,6.2), grab(8,10,5,9,6.2)]),
        dash_grab=dict(display_name='Open Arms', total_frames=47, motion_start=1, motion_end=10, motion_velocity=(1.3,0.), hitboxes=[grab(11,13,15.5,8,5.4), grab(11,13,3,8,5.4)]),
        pummel=dict(display_name='Meeting of Minds', total_frames=7, hitboxes=[dict(start_frame=2, end_frame=2, damage=1.6, hitlag_multiplier=2.05)]),
        forward_throw=dict(display_name='Special Delivery', total_frames=40, hitboxes=[hb(18,18,6,8,4,12.,42,60.,68.)]),
        back_throw=dict(display_name='Over and Out', total_frames=38, hitboxes=[hb(19,19,6,8,4,13.,45,60.,68.,reverse=True)]),
        up_throw=dict(display_name='Uplifting', total_frames=40, hitboxes=[hb(14,14,6,8,4,10.,90,70.,55.)]),
        down_throw=dict(display_name='Grounded', total_frames=46, hitboxes=[hb(19,19,6,8,4,8.,70,60.,50.)]))

def animate(r=None):
    r = r or Rig("gorilla", LIMBS, BASE, (-.10,.98,0)); A = r.anim; D = lambda *a, **k: {q: v for d in (*a, k) for q, v in d.items()}
    # --- states
    A('idle', 104, lambda t: dict(chest=(1.6*S(t),0,0), spine=1.0*S(t+.05), neck=-1.2*S(t+.02), head=(2-1.4*S(t-.08),2.5*S(t+.3),0), root=(.012*S(t),-.014+.014*C(t),0), hRs=(0,.018*S(t),0), hLs=(0,.018*S(t),0), jaw=9+1.2*S(t)), loop=True)
    def walk(t):
        o = {}
        for n, ph, a, up in (('hR',.0,.36,.16), ('fL',.12,.30,.13), ('hL',.5,.36,.16), ('fR',.62,.30,.13)):
            u = (t+ph) % 1; st = .58
            if u < st: x, y, rr = a*(1-2*u/st), 0, 0
            else: v = (u-st)/(1-st); x, y, rr = -a*np.cos(np.pi*v), up*np.sin(np.pi*v), -22*np.sin(np.pi*v)
            o[n] = (x+(.05 if n[0] == 'h' else 0), y, 0); o[n+'r'] = rr
        return D(o, root=(0,-.02+.022*C(2*t+.1),0), hips=(1.5*S(2*t),-5*C(t),3*S(t)), chest=(-2+1.5*S(2*t+.2),9*C(t),-4*S(t)), head=(3,-6*C(t),0))
    A('walk', 28, walk, loop=True)
    def run(t):                                                                                      # knuckle gallop: arms reach together, legs swing through
        o = {}
        for n, ph, a, c, up in (('hR',.0,.62,.16,.34), ('hL',.07,.62,.10,.34), ('fR',.46,.60,.26,.30), ('fL',.53,.60,.20,.30)):
            u = (t+ph) % 1; st = .36
            if u < st: x, y, rr = a*(1-2*u/st), 0, -30*(u/st)**2
            else: v = (u-st)/(1-st); x, y, rr = -a*np.cos(np.pi*v), up*np.sin(np.pi*v)**.8, -45*np.sin(np.pi*v)
            o[n] = (x+c, y, 0); o[n+'r'] = rr; o[n+'g'] = 1. if u < st else .4
        return D(o, root=(.04,.03+.10*S(t+.30),0), hips=(-9*S(t+.42),0,0), spine=(9*S(t+.36),0,0), chest=(-7+10*S(t+.05),0,0), neck=(3-7*S(t+.03),0,0), head=(2-4*S(t+.0),0,0), jaw=2+4*S(t))
    A('run', 21, run, loop=True)
    A('brake', 18, [(0,'l',D(RUNP, R(.95,.27,.70,g=1), L(1.05,.27,.70,g=1))), (5,'x',D(H(1.12,.27,.74,g=1), F2(-.36,.16,.46), root=(-.14,-.10,0), hips=8, chest=-2, head=(-6,0,0), jaw=2)), (18,'s',{})])
    A('jumpsquat', 6, [(0,'l',{}), (3,'o',dict(root=(0,-.17,0), chest=-8, head=(8,0,0), jaw=9)), (6,'l',dict(root=(0,-.17,0), chest=-8, head=(8,0,0)))])
    A('jump', 44, [(0,'l',D(AIR, H(.60,.30,.72), F2(-.95,.02,.38,-55), hips=26, root=(0,.10,0))), (9,'o',D(AIR, H(1.02,1.35,.90), F2(-.78,.05,.36,-45), hips=24)), (22,'s',D(AIR, F2(-.38,.34,.40,-10), hips=12)), (44,'s',AIR)])
    A('air_jump', 40, [(0,'l',D(AIR, H(.8,1.7,.95), F2(-.30,.46,.40,0))), (6,'x',D(AIR, H(.45,.45,.98), F2(-.80,.02,.34,-50), hips=26, root=(0,.12,0), jaw=0)), (20,'s',D(AIR, F2(-.40,.34,.40,-10))), (40,'s',AIR)])
    A('fall', 40, lambda t: D(AIR, H(1.0+.05*S(t),1.22+.06*S(t+.2),.98), F2(-.55+.03*S(t),.10+.03*S(t+.4),.40,-20), hips=8+2*S(t)), loop=True)
    A('helpless', 40, lambda t: D(AIR, H(.85+.05*S(t),1.0+.07*S(2*t),1.15), F2(-.62,.06,.40,-30), hips=-4+3*S(t), head=(-14,0,6*S(t))), loop=True)
    A('land', 14, [(0,'l',D(H(.86,.27,.74,g=1), root=(0,-.02,0), hips=8)), (3,'o',D(H(.88,.27,.76,g=1), F2(-.58,.16,.50), root=(0,-.22,0), chest=-9, head=(10,0,0))), (14,'s',{})])
    A('crouch', 80, lambda t: D(H(.92,.27,.80,g=1), F2(-.62,.16,.54), root=(.02,-.30+.008*S(t),0), hips=-2, chest=-16+S(t), neck=8, head=(10,0,0), jaw=9), loop=True)
    A('shield', 60, lambda t: D(R(1.02,1.22,.30,p=(.3,-1.2,.2)), L(1.06,1.10,.26,p=(.3,-1.2,.2)), root=(-.06,-.08+.006*S(t),0), hips=16, chest=-12+S(t), neck=-10, head=(-16,0,0), jaw=9), loop=True)
    tuck = D(H(.42,.62,.44,p=(.4,-.3,.4)), F2(-.12,.44,.36,-10), chest=-38, spine=-22, neck=-24, head=(-28,0,0), root=(-.05,-.22,0), jaw=9)
    A('roll', 30, [(0,'l',{}), (4,'o',tuck), (22,'s',D(tuck, spin=-360)), (23,'h',D(tuck, spin=-360)), (30,'s',D(spin=-360))])
    A('spot_dodge', 26, [(0,'l',{}), (5,'x',D(H(.55,.75,.85), F2(-.72,.16,.46), root=(-.26,-.04,-.30), hips=(20,-28,10), chest=(4,-18,0), head=(-14,25,0))), (16,'l',D(H(.55,.72,.85), F2(-.72,.16,.46), root=(-.26,-.05,-.30), hips=(18,-28,10), chest=(4,-18,0), head=(-14,25,0))), (26,'s',{})])
    A('air_dodge', 40, [(0,'l',AIR), (5,'x',D(AIR, H(.5,1.05,.35,p=(.3,-.4,.4)), F2(-.25,.42,.32,-10), hips=20, chest=-20, spine=-10, head=(-18,0,0), turn=-40)), (26,'l',D(AIR, H(.5,1.05,.35,p=(.3,-.4,.4)), F2(-.25,.42,.32,-10), hips=20, chest=-20, spine=-10, head=(-18,0,0), turn=-46)), (40,'s',AIR)])
    A('hurt1', 24, [(0,'l',D(hips=8, chest=8, neck=8, head=(10,-20,0), root=(-.14,.02,0), jaw=-10, **R(.35,.85,1.05), **L(.55,.6,1.0))), (4,'o',D(hips=14, chest=9, neck=6, head=(8,-26,0), root=(-.24,.02,0), jaw=-12, **R(.15,1.05,1.15), **L(.35,.85,1.1))), (24,'s',D(hips=4, jaw=2))])
    A('hurt2', 24, [(0,'l',D(chest=(-20,18,0), neck=-6, head=(-10,16,0), root=(-.12,-.10,0), jaw=-8, **R(.35,.55,.95))), (4,'o',D(chest=(-26,24,0), neck=-8, head=(-12,20,0), root=(-.22,-.12,0), jaw=-10, **R(.10,.60,1.0), **L(.5,.4,.9))), (24,'s',D(chest=-6, jaw=2))])
    A('tumble', 30, lambda t: D(H(.75+.12*S(t),1.75+.1*C(t),1.0), F2(-.85+.08*S(t+.3),.18+.08*C(t),.45,-30), hips=6+5*S(t), chest=10, neck=4, head=(6,8*S(t),0), jaw=-10), loop=True)
    lie = D(root=(-.05,-.46,0), hips=-4, chest=-6, neck=-14, head=(-6,0,14), jaw=2, **H(1.30,.13,.62,p=(0,1.2,.6)), **F2(-1.08,.15,.52,-12))
    A('ko', 30, [(0,'l',D(AIR, root=(0,-.1,0), chest=-8, jaw=-10)), (7,'i',lie), (11,'o',D(lie, root=(-.05,-.40,0), head=(4,0,14))), (16,'i',lie), (30,'l',lie)])
    A('getup', 30, [(0,'l',lie), (12,'s',D(H(.90,.27,.74,g=1), root=(-.10,-.22,0), chest=-14, head=(-4,0,0))), (30,'s',{})])
    A('dizzy', 80, lambda t: D(H(.52+.05*S(t),.40,.62), F2(-.55,.16,.48), hips=32+3*S(t), chest=(-10,0,5*C(t)), neck=(-14+8*S(t),14*C(t),0), head=(-6+7*S(t),10*C(t),14*C(t)), root=(-.12+.04*S(t),.0,0), jaw=0), loop=True)
    A('ledge_hang', 60, lambda t: D(R(.74,1.70,.34,g=.6), L(.78,1.70,.34,g=.6), F2(-.30+.05*S(t),-.42,.32,-35), hips=56+2*S(t), chest=6, neck=-10, head=(-4,0,0), root=(.02,-.48,0), jaw=6), loop=True)
    A('ledge_climb', 34, [(0,'l',D(H(.76,1.70,.34,g=.6), F2(-.30,-.42,.32,-35), hips=56, chest=6, neck=-10, root=(.02,-.48,0))), (12,'s',D(H(.95,.55,.60,g=.7), F2(-.30,.30,.40,-10), hips=18, chest=-16, root=(-.05,-.05,0))), (34,'s',{})])
    A('hold', 60, lambda t: D(HOLD, chest=-6+1.4*S(t), root=(.02,.02+.006*S(t),0)), loop=True)
    A('held', 30, lambda t: D(H(.60+.08*S(t),.85+.12*S(t+.25),.95), F2(-.55+.10*S(t),.12+.05*S(t+.5),.44,-20), hips=14+4*S(t), chest=6, neck=10, head=(12+6*S(2*t),14*S(t),0), jaw=-8), loop=True)
    # --- attacks
    J2 = dict(jaw=4.)
    A('jab', 24, [(0,'l',{}), (3,'o',D(J2, R(.10,1.08,.88), chest=(-2,-20,0), root=(-.05,-.02,0), head=(0,14,0))), (5,'x',D(R(1.60,1.10,.30), chest=(-6,26,0), hips=(4,6,0), root=(.14,.0,0), head=(0,-20,0), jaw=0)), (8,'l',D(R(1.56,1.08,.24), chest=(-6,28,0), hips=(4,6,0), root=(.15,.0,0), head=(0,-20,0), jaw=0)), (15,'s',D(R(.95,.70,.60), chest=(-3,8,0), root=(.05,-.02,0))), (24,'s',{})])
    A('forward_tilt', 34, [(0,'l',{}), (6,'o',D(R(-.28,1.30,1.05), L(.86,.27,.62,g=1), chest=(4,-36,-6), hips=(6,-8,0), root=(-.10,-.03,0), head=(-4,28,0), jaw=6)), (9,'x',D(R(1.62,1.06,.12), L(.70,.27,.66,g=1), F2(-.52,.16), chest=(-8,42,6), hips=(4,14,0), root=(.24,-.02,0), head=(0,-36,0), jaw=-8)), (13,'o',D(R(1.30,.92,-.46), chest=(-10,52,8), hips=(4,16,0), root=(.27,-.03,0), head=(0,-42,0), jaw=-4)), (22,'s',D(R(1.0,.60,.10), chest=(-6,26,3), root=(.12,-.03,0), head=(0,-18,0))), (34,'s',{})])
    A('up_tilt', 37, [(0,'l',{}), (5,'o',D(R(.62,.34,.90), chest=(-14,-14,0), root=(-.04,-.12,0), head=(12,8,0))), (8,'i',D(R(1.40,1.30,.55), chest=(2,14,0), hips=16, root=(.02,.04,0), head=(6,-6,0), jaw=0)), (11,'l',D(R(.62,2.52,.38), chest=(10,22,0), hips=26, root=(-.02,.15,0), head=(10,-8,0), jaw=-10)), (15,'o',D(R(-.22,2.28,.62), chest=(12,8,0), hips=28, root=(-.04,.14,0), head=(6,0,0), jaw=-6)), (24,'s',D(R(.30,1.30,1.05), hips=12, root=(-.02,.03,0))), (37,'s',{})])
    A('down_tilt', 26, [(0,'l',{}), (4,'o',D(R(.05,.40,1.12), chest=(-16,-24,0), root=(-.03,-.20,0), head=(12,18,0))), (6,'x',D(R(1.48,.20,.40), chest=(-22,30,0), root=(.12,-.24,0), head=(16,-22,0), jaw=0)), (9,'o',D(R(1.30,.22,-.10), chest=(-20,42,0), root=(.12,-.24,0), head=(16,-30,0), jaw=0)), (26,'s',{})])
    barge = D(R(.70,.86,.28,p=(.6,.2,.6)), L(-.10,.60,.95), FR(-.20,.24,.42,-10), FL(-1.02,.20,.40,-50), chest=(-14,46,8), hips=(-2,16,0), root=(.24,-.08,0), head=(6,-40,0), jaw=0)
    A('dash_attack', 45, [(0,'l',D(RUNP, R(1.1,.27,.6,g=1), L(.4,.4,.6), FR(-.9,.25,.4,-40), FL(-.3,.16))), (5,'o',D(R(.10,.95,.80), L(.95,.75,.6), FR(-.95,.22,.42,-45), FL(-.25,.16,.42), chest=(-8,-20,0), root=(.02,-.10,0), head=(0,16,0))), (9,'x',barge), (15,'l',D(barge, FR(-.05,.16,.42), FL(-1.0,.18,.40,-40), root=(.26,-.10,0))), (27,'s',D(R(1.05,.27,.70,g=1), L(.55,.27,.72,g=1), FR(-.30,.16), chest=(-10,14,0), root=(.12,-.12,0))), (45,'s',{})])
    wind = D(UP, H(.02,3.02,.62,p=(-.5,.2,1)), F2(-.62,.16,.46), jaw=2)
    A('forward_smash', 58, [(0,'l',{}), (12,'o',wind), (13,'l',wind), (17,'o',D(wind, H(-.34,2.98,.56,p=(-.5,.2,1)), hips=52, chest=10, root=(-.18,.24,0), jaw=-12)), (20,'I',D(H(1.50,.34,.22), F2(-.42,.16,.46), hips=-6, spine=-6, chest=-26, neck=14, head=(16,0,0), root=(.30,-.10,0), jaw=-14)), (23,'l',D(H(1.52,.30,.22), F2(-.42,.16,.46), hips=-8, spine=-6, chest=-28, neck=14, head=(16,0,0), root=(.32,-.13,0), jaw=-12)), (27,'o',D(H(1.46,.36,.24), F2(-.42,.16,.46), hips=-6, spine=-5, chest=-24, neck=12, head=(14,0,0), root=(.30,-.10,0), jaw=0)), (40,'s',D(H(1.20,.30,.45,g=.6), F2(-.50,.16,.45), chest=-14, root=(.16,-.06,0))), (58,'s',{})])
    A('up_smash', 51, [(0,'l',{}), (7,'o',D(H(.42,.52,1.18), F2(-.56,.16,.50), chest=-20, root=(0,-.22,0), head=(14,0,0), jaw=9)), (8,'l',D(H(.42,.50,1.18), F2(-.56,.16,.50), chest=-20, root=(0,-.23,0), head=(14,0,0), jaw=9)), (11,'i',D(H(.80,1.80,1.10), F2(-.58,.16,.46), hips=24, root=(-.03,.10,0), head=(4,0,0), jaw=-6)), (13,'l',D(H(.34,2.96,.13), F2(-.62,.16,.44), hips=40, chest=6, root=(-.05,.26,0), neck=-4, head=(6,0,0), jaw=-16)), (19,'o',D(H(.34,2.90,.15), F2(-.62,.16,.44), hips=38, chest=6, root=(-.05,.24,0), neck=-4, head=(6,0,0), jaw=-14)), (34,'s',D(H(.70,1.10,1.00), hips=14, root=(-.02,.05,0))), (51,'s',{})])
    split = D(H(.62,.24,1.16), F2(-.50,.16,.60), turn=-62, chest=-12, root=(.04,-.30,0), neck=8, head=(8,-8,0), jaw=-14)      # turned to the camera, a fist to each side
    A('down_smash', 52, [(0,'l',{}), (5,'o',D(H(.40,2.35,1.02), F2(-.60,.16,.52), turn=-50, hips=24, root=(-.04,.10,0), head=(-8,-8,0), jaw=0)), (6,'l',D(H(.40,2.37,1.02), F2(-.60,.16,.52), turn=-52, hips=25, root=(-.04,.11,0), head=(-8,-8,0), jaw=0)), (9,'I',split), (13,'l',D(split, root=(.04,-.33,0), jaw=-10)), (30,'s',D(H(.80,.27,.85,g=1), F2(-.55,.16,.50), turn=-22, chest=-8, root=(.02,-.14,0))), (52,'s',{})])
    spread = D(AIR, H(.36,1.32,1.62), F2(-.30,.50,.34,-10), hips=10, chest=-4, root=(0,.06,0), jaw=-6)
    A('neutral_air', 47, [(0,'l',AIR), (4,'o',D(AIR, H(.7,1.1,.4), F2(-.30,.45,.34,-10), turn=-50)), (7,'l',D(spread, turn=110)), (26,'o',D(spread, turn=660)), (34,'o',D(AIR, turn=720)), (47,'l',D(AIR, turn=720))])
    A('forward_air', 57, [(0,'l',AIR), (12,'o',D(AIR, H(-.05,2.96,.58,p=(-.5,.2,1)), F2(-.85,.10,.36,-45), hips=40, chest=8, neck=-14, head=(-20,0,0), jaw=0)), (15,'l',D(AIR, H(-.36,2.92,.54,p=(-.5,.2,1)), F2(-.95,.12,.36,-50), hips=46, chest=10, neck=-16, head=(-20,0,0), jaw=-10)), (18,'i',D(AIR, H(1.48,1.02,.20), F2(-.40,.30,.36,-10), hips=6, chest=-18, root=(.10,.02,0), jaw=-14)), (21,'l',D(AIR, H(1.18,.24,.22), F2(-.30,.40,.36,-5), hips=-10, chest=-26, root=(.10,.0,0), jaw=-10)), (30,'o',D(AIR, H(.98,.18,.30), F2(-.36,.36,.36,-5), hips=-8, chest=-22, root=(.06,.0,0), jaw=0)), (57,'s',AIR)])
    A('back_air', 38, [(0,'l',AIR), (4,'o',D(AIR, H(.85,1.0,.55), F2(-.18,.62,.34,10), chest=-20, spine=-10, hips=10)), (7,'x',D(AIR, H(1.15,.80,.75), F2(-1.36,.94,.26,-78), hips=-18, chest=10, neck=14, head=(4,-34,0), root=(-.10,.12,0), jaw=-8)), (11,'l',D(AIR, H(1.15,.80,.75), F2(-1.34,.90,.26,-76), hips=-18, chest=10, neck=14, head=(4,-34,0), root=(-.10,.12,0), jaw=-8)), (22,'s',D(AIR, F2(-.70,.30,.36,-30))), (38,'s',AIR)])
    A('up_air', 42, [(0,'l',AIR), (5,'o',D(AIR, H(1.05,.70,.80), hips=4, chest=-22, neck=-26, head=(-20,0,0), root=(0,-.08,0))), (8,'x',D(AIR, H(.10,.62,1.05), F2(-.95,.05,.34,-55), hips=30, chest=12, neck=8, head=(6,0,0), root=(.16,.16,0), jaw=9)), (13,'l',D(AIR, H(.10,.60,1.05), F2(-.95,.05,.34,-55), hips=31, chest=12, neck=8, head=(6,0,0), root=(.16,.16,0), jaw=9)), (26,'s',D(AIR, hips=20)), (42,'s',AIR)])
    A('down_air', 52, [(0,'l',AIR), (10,'o',D(AIR, H(.55,2.0,.95), F2(-.14,.82,.30,10), hips=34, chest=-10, neck=-16, head=(-18,0,0), root=(0,.18,0), jaw=0)), (12,'l',D(AIR, H(.50,2.05,.95), F2(-.14,.86,.30,10), hips=34, chest=-10, neck=-16, head=(-18,0,0), root=(0,.20,0), jaw=0)), (14,'x',D(AIR, H(.35,1.55,1.25), F2(-.22,-.10,.20,0), hips=48, chest=-4, neck=-22, head=(-24,0,0), root=(-.04,.16,0), jaw=-14)), (20,'l',D(AIR, H(.35,1.50,1.25), F2(-.22,-.10,.20,0), hips=48, chest=-4, neck=-22, head=(-24,0,0), root=(-.04,.16,0), jaw=-10)), (36,'s',D(AIR, F2(-.45,.14,.36,-10))), (52,'s',AIR)])
    A('up_special', 55, [(0,'l',{}), (4,'o',D(AIR, H(.50,.60,.55), F2(-.35,.40,.36,-10), chest=-20, turn=-60, root=(0,-.08,0))), (7,'l',D(spread, turn=120)), (40,'l',D(spread, turn=1840)), (48,'o',D(AIR, turn=2160, hips=0)), (55,'l',D(AIR, turn=2160, hips=0))])
    A('grab', 38, [(0,'l',{}), (5,'o',D(H(.62,1.05,1.20), hips=10, root=(-.08,-.02,0), jaw=0)), (8,'x',D(H(1.62,1.0,.36), F2(-.50,.16,.44), hips=6, chest=-10, root=(.22,-.02,0), head=(6,0,0), jaw=-8)), (11,'l',D(H(1.56,.98,.22), F2(-.50,.16,.44), hips=6, chest=-10, root=(.22,-.02,0), head=(6,0,0), jaw=-8)), (22,'s',D(H(1.0,.75,.45), hips=6, root=(.06,-.02,0))), (38,'s',{})])
    A('dash_grab', 47, [(0,'l',RUNP), (6,'o',D(H(.55,.85,1.20), F2(-.7,.16,.44), hips=4, chest=-6, root=(-.02,-.10,0), jaw=0)), (11,'x',D(H(1.66,.86,.36), FR(-.10,.16,.44), FL(-.95,.16,.44,-30), chest=-18, root=(.26,-.16,0), head=(12,0,0), jaw=-8)), (15,'l',D(H(1.60,.84,.22), FR(-.10,.16,.44), FL(-.95,.16,.44,-30), chest=-18, root=(.26,-.16,0), head=(12,0,0), jaw=-8)), (30,'s',D(H(1.0,.60,.5), root=(.10,-.08,0))), (47,'s',{})])
    A('pummel', 7, [(0,'l',D(HOLD, chest=6, neck=16, head=(10,0,0))), (2,'x',D(HOLD, H(1.22,1.02,.32), chest=-18, neck=-18, head=(-12,0,0), root=(.12,0,0), jaw=9)), (7,'s',HOLD)])
    A('forward_throw', 40, [(0,'l',HOLD), (11,'o',D(R(.92,1.30,.70), L(1.05,1.25,.20), chest=(2,-34,0), hips=(16,-14,0), root=(-.16,.0,0), head=(-6,30,0), jaw=2)), (18,'I',D(H(1.62,1.18,.24), F2(-.44,.16,.44), chest=(-8,18,0), hips=8, root=(.26,.0,0), head=(2,-14,0), jaw=-14)), (24,'l',D(H(1.58,1.12,.26), F2(-.44,.16,.44), chest=(-8,20,0), hips=8, root=(.26,.0,0), head=(2,-14,0), jaw=-12)), (40,'s',{})])
    A('back_throw', 38, [(0,'l',HOLD), (5,'s',D(HOLD, H(1.30,1.35,.30), hips=26, root=(-.02,.06,0))), (10,'l',D(H(.34,2.95,.40), F2(-.60,.16,.48), hips=46, chest=8, root=(.0,.22,0), neck=-4, head=(-6,0,0), jaw=0)), (15,'l',D(H(-.62,2.70,.42,p=(.2,.6,1)), F2(-.60,.16,.50), hips=58, chest=22, root=(-.02,.16,0), neck=10, head=(10,0,0), jaw=-8)), (19,'l',D(H(-1.40,1.75,.44,p=(.2,.8,.9)), F2(-.56,.16,.52), hips=62, chest=26, root=(.06,.02,0), neck=2, head=(2,0,0), jaw=-14)), (25,'o',D(H(-1.32,1.55,.46,p=(.2,.8,.9)), F2(-.56,.16,.52), hips=60, chest=24, root=(.06,.0,0), neck=2, head=(2,0,0), jaw=-8)), (38,'s',{})])
    A('up_throw', 40, [(0,'l',HOLD), (8,'o',D(H(1.20,.55,.36), F2(-.56,.16,.48), chest=-20, root=(.04,-.20,0), head=(12,0,0))), (14,'I',D(H(.52,2.96,.42), hips=38, chest=6, root=(-.02,.26,0), neck=0, head=(4,0,0), jaw=-14)), (20,'l',D(H(.50,2.90,.55), hips=36, chest=6, root=(-.02,.24,0), neck=0, head=(4,0,0), jaw=-12)), (40,'s',{})])
    A('down_throw', 46, [(0,'l',HOLD), (10,'o',D(H(.52,2.92,.42), hips=40, chest=4, root=(-.08,.22,0), neck=-14, head=(-16,0,0), jaw=0)), (12,'l',D(H(.44,2.94,.42), hips=42, chest=4, root=(-.08,.23,0), neck=-14, head=(-16,0,0), jaw=-6)), (19,'I',D(H(1.42,.42,.26), F2(-.42,.16,.48), hips=-4, chest=-26, neck=10, head=(12,0,0), root=(.26,-.16,0), jaw=-14)), (26,'l',D(H(1.42,.36,.26), F2(-.42,.16,.48), hips=-4, chest=-28, neck=10, head=(12,0,0), root=(.26,-.18,0), jaw=-10)), (46,'s',{})])
    # --- specials
    beat = lambda right, d=0.: D(UP, R(*((.10,1.80,.18) if right else (.52,2.02,.66)), p=(-.1,-.5,1)), L(*((.52,2.02,.66) if right else (.10,1.80,.18)), p=(-.1,-.5,1)), F2(-.62,.16,.50), hips=(46,0,0), chest=(8,5 if right else -5,0), neck=-14+d, head=(-30-d,0,0), root=(-.10,.20+d*.002,0), jaw=-10-d)
    proud = D(UP, H(.10,1.95,1.25,p=(-.4,-.4,1)), F2(-.62,.16,.54), hips=52, chest=14, neck=-20, head=(-34,0,0), root=(-.10,.24,0), jaw=-24)
    A('neutral_special', 60, [(0,'l',{}), (6,'o',D(UP, H(.42,1.90,.50,p=(-.1,-.5,1)), hips=40, jaw=0))]+[(8+3*i,'x' if i % 2 else 'o',beat(i % 4 < 2, 4*(i % 4 in (1,3)))) for i in range(12)]+[(46,'x',proud), (51,'l',proud), (60,'s',{})])
    scoop = D(R(1.55,.66,.34), L(1.40,.62,.40), FR(-.20,.16,.46), FL(-.92,.16,.42,-26), hips=2, chest=(-20,0,0), root=(.24,-.18,0), head=(14,0,0), jaw=-8)
    A('side_special', 50, [(0,'l',{}), (8,'o',D(H(.40,.80,1.25), F2(-.62,.16,.46), hips=6, chest=(-10,0,0), root=(-.14,-.14,0), head=(4,0,0), jaw=2)), (13,'x',scoop), (17,'l',D(scoop, R(1.30,.80,.10), L(1.20,.74,.16))), (30,'s',D(H(1.0,.50,.5), root=(.10,-.10,0), chest=-8)), (50,'s',{})])
    tucked = lambda b=0.: D(H(.14,1.02+b,.70,p=(-1.,.3,.9)), hips=(38,0,0), spine=4, chest=4, neck=-16, head=(-22,0,0), root=(-.10,.16+b,0), jaw=9)     # upright, like any gorilla with his hands full
    A('carry', 80, lambda t: D(tucked(.008*S(t)), F2(-.56,.16,.44)), loop=True)
    def stroll(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)):
            u = (t+ph) % 1; st = .56
            if u < st: x, y, rr = .30*(1-2*u/st), 0, 0
            else: v = (u-st)/(1-st); x, y, rr = -.30*np.cos(np.pi*v), .13*np.sin(np.pi*v), -20*np.sin(np.pi*v)
            o[n] = (x+.06, y, 0); o[n+'r'] = rr
        p = tucked(.024*C(2*t+.1)); return D(p, o, hips=(38,-5*C(t),4*S(t)), chest=(4,7*C(t),-3*S(t)))
    A('carry_walk', 32, stroll, loop=True)
    A('special_throw', 42, [(0,'l',D(tucked(), F2(-.56,.16,.44))), (9,'o',D(R(-.80,1.30,.90,p=(-.2,.6,1)), L(.80,.90,.60), F2(-.60,.16,.46), hips=(30,-14,0), chest=(8,-38,0), root=(-.20,.08,0), head=(-10,30,0), jaw=2)), (17,'I',D(R(1.62,1.26,.10), L(.10,.70,.90), FR(-.70,.16,.44,-10), FL(-.30,.16,.44), hips=(10,14,0), chest=(-10,34,0), root=(.28,.0,0), head=(2,-28,0), jaw=-16)), (23,'l',D(R(1.52,1.12,-.10), L(.10,.70,.90), FR(-.70,.16,.44,-10), FL(-.30,.16,.44), hips=(8,14,0), chest=(-12,40,0), root=(.29,.0,0), head=(2,-32,0), jaw=-12)), (42,'s',{})])
    lift = D(UP, H(.10,2.98,.72,p=(-.5,.2,1)), FR(-.40,.46,.50,10), FL(-.62,.16,.46), hips=(48,0,0), chest=10, neck=-14, head=(-16,0,0), root=(-.12,.26,0), jaw=-8); law = D(H(.98,.22,.78), F2(-.46,.16,.56), hips=-8, spine=-6, chest=-26, neck=14, head=(8,0,0), root=(.12,-.24,0), jaw=-20)
    A('down_special', 60, [(0,'l',{}), (11,'o',lift), (15,'l',D(lift, root=(-.13,.30,0))), (20,'I',law), (25,'l',D(law, root=(.12,-.27,0))), (29,'o',D(law, root=(.12,-.22,0), jaw=-10)), (42,'s',D(H(.86,.27,.72,g=1), chest=-10, root=(.03,-.10,0))), (60,'s',{})])
    return r
if __name__ == '__main__': animate().glb('glb/gorilla/gorilla.glb')
