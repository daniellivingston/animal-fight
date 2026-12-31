"""Saltwater Crocodile: frame data and performance. A long mouth at one end, a long tail at the other, and patience in between."""
from kin import *
import numpy as np, tiger_moves as T
from tiger_moves import R, L, H, FR, FL, F2, AIR
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-.4,.35,1.)), hL=dict(chain=['armL','foreL','handL'], pole=(-.4,.35,1.)), fR=dict(chain=['thighR','shinR','footR'], pole=(.6,.4,1.)), fL=dict(chain=['thighL','shinL','footL'], pole=(.6,.4,1.)))
BASE = dict(jaw=11., head=(0,0,0))
SNOUT, MID = ('head',(.74,.04,0)), ('head',(.45,.02,0)); TAILS = ['tail1','tail2','tail3','tail4','tail5']
bend = lambda y, p=0: {b: (p*(1 if i else .6), y*(1+.25*i), 0) for i, b in enumerate(TAILS)}
def raw():
    return dict(
        jab=dict(display_name='Objection!', total_frames=22, hitboxes=[hb(5,6,SNOUT,4.4,5.5,361,22.,50.,near=.5)]),
        forward_tilt=dict(display_name='Cross-Examine', total_frames=32, hitboxes=[hb(8,10,SNOUT,5.2,10.5,361,14.,96.,near=.5)]),
        up_tilt=dict(display_name='Higher Court', total_frames=34, hitboxes=[hb(7,11,SNOUT,5.8,8.5,90,34.,98.), hb(7,9,(13,6),5.,8.5,90,34.,98.)]),
        down_tilt=dict(display_name='Undertow', total_frames=27, hitboxes=[hb(7,9,SNOUT,4.6,7.,80,46.,50.,near=.5)]),
        dash_attack=dict(display_name='Surf and Turf', total_frames=45, motion_start=1, motion_end=21, motion_velocity=(2.3,0.), hitboxes=[hb(7,18,SNOUT,4.8,10.,58,58.,68.), hb(7,18,(4,5),5.6,10.,58,58.,68.)]),
        forward_smash=dict(display_name='Swift Justice', total_frames=60, charge_frame=10, motion_start=14, motion_end=18, motion_velocity=(1.8,0.), hitboxes=[hb(16,18,SNOUT,6.4,20.5,361,30.,98.), hb(16,18,(11,6),5.8,18.,361,30.,95.)]),
        up_smash=dict(display_name='Court of Appeal', total_frames=53, charge_frame=7, hitboxes=[hb(12,16,SNOUT,7.,17.,88,34.,96.), hb(12,14,(11,8),6.4,17.,88,34.,96.)]),
        down_smash=dict(display_name='Tail End', total_frames=50, charge_frame=5, hitboxes=[hb(8,10,(-15,4),6.4,14.,28,30.,94.,reverse=True), hb(12,14,(15,4),6.4,14.,28,30.,94.)]),
        neutral_air=dict(display_name='Death Roll', total_frames=46, landing_lag=10, autocancel_before=4, autocancel_after=39, hitboxes=[hb(6,26,(9,6),6.2,8.,361,20.,88.), hb(6,26,(-6,6),6.6,8.,361,20.,88.)]),
        forward_air=dict(display_name='Overruled', total_frames=43, landing_lag=12, autocancel_before=4, autocancel_after=36, hitboxes=[hb(11,14,SNOUT,5.8,13.5,361,20.,95.,near=.55)]),
        back_air=dict(display_name='Dissenting Opinion', total_frames=41, landing_lag=11, autocancel_before=4, autocancel_after=34, hitboxes=[hb(10,13,('tail4',-2,0),5.8,13.,361,15.,98.,reverse=True), hb(10,13,('tail2',0,0),5.4,11.5,361,15.,95.,reverse=True)]),
        up_air=dict(display_name='Jaw Dropper', total_frames=39, landing_lag=9, autocancel_before=4, autocancel_after=32, hitboxes=[hb(8,12,SNOUT,6.6,11.5,84,30.,95.)]),
        down_air=dict(display_name='Case Closed', total_frames=50, landing_lag=15, autocancel_before=4, autocancel_after=44, hitboxes=[hb(15,17,SNOUT,6.4,14.5,275,22.,82.)]),
        up_special=dict(display_name='Breach', total_frames=52, landing_lag=24, motion_start=6, motion_end=26, motion_velocity=(.4,2.15), motion_steer=.8, ends_in_helpless=True, ledge_grab_frame=12, reverse_frame=4, hitboxes=[hb(6,22,SNOUT,6.6,9.,72,56.,74.), hb(6,12,(8,8),6.8,9.,72,56.,74.)]),
        # holds his mouth open for as long as it takes
        neutral_special=dict(display_name='Open and Shut Case', total_frames=44, continues_on_landing=True, charge_frame=9, charge_max=120, charge_power=2., charge_trigger=np.array((14.,5.,5.)), hitboxes=[hb(11,13,SNOUT,6.2,10.,361,32.,88.), hb(11,13,(8,5),5.8,10.,361,32.,88.)]),
        side_special=dict(display_name="You've Been Served", total_frames=54, continues_on_landing=True, low=.6, low_from=8, low_to=26, motion_start=10, motion_end=22, motion_velocity=(2.3,0.), motion_end_speed=.35, one_motion_in_air=True, hitboxes=[dict(grab(12,23,(12,5.5),5.), special_catch=True), dict(grab(12,23,(4,4),5.,near=0), special_catch=True)]),
        special_throw=dict(display_name='Life Sentence', total_frames=74, held_path=[1,12.5,5.5,0,0,0, 7,12,6.5,0,0,0, 43,12,6.5,0,0,1080, 50,14,8,0,0,1080], hitboxes=[throw(f,2.,60,20.,10.) for f in (17,29,41)]+[throw(50,8.,48,58.,66.)]),
        down_special=dict(display_name='Lying in Wait', total_frames=50, continues_on_landing=True, charge_frame=9, charge_max=100, charge_power=1.4, charge_speed=.95, low=.42, low_from=6, low_to=10, hitboxes=[hb(13,16,(10,8),7.4,13.,80,46.,80.), hb(13,16,(5,19),7.2,13.,82,46.,80.), hb(14,16,(1.5,27.5),6.4,13.,84,46.,80.)]),
        grab=dict(display_name='Contempt', total_frames=44, hitboxes=[grab(10,13,MID,5.4)]),
        dash_grab=dict(display_name='Hot Pursuit', total_frames=51, motion_start=1, motion_end=12, motion_velocity=(1.6,0.), hitboxes=[grab(12,15,MID,5.2), grab(12,15,(4,5),5.2,near=0)]),
        pummel=dict(display_name='Grind', total_frames=8, hitboxes=[pummel(2,1.8,2.1)]),
        forward_throw=dict(display_name='Thrown Out', total_frames=40, hitboxes=[throw(17,10.,42,60.,64.)]),
        back_throw=dict(display_name='Overturned', total_frames=42, hitboxes=[throw(19,11.,45,60.,66.,reverse=True)]),
        up_throw=dict(display_name='Out on Bail', total_frames=40, hitboxes=[throw(13,8.,90,72.,50.)]),
        down_throw=dict(display_name='Rolling Recess', total_frames=66, hitboxes=[throw(44,13.,55,55.,62.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('croc', LIMBS, BASE, (-.15,.48,0), tail=TAILS, front=.52, hind=.48, body=.46, side=.9, flex=.6, jaw=(11.,1.15), heel=.6, mid=5.); r.borrow(T, M); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k); F = lambda *p, **k: {**r.fit(D(*p)), **r.norm(k)}
    def crawl(a, up, sway, lift=0.):                                                                      # diagonal pairs, the spine snaking from side to side
        def src(t):
            o = {}
            for n, ph in (('fR',0), ('hL',.06), ('fL',.5), ('hR',.56)):
                u = (t+ph) % 1; st = .56
                if u < st: x, y = a*(1-2*u/st), 0
                else: v = (u-st)/(1-st); x, y = -a*np.cos(np.pi*v), up*np.sin(np.pi*v)
                o[n] = (x, y, (.05 if n[1] == 'R' else -.05)*(y/up)); o[n+'g'] = 1-.6*y/up
            return D(o, root=(0,.02+lift+.016*C(2*t),0), hips=(0,-sway*C(t),3*S(t)), spine=(0,sway*1.1*C(t),0), chest=(0,sway*.8*C(t),-3*S(t)), neck=(0,-sway*.7*C(t),0), head=(0,-sway*.5*C(t),0), **{b: (0, sway*1.5*C(t-.10*(i+1)), 0) for i, b in enumerate(TAILS)})
        return src
    A('walk', 34, crawl(.17,.07,8), loop=True); A('run', 18, crawl(.30,.12,12,.04), loop=True, tail=.6)
    A('idle', 120, lambda t: D(bend(9*S(t),1.5*S(t+.2)), root=(0,-.012+.012*C(t),0), chest=.8*S(t), neck=(1.2*S(t-.05),2*S(t+.3),0), head=(1.5*S(t),0,0), jaw=11-5*max(0,S(t-.15))**2), loop=True)
    gape = lambda j, n, h, c=0, y=0, cy=0, hp=0: dict(jaw=j, neck=(n,y,0), head=(h,y*.8,0), chest=(c,cy,0), hips=(hp,-cy*.6,0))
    A('jab', [(0,'l',{}), (3,'o',F(dict(root=(-.12,.04,0)), **gape(-34,8,18))), (5,'x',F(dict(root=(.34,.02,0)), **gape(17,0,0))), (7,'l',F(dict(root=(.32,.02,0)), **gape(17,0,2))), (13,'s',F(dict(root=(.10,0,0)), **gape(8,0,0))), (22,'s',{})])
    A('forward_tilt', [(0,'l',{}), (6,'o',F(dict(root=(-.16,.02,0)), bend(-24), **gape(-28,6,12,0,22,14))), (8,'x',F(dict(root=(.34,.02,0)), bend(18), **gape(17,0,2,0,-8,-8))), (11,'l',F(dict(root=(.34,.02,0)), bend(26), **gape(17,0,2,0,-16,-14))), (20,'s',F(dict(root=(.12,0,0)), bend(10), **gape(8,0,0,0,-6,-5))), (32,'s',{})])
    A('up_tilt', [(0,'l',{}), (4,'o',F(dict(root=(-.06,-.18,0)), **gape(-26,-8,8))), (7,'x',F(H(.74,.50,.30), dict(root=(.0,.14,0)), bend(0,14), **gape(16,22,26,14,0,0,16))), (11,'l',F(H(.74,.50,.30), dict(root=(.0,.18,0)), bend(0,16), **gape(17,26,32,16,0,0,20))), (20,'s',F(dict(root=(0,.04,0)), **gape(8,8,8,4,0,0,4))), (34,'s',{})])
    A('down_tilt', [(0,'l',{}), (4,'o',F(dict(root=(-.12,-.30,0)), **gape(-26,4,8,0,14,8))), (7,'x',F(dict(root=(.34,-.36,0)), **gape(17,-4,0,-2,-4,-4))), (10,'l',F(dict(root=(.32,-.36,0)), **gape(17,-4,0,-2,-14,-10))), (27,'s',{})])
    slide = F(H(.10,.30,.52), F2(-1.40,.16,.42), dict(root=(.10,-.46,0)), bend(0,6), **gape(-34,6,14,2))
    A('dash_attack', [(0,'l',{}), (5,'o',F(H(.80,.30,.36), dict(root=(-.04,-.20,0)), **gape(-6,2,4))), (7,'x',slide), (16,'l',{**slide, **r.norm(bend(14,6)), 'root.0': .06}), (18,'x',{**slide, **r.norm(gape(17,2,2))}), (24,'o',{**slide, **r.norm(gape(14,2,2))}), (45,'s',{})])
    A('forward_smash', [(0,'l',{}), (10,'o',F(H(.36,.23,.36,g=1), F2(-.70,.10,.30,g=1), dict(root=(-.46,-.24,0)), bend(20,4), **gape(0,4,6,0,6,4))), (11,'l',F(H(.36,.23,.36,g=1), F2(-.70,.10,.30,g=1), dict(root=(-.48,-.25,0)), bend(20,4), **gape(0,4,6,0,6,4))), (14,'i',F(H(1.0,.50,.36), F2(-1.0,.10,.30,g=.8), dict(root=(.14,.16,0)), bend(0,4), **gape(-44,10,26,4,0,0,6))), (16,'x',F(H(1.24,.30,.36), F2(-1.34,.12,.30,g=.6), dict(root=(.56,.0,0)), bend(0,2), **gape(17,-4,-2,-2,0,0,-2))), (19,'l',F(H(1.24,.23,.36), F2(-1.34,.12,.30,g=.6), dict(root=(.54,-.16,0)), bend(0,2), **gape(17,-6,-4,-2,0,0,-2))), (26,'o',F(H(1.0,.23,.36,g=1), dict(root=(.40,-.20,0)), **gape(17,-4,0))), (42,'s',F(dict(root=(.12,-.10,0)), **gape(10,0,0))), (60,'s',{})])
    stand = lambda j, n, h: F(H(.95,1.30,.40), F2(-.46,.10,.30,g=1), dict(root=(.55,.34,0)), dict(tail1=(-60,0,0), tail2=(-12,0,0), tail3=(6,0,0), tail4=(16,0,0), tail5=(12,0,0)), jaw=j, neck=(n,0,0), head=(h,0,0), chest=(12,0,0), spine=(8,0,0), hips=(54,0,0))
    A('up_smash', [(0,'l',{}), (7,'o',F(dict(root=(-.10,-.40,0)), **gape(-4,4,10,0,0,0,-4))), (8,'l',F(dict(root=(-.10,-.41,0)), **gape(-4,4,10,0,0,0,-4))), (11,'i',stand(-44,2,22)), (12,'l',stand(-20,2,10)), (13,'x',stand(17,4,2)), (17,'l',stand(17,4,2)), (22,'o',stand(14,0,-4)), (36,'s',F(dict(root=(.04,-.16,0)), **gape(8,0,0))), (53,'s',{})])
    turn = lambda a, **k: F(H(.62,.23,.36,g=.8), F2(-.72,.10,.32,g=.8), dict(root=(0,-.12,0)), turn=a, **k)
    A('down_smash', [(0,'l',{}), (5,'o',turn(26, **bend(34), neck=(0,18,0), jaw=4)), (6,'l',turn(28, **bend(35), neck=(0,18,0), jaw=4)), (9,'i',turn(-26, **bend(-10), neck=(0,-10,0), jaw=-20)), (13,'l',turn(-180, **bend(-26), neck=(0,-20,0), jaw=-24)), (17,'o',turn(-262, **bend(-34), neck=(0,-14,0), jaw=0)), (30,'s',turn(-360, **bend(-6))), (50,'s',{'turn': -360.})], tail=.35)
    log = {**F(H(.20,.36,.22), F2(-1.30,.26,.20,k=-60), dict(root=(0,-.12,0))), 'jaw': 17.}
    A('roll', 30, [(0,'l',{}), (4,'o',{**log, 'roll': 30.}), (24,'s',{**log, 'roll': 345.}), (30,'s',{'roll': 360.})], tail=.5)
    drill = F(H(.20,.40,.20), F2(-1.36,.30,.18,k=-60), dict(root=(0,.10,0)), jaw=17., tail1=(4,0,0))
    A('neutral_air', [(0,'l',F(AIR)), (5,'o',{**drill, 'roll': -40., 'jaw': -14.}), (7,'l',{**drill, 'roll': 60.}), (26,'l',{**drill, 'roll': 1020.}), (34,'o',{**F(AIR), 'roll': 1080.}), (46,'l',{**F(AIR), 'roll': 1080.})], tail=.5)
    A('forward_air', [(0,'l',F(AIR)), (8,'o',F(AIR, dict(root=(-.20,.16,0)), **gape(-44,14,28,6,0,0,14))), (11,'x',F(AIR, H(1.0,.40,.34), dict(root=(.26,.10,0)), **gape(17,-4,-6,-4,0,0,2))), (15,'l',F(AIR, H(1.0,.40,.34), dict(root=(.26,.04,0)), **gape(17,-10,-12,-6))), (26,'s',F(AIR, **gape(8,0,0))), (43,'s',F(AIR))])
    lash = lambda y, p, **k: F(AIR, dict(root=(.06,.06,0)), bend(y,p), hips=(-6,0,0), neck=(6,24,0), head=(4,20,0), **k)
    A('back_air', [(0,'l',F(AIR)), (6,'o',lash(0,-26,jaw=0.)), (10,'x',lash(0,3,jaw=-20.)), (14,'l',lash(0,9,jaw=-16.)), (24,'s',lash(0,2,jaw=4.)), (41,'s',F(AIR))], tail=.35)
    A('up_air', [(0,'l',F(AIR)), (5,'o',F(AIR, dict(root=(0,-.12,0)), **gape(-40,-6,14,-6))), (8,'x',F(AIR, H(.80,.60,.40), F2(-1.0,.0,.30,k=-40), dict(root=(.20,.30,0), tail1=(-30,0,0)), **gape(17,18,20,14,0,0,34))), (13,'l',F(AIR, H(.80,.60,.40), F2(-1.0,.0,.30,k=-40), dict(root=(.20,.32,0), tail1=(-30,0,0)), **gape(17,20,26,14,0,0,36))), (24,'s',F(AIR, **gape(8,4,4,2,0,0,14))), (39,'s',F(AIR))])
    A('down_air', [(0,'l',F(AIR)), (11,'o',F(AIR, dict(root=(0,.40,0), tail1=(10,0,0)), **gape(-46,2,24,0,0,0,-10))), (15,'x',F(AIR, H(.60,.60,.44), F2(-1.0,.70,.34), dict(root=(-.16,.56,0), tail1=(24,0,0)), **gape(17,-22,-18,-20,0,0,-34))), (19,'l',F(AIR, H(.60,.60,.44), F2(-1.0,.70,.34), dict(root=(-.16,.54,0), tail1=(24,0,0)), **gape(17,-22,-20,-20,0,0,-34))), (32,'s',F(AIR, **gape(8,0,0,0,0,0,-6))), (50,'s',F(AIR))])
    leap = lambda j, h: F(AIR, H(.56,.30,.36), F2(-1.10,.10,.28,k=-60), dict(root=(.30,.24,0), tail1=(-20,0,0), tail2=(-6,0,0)), jaw=j, neck=(6,0,0), head=(h,0,0), chest=(8,0,0), hips=(56,0,0))
    A('up_special', [(0,'l',{}), (5,'o',F(dict(root=(-.10,-.40,0)), **gape(0,6,10))), (7,'x',leap(-44,16)), (18,'l',leap(-44,16)), (21,'x',leap(17,0)), (28,'l',leap(17,-4)), (40,'s',F(AIR)), (52,'s',F(AIR, hips=-8.))])
    clamp = lambda j, x: F(H(1.0,.23,.36,g=.8), F2(-1.0,.10,.30,g=.8), dict(root=(x,-.10,0)), **gape(j,0,2 if j > 0 else 14))
    A('grab', [(0,'l',{}), (6,'o',F(dict(root=(-.30,-.10,0)), **gape(-30,6,16))), (10,'x',clamp(-34,.50)), (13,'x',clamp(12,.50)), (24,'s',clamp(10,.20)), (44,'s',{})])
    A('dash_grab', [(0,'l',{}), (7,'o',F(dict(root=(-.10,-.20,0)), **gape(-30,6,16))), (12,'x',clamp(-34,.46)), (15,'x',clamp(12,.46)), (28,'s',clamp(10,.16)), (51,'s',{})])
    hold = F(H(.70,.23,.34,g=1), jaw=3., neck=(4,0,0), head=(8,0,0), chest=(3,0,0)); A('hold', 60, lambda t: {**hold, 'neck.0': 4+2*S(t), 'root.1': .004*S(t)}, loop=True); A('pummel', [(0,'l',hold), (2,'x',{**hold, 'head.0': 0., 'head.2': 22., 'jaw': 11.}), (8,'s',hold)])
    A('down_throw', [(0,'l',hold), (8,'o',{**hold, 'root.1': -.10, 'neck.0': 0., 'roll': -30.}), (42,'l',{**hold, **F(H(.30,.40,.24), F2(-1.20,.34,.22)), 'root.1': .02, 'neck.0': 0., 'head.0': 2., 'jaw': 5., 'roll': 1080.}), (44,'x',{**hold, 'root.0': .16, 'jaw': -34., 'head.0': 10., 'roll': 1080.}), (50,'l',{**hold, 'root.0': .16, 'jaw': -24., 'head.0': 8., 'roll': 1080.}), (66,'s',{'roll': 1080.})], tail=.5)
    # --- specials
    agape = lambda j=-52, h=30, x=-.18, y=-.20: F(H(.72,.23,.44,g=1), F2(-.72,.10,.36,g=1), dict(root=(x,y,0)), bend(14,5), **gape(j,8,h,4,0,0,2))
    snap = F(H(.98,.23,.40,g=.9), F2(-1.06,.10,.32,g=.7), dict(root=(.34,-.12,0)), bend(0,2), **gape(17,-4,-2,-2,0,0,-2))
    A('neutral_special', [(0,'l',{}), (9,'o',agape()), (10,'l',agape(-54,32,-.20)), (11,'x',snap), (15,'l',{**snap, **r.norm(dict(head=(-6,0,0)))}), (24,'o',F(H(.90,.23,.40,g=1), dict(root=(.22,-.10,0)), **gape(12,0,2))), (44,'s',{})], tail=.4)
    r.anim('neutral_special_charge', 90, lambda t: {**agape(-52+1.5*S(3*t), 30+.8*S(t)), **r.norm(bend(14+10*max(0,S(t))**3*S(6*t),5)), 'chest.0': 3+1.0*S(t)}, loop=True)                     # nothing moves but the breath and, now and then, the tail
    serve = lambda j, h, x=.10: F(H(.50,.30,.50), F2(-1.36,.14,.40), dict(root=(x,-.44,0)), bend(0,5), **gape(j,6,h,2))
    A('side_special', [(0,'l',{}), (7,'o',F(H(.66,.23,.42,g=1), F2(-.66,.10,.34,g=1), dict(root=(-.34,-.34,0)), bend(16,3), **gape(2,4,10))), (11,'x',serve(-46,26)), (22,'l',serve(-46,26,.14)), (25,'x',serve(17,0,.16)), (34,'o',F(dict(root=(.12,-.24,0)), **gape(12,0,2))), (54,'s',{})], tail=.5)
    grip = {**hold, 'jaw': -2., 'neck.0': 2., 'head.0': 6.}; spun = {**grip, **F(H(.30,.40,.24), F2(-1.20,.34,.22)), 'root.1': .03, 'neck.0': 0., 'head.0': 2., 'jaw': -4.}; fling = lambda j, h: F(H(1.0,.50,.36), F2(-.90,.10,.32,g=.8), dict(root=(.20,.10,0), turn=0), bend(0,6), **gape(j,12,h,8,0,0,16))
    A('special_throw', [(0,'l',grip), (7,'o',{**grip, 'root.1': -.10, 'roll': -20.}), (43,'l',{**spun, 'roll': 1080.}), (47,'o',{**F(dict(root=(-.10,-.24,0)), **gape(-2,-8,-6)), 'roll': 1080.}), (50,'x',{**fling(-46,26), 'roll': 1080.}), (57,'l',{**fling(-34,22), 'roll': 1080.}), (74,'s',{'roll': 1080.})], tail=.5)
    LOW = dict(hR=(.03,0,.13), hL=(.03,0,-.13), fR=(-.08,0,.10), fL=(-.08,0,-.10), hRg=1, hLg=1, fRg=1, fLg=1, root=(0,-.165,0), neck=(2,0,0), head=(5,0,0), jaw=13.); flat = r.norm(LOW)                      # belly on the ground, eyes just above it
    def prowl(t):
        q = r.norm(crawl(.13,.035,13)(t)); o = {**q, **{k: v for k, v in flat.items() if k[0] not in 'hf' or k == 'head.0'}}
        for n in ('hR','hL','fR','fL'): o[n+'.0'] = q[n+'.0']+flat[n+'.0']; o[n+'.2'] = q.get(n+'.2', 0)+flat[n+'.2']
        o['root.1'] = -.165+.008*C(2*t); return o
    A('down_special', [(0,'l',{}), (5,'o',flat), (9,'l',flat), (11,'o',{**flat, 'root.0': -.10, 'root.1': -.18, 'jaw': 6.}), (12,'l',stand(-44,2,20)), (14,'x',stand(17,4,2)), (18,'l',stand(17,4,2)), (24,'o',stand(14,0,-4)), (36,'s',F(dict(root=(.04,-.16,0)), **gape(8,0,0))), (50,'s',{})])
    r.anim('down_special_charge', 40, prowl, loop=True)
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/croc/croc.glb')
