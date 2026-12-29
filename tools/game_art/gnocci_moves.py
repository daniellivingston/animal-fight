"""Gnocci: frame data and performance. One paw behind the back, the other around a mug that has never lost a drop."""
from rig import Rig
from common import *
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-.7,-1,.7)), hL=dict(chain=['armL','foreL','handL'], pole=(-.7,-1,.7)), fR=dict(chain=['thighR','shinR','footR'], pole=(1,.3,.15)), fL=dict(chain=['thighL','shinL','footL'], pole=(1,.3,.15)))
R, L, H = ends((.34,.70,.30), 'h'); FR, FL, F2 = ends((-.01,.085,.172), 'f'); TAIL = lambda *a: {f'tail{i+1}.0': float(v) for i, v in enumerate(a)}
MUG, BACK = R(.36,.76,.24), L(-.20,.60,.05,p=(-1,.2,1.4))
BASE = D(MUG, BACK, cupa=2.)                                                          # the mug stays level, whatever happens to the cat
WHIP = lambda *d, body=0.: aim([f'tail{i}' for i in range(1,6)], [201,151,99,61,96], d, body)
def hit(r, dmg, ang, bk, kg, **k): return dict(radius=r, damage=dmg, angle=ang, base_knockback=bk, knockback_growth=kg, **k)
def raw():
    both = lambda s, e, x, y, r, dmg, ang, bk, kg, **k: [hb(s,e,(q*x,y),r,dmg,ang,bk,kg,away=True,**k) for q in (1,-1)]
    return dict(
        jab=dict(display_name='Espresso Shot', total_frames=25, supply=3, hitboxes=[], projectiles=[dict(spawn_frame=8, offset=(7.5,9), velocity=(2.1,.75), gravity=.10, lifetime=34, end_strength=.7, scene='drop', hit=hit(3.0,6.,55,30.,38.))]),
        refill=dict(display_name='Refill', total_frames=42, refill_frame=30, hitboxes=[]),
        forward_tilt=dict(display_name='A Slap in the Face', total_frames=28, hitboxes=[hb(7,9,('handL',1.5,0),5.,8.5,361,14.,94.,near=.5)]),
        up_tilt=dict(display_name='Cheers', total_frames=28, hitboxes=[hb(6,10,('cup',0,1),6.4,7.,90,34.,97.), hb(6,8,(7,9),5.2,7.,90,34.,97.)]),
        down_tilt=dict(display_name='Footnote', total_frames=22, hitboxes=[hb(6,8,('footR',1.8,0),4.8,6.5,74,38.,54.,near=.45)]),
        dash_attack=dict(display_name='Morning Rush', total_frames=38, motion_start=1, motion_end=15, motion_velocity=(2.2,0.), hitboxes=[hb(7,14,('footR',1.5,1),5.4,9.,56,56.,68.,near=.4)]),
        forward_smash=dict(display_name='French Press', total_frames=47, charge_frame=10, motion_start=14, motion_end=18, motion_velocity=(1.5,0.), hitboxes=[hb(17,20,('handL',2,0),6.2,16.5,361,30.,97.,near=.5)]),
        up_smash=dict(display_name='Rise and Grind', total_frames=45, charge_frame=6, hitboxes=[hb(11,15,('handL',0,1),6.8,15.,88,32.,97.), hb(11,13,(6,9),6.,15.,88,32.,97.)]),
        down_smash=dict(display_name='Ground Coffee', total_frames=44, charge_frame=4, hitboxes=both(7,14,9.5,3.5,6.,12.,30,30.,93.)),
        neutral_air=dict(display_name='Whirled Peas', total_frames=39, landing_lag=7, autocancel_before=4, autocancel_after=32, hitboxes=[hb(5,8,(0,8),9.4,8.,361,20.,90.), hb(9,21,(0,8),8.2,5.5,361,20.,85.)]),
        forward_air=dict(display_name='Dark Roast', total_frames=37, landing_lag=9, autocancel_before=4, autocancel_after=31, hitboxes=[hb(9,12,('footR',2,0),5.8,11.,361,20.,96.,near=.45)]),
        back_air=dict(display_name='Tail Coat', total_frames=34, landing_lag=9, autocancel_before=4, autocancel_after=28, hitboxes=[hb(8,11,(-12.5,8),5.6,11.5,361,15.,98.,reverse=True), hb(8,11,(-5,8),5.,9.5,361,15.,95.,reverse=True)]),
        up_air=dict(display_name='Top Hat', total_frames=32, landing_lag=7, autocancel_before=4, autocancel_after=26, hitboxes=[hb(6,10,('footR',0,0),6.8,8.5,84,28.,95.)]),
        down_air=dict(display_name='Coffee Grinder', total_frames=43, landing_lag=12, autocancel_before=4, autocancel_after=38, hitboxes=[hb(s,s+1,(0,1.5),6.4,1.8,270,0.,100.,set_knockback=12.,group=g) for g, s in enumerate((9,13,17,21))]+[hb(25,27,(0,1),7.,6.,55,34.,92.,group=4)]),
        neutral_special=dict(display_name='Frame Mog', total_frames=80, landing_lag=10, continues_on_landing=True, grown=1.3, grown_from=27, grown_to=62, hitboxes=[hb(37,41,(0,11),30.,17.,38,52.,84.,away=True,only_if_watching=True)]),
        up_special=dict(display_name='Caffeine Rush', total_frames=48, landing_lag=20, motion_start=13, motion_end=25, motion_aim_speed=4.7, motion_end_speed=.35, ends_in_helpless=True, ledge_grab_frame=15, hitboxes=[hb(13,25,(0,8),7.2,8.5,361,48.,70.,away=True)]),
        grab=dict(display_name='A Word, Please', total_frames=35, hitboxes=[grab(7,8,('handL',1,0),5.,near=.45)]),
        dash_grab=dict(display_name='Business Lunge', total_frames=43, motion_start=1, motion_end=10, motion_velocity=(1.6,0.), hitboxes=[grab(10,12,('handL',1,0),5.,near=.4)]),
        pummel=dict(display_name='Tsk', total_frames=6, hitboxes=[pummel(1,1.3,1.9)]),
        forward_throw=dict(display_name='Good Day, Sir', total_frames=36, hitboxes=[throw(15,9.,43,60.,63.)]),
        back_throw=dict(display_name='I Said Good Day', total_frames=37, hitboxes=[throw(17,10.,45,58.,67.,reverse=True)]),
        up_throw=dict(display_name='High Tea', total_frames=36, hitboxes=[throw(12,7.5,90,70.,50.)]),
        down_throw=dict(display_name='Decaffeinated', total_frames=41, hitboxes=[throw(19,6.5,75,62.,41.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Rig('gnocci', LIMBS, BASE, (-.02,.82,0), tail=[f'tail{i}' for i in range(1,6)]); r.mid = 8.; A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k)
    PL = F2(-.01,.085,.19); AIR = D(FR(.10,.24,.18,r=-14), FL(-.10,.16,.18,r=-34), L(-.06,.66,.36), hips=-3., root=(0,.02,0), **TAIL(8,4,0,0,0)); SQ = D(F2(-.01,.085,.21), R(.36,.62,.26), root=(-.02,-.17,0), hips=-10., spine=-4., neck=6., head=6., **TAIL(-8,0,0,0,0))
    LUNGE = D(FR(.26,.085,.18), FL(-.30,.10,.18,r=-24)); HIGH = R(.02,1.00,.40)
    def walk(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)): x, y, g = cyc((t+ph) % 1, .58, .17, .10); o[n] = (x, y, 0); o[n+'r'] = -24*(y/.10)
        return D(o, MUG, BACK, root=(0,-.012+.016*C(2*t),0), hips=(-1,4*S(t),3*S(t)), chest=(3,-6*S(t),-3*S(t)), head=(3,2*S(t),0), **TAIL(-4+3*S(2*t),0,0,0,0), **{'tail2.1': 14*S(t), 'tail3.1': 12*S(t-.1)})
    def run(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)): x, y, g = cyc((t+ph) % 1, .36, .32, .26, .8); o[n] = (x+.02, y, 0); o[n+'r'] = -60*(y/.26)
        return D(o, R(.40,.80+.02*S(2*t),.24), L(-.16+.24*S(t),.66,.26), root=(.03,.02+.045*C(2*t),0), hips=(-15,10*S(t),0), spine=-4, chest=(-2,-14*S(t),0), neck=8, head=(10,4*S(t),0), **TAIL(24+6*S(2*t),-6,-10,-10,-8))
    rise = D(FR(.06,-.02,.15,r=-60), FL(-.10,.02,.15,r=-70), L(-.16,.74,.40), hips=4., root=(0,.06,0), **TAIL(22,8,2,0,0)); tuck = D(F2(.14,.40,.16,r=10), H(.26,.62,.10), hips=-34., spine=-24., chest=-22., neck=-16., head=-16., root=(0,-.18,0), **TAIL(40,30,30,20,10))
    hold = D(L(.50,.76,.10), PL, hips=-3., chest=(0,-12,0), head=(0,10,0), root=(.03,-.02,0))
    K = dict(idle_frames=168, idle=D(PL, MUG, BACK), walk=(30,walk), run=(20,run), brake=D(FR(.22,.085,.20,r=12), FL(-.06,.085,.20), R(.34,.84,.26), L(-.20,.80,.44), root=(-.12,-.09,0), hips=14., neck=-6., **TAIL(-10,0,0,0,0)), squat=SQ, push=rise, rise=rise, peak=D(AIR, FR(.14,.26,.17,r=0)), coil=D(AIR, tuck), air=AIR,
        fall=D(AIR, FR(.08,.14,.20,r=-20), FL(-.12,.10,.20,r=-34), R(.34,.88,.26), L(-.10,.84,.44), **TAIL(24,10,4,0,0)), helpless=D(AIR, F2(-.04,.10,.22,r=-36), L(-.06,.90,.50), hips=8., neck=-8., head=-12.), land0=D(PL, root=(0,-.04,0)), land=SQ, crouch=D(SQ, L(.10,.42,.26), root=(0,-.25,0), hips=-20., spine=-10., chest=-6., neck=16., head=18., **TAIL(-20,6,8,8,6)),
        shield=D(R(-.06,.74,.36), L(.40,1.08,.02,p=(.2,-1,1)), PL, root=(-.04,-.07,0), hips=4., chest=(-4,-26,0), neck=-4., head=(-6,20,0)), tuck=tuck, slip=D(R(.30,.84,.22), F2(-.03,.085,.14), root=(-.12,-.06,-.28), hips=(4,-14,14), chest=(0,-14,6), head=(2,24,-6)), air_slip=D(AIR, R(.30,.84,.22), hips=(-8,0,16), chest=(-6,0,8), turn=-40., root=(0,.04,-.10)),
        hurt1=D(R(.30,.90,.36), L(-.20,.86,.44), PL, hips=10., chest=10., neck=8., head=(10,-14,0), root=(-.14,-.02,0), **TAIL(-14,0,0,0,0)), hurt2=D(R(.34,.70,.34), L(.10,.52,.40), PL, hips=-8., spine=-8., chest=(-10,14,0), neck=-8., head=(-10,16,0), root=(-.12,-.09,0)), tumble=D(R(.26,1.06,.34), L(-.10,1.02,.44), F2(.10,.40,.22,r=20), hips=24., chest=8., neck=6., head=4., root=(0,-.02,0), **TAIL(10,8,6,4,2)),
        lie=D(R(.62,.44,.34,p=(0,1,.6)), L(.40,.12,.40,p=(0,1,.6)), F2(-.46,.12,.20,r=-40), root=(-.10,-.27,0), hips=-70., spine=-6., chest=-4., neck=26., head=(28,0,0), **TAIL(60,4,0,0,0)), rouse=D(SQ, L(.30,.36,.28), root=(0,-.23,0), hips=-24.), dizzy=D(R(.34,.70,.30), L(.04,.52,.36), F2(-.01,.085,.23), root=(0,-.06,0), hips=-4., chest=-6., neck=-4., head=-6.),
        hang=D(R(.18,1.06,.40), L(.52,1.34,.12,p=(-.2,-1,.6)), F2(-.02,-.02,.18,r=-60), root=(.04,-.10,0), hips=6., **TAIL(34,4,0,0,0)), climb=D(L(.46,.80,.16), F2(.10,.28,.18,r=0), root=(0,.02,0), hips=-16.), hold=hold, held=D(R(.34,.92,.34), L(-.04,.84,.42), F2(.02,.09,.20,r=-34), hips=8., chest=6., neck=6., head=4., root=(0,.06,0), **TAIL(14,4,0,0,0)))
    sway = lambda a, f=2: {f'tail{i+1}.1': (a*(1+.35*i), f, -.10*i) for i in range(5)}
    W = dict(idle={'root.1': (.008,3,0), 'chest.0': (1.2,3,.1), 'hR.1': (.010,3,.2), **sway(6)}, fall={'hL.1': (.05,1,.4), 'fR.0': (.04,1,.2), 'fL.0': (.04,1,.7), 'tail1.0': (5,1,0)}, helpless={'hL.1': (.10,2,.5), 'head.2': (7,1,0), 'fR.0': (.06,2,.2), 'fL.0': (.06,2,.7)}, crouch={'chest.0': (1,2,.1), **sway(5)}, shield={'root.1': (.005,1,0)}, tumble={'hL.0': (.12,1,.4), 'hR.1': (.05,1,0), 'fR.1': (.06,1,.2), 'fL.1': (.06,1,.7), 'head.1': (8,1,0), 'tail1.0': (14,1,.2)}, dizzy={'root.0': (.05,1,0), 'hips.2': (6,1,.1), 'neck.0': (6,1,.25), 'head.1': (12,1,0), 'head.2': (14,1,0), 'hL.1': (.05,1,.6)}, hang={'fR.0': (.05,1,0), 'fL.0': (.05,1,.4)}, hold={'root.1': (.006,1,0)}, held={'fR.0': (.08,2,0), 'fL.0': (.08,2,.5), 'head.1': (10,1,0), 'hL.1': (.08,2,.7), 'tail1.0': (12,2,.1)})
    states(r, K, W)
    sip = lambda w: D(R(.36-.02*w,.76+.32*w,.24-.13*w,p=(-.4,-1,.7+.5*w)), {'cup.0': 34*w, 'cup.1': -10*w, 'head.0': 3+7*w, 'neck.0': 2*w})
    def idle(t):
        w = float(np.interp(t, [.42,.52,.66,.76], [0,1,1,0])); w = w*w*(3-2*w); p = D(PL, BACK, sip(w), root=(0,.008*S(3*t)-.006,0), chest=1.2*S(3*t+.1)); p['head.1'] = -10*(1-w)*max(S(t*1.6),0); return D(p, {f'tail{i+1}.1': 6*(1+.35*i)*S(2*t-.10*i) for i in range(5)})
    A('idle', 200, idle, loop=True)
    A('jab', [(0,'l',{}), (5,'o',D(R(.08,.74,.34), PL, chest=(4,10,0), head=(0,-8,0), root=(-.05,-.02,0))), (8,'x',D(R(.60,.96,.16), PL, {'cup.0': -52.}, chest=(-3,18,0), hips=(-2,6,0), head=(0,-18,0), root=(.10,-.02,0))), (11,'l',D(R(.58,.94,.12), PL, {'cup.0': -46.}, chest=(-3,20,0), hips=(-2,6,0), head=(0,-20,0), root=(.10,-.02,0))), (18,'s',D(R(.42,.80,.22), root=(.03,0,0))), (27,'s',{})])
    pour = D(R(.42,.72,.20), L(.66,1.10,.04,p=(-.2,-1,1.2)), PL, chest=(-4,-14,0), hips=-4., head=(-8,4,0), neck=-2., root=(.01,-.01,0))
    A('refill', [(0,'l',{}), (9,'s',pour), (13,'s',pour), (32,'l',D(pour, R(.42,.70,.20))), (37,'s',D(PL, sip(.6))), (46,'s',{})])
    A('forward_tilt', [(0,'l',{}), (4,'o',D(L(-.24,.92,.42), R(.22,.72,.34), PL, hips=(2,10,0), chest=(2,28,0), head=(0,-30,0), root=(-.08,-.03,0))), (7,'x',D(L(.66,.92,-.10), R(.02,.76,.44), LUNGE, hips=(-4,-10,0), chest=(-4,-34,0), head=(0,36,0), root=(.24,-.05,0))), (10,'l',D(L(.60,.84,-.26), R(.02,.76,.44), LUNGE, hips=(-4,-12,0), chest=(-4,-42,0), head=(0,42,0), root=(.25,-.06,0))), (18,'s',D(L(.30,.66,.14), root=(.10,-.03,0), chest=(0,-10,0))), (28,'s',{})])
    A('up_tilt', [(0,'l',{}), (4,'o',D(R(.26,.56,.30), PL, root=(-.02,-.14,0), hips=-6., chest=-6., head=8.)), (6,'x',D(R(.22,1.40,.12,p=(.3,-1,.8)), PL, hips=6., chest=(8,10,0), neck=4., head=(14,-8,0), root=(.03,.04,0))), (10,'l',D(R(.16,1.42,.12,p=(.3,-1,.8)), PL, hips=7., chest=(9,10,0), neck=4., head=(14,-8,0), root=(.03,.04,0))), (19,'s',D(R(.32,.96,.22), hips=2.)), (28,'s',{})])
    low = D(SQ, FR(.40,.12,.10,r=6), L(-.24,.56,.36), root=(-.02,-.18,0), hips=16., chest=-4., neck=-4., head=-6.)
    A('down_tilt', [(0,'l',{}), (4,'o',D(SQ, FR(-.06,.26,.18,r=-10), root=(-.06,-.16,0))), (6,'x',D(low, root=(.10,-.18,0))), (9,'l',D(low, root=(.10,-.19,0))), (15,'s',D(SQ, FR(.12,.12,.18))), (22,'s',{})])
    slide = D(FR(.52,.20,.10,r=14), FL(-.12,.16,.16,r=-50), R(.10,.96,.36), L(-.36,.60,.34), hips=34., chest=-10., neck=-14., head=-12., root=(-.02,-.16,0), **TAIL(-30,10,6,4,0))
    A('dash_attack', [(0,'l',D(FR(.06,.20,.17), root=(0,-.04,0), hips=-8.)), (7,'x',slide), (14,'l',slide), (24,'s',D(SQ, root=(0,-.12,0))), (38,'s',{})])
    wind = D(L(-.34,.86,.44), HIGH, FR(.06,.085,.18), FL(-.18,.085,.19), hips=(6,14,0), chest=(6,34,0), head=(0,-40,0), root=(-.16,-.08,0)); press = D(L(.78,.90,.02,p=(-.4,-1,.6)), R(-.14,1.00,.46), LUNGE, FR(.34,.085,.18), hips=(-8,-12,0), chest=(-8,-34,0), neck=2., head=(6,40,0), root=(.34,-.10,0), **TAIL(16,6,0,0,0))
    A('forward_smash', [(0,'l',{}), (10,'o',wind), (11,'l',D(wind, root=(-.17,-.09,0))), (14,'o',D(wind, FR(.20,.20,.17), root=(-.10,-.03,0))), (17,'I',press), (21,'l',D(press, root=(.35,-.12,0))), (34,'s',D(L(.40,.72,.16), LUNGE, root=(.16,-.07,0), chest=(-2,-12,0), head=(2,12,0))), (50,'s',{})])
    up = D(L(.24,1.66,-.02,p=(.3,-1,.8)), R(-.20,.96,.46), FR(.06,.02,.14,r=-60), FL(-.08,.18,.16,r=-30), hips=(6,0,0), chest=(10,-20,0), neck=4., head=(16,14,0), root=(.02,.08,0))
    A('up_smash', [(0,'l',{}), (6,'o',D(SQ, L(.02,.40,.36), root=(-.02,-.25,0), hips=(-16,16,0), chest=(-8,20,0), head=(12,-24,0))), (7,'l',D(SQ, L(.02,.40,.36), root=(-.02,-.26,0), hips=(-16,16,0), chest=(-8,20,0), head=(12,-24,0))), (10,'i',D(up, L(.42,1.05,.10), turn=120., all=(0,.10,0))), (12,'x',D(up, turn=360., all=(0,.30,0))), (16,'l',D(up, turn=360., all=(0,.32,0))), (26,'i',D(SQ, turn=360.)), (45,'s',D(turn=360.))], tail=.7)
    whirl = lambda a: D(SQ, FR(.36,.12,.18,r=4), L(.30,.40,.40), R(.06,.98,.30), root=(0,-.20,0), hips=-6., turn=a, **WHIP(190,176,174,178,182,body=-6))
    A('down_smash', [(0,'l',{}), (4,'o',whirl(40.)), (5,'l',whirl(43.)), (7,'i',whirl(-60.)), (14,'l',whirl(-560.)), (24,'o',D(SQ, turn=-720.)), (44,'s',D(turn=-720.))], tail=.4)
    spin = lambda a: D(AIR, FR(.36,.30,.16,r=20), FL(-.10,.18,.16,r=-50), R(.30,.92,.26), L(-.10,.86,.46), turn=a, **WHIP(180,176,176,178,180,body=-3))
    A('neutral_air', [(0,'l',AIR), (3,'o',D(AIR, tuck, R(.30,.76,.20), turn=40.)), (5,'x',spin(-60.)), (21,'l',spin(-690.)), (30,'o',D(AIR, turn=-720.)), (39,'l',D(AIR, turn=-720.))], tail=.5)
    A('forward_air', [(0,'l',AIR), (6,'o',D(AIR, FR(-.08,.44,.17,r=-20), L(.24,.80,.30), hips=-8., root=(-.02,.04,0))), (9,'x',D(AIR, FR(.44,.44,.06,r=30), FL(-.16,.14,.16,r=-50), L(-.36,.80,.34), R(.02,.98,.36), hips=24., chest=-8., neck=-10., head=-10., root=(.10,.06,0))), (13,'l',D(AIR, FR(.42,.40,.06,r=26), FL(-.16,.14,.16,r=-50), L(-.36,.80,.34), R(.02,.98,.36), hips=22., chest=-8., neck=-10., head=-10., root=(.10,.05,0))), (22,'s',AIR), (37,'s',AIR)])
    A('back_air', [(0,'l',AIR), (5,'o',D(AIR, hips=8., **TAIL(56,40,30,20,10))), (8,'x',D(AIR, hips=-22., chest=6., neck=8., head=(8,20,0), root=(.08,.04,0), **WHIP(186,180,176,174,172,body=-22))), (12,'l',D(AIR, hips=-22., chest=6., neck=8., head=(8,20,0), root=(.08,.04,0), **WHIP(184,178,174,172,170,body=-22))), (22,'s',AIR), (34,'s',AIR)], tail=.35)
    flip = lambda a, **k: D(AIR, FR(.10,-.10,.12,r=-50), FL(-.06,.24,.16,r=-20), R(.34,.80,.20), L(-.20,.80,.36), chest=4., spin=a, **k)
    A('up_air', [(0,'l',AIR), (4,'o',D(AIR, tuck, R(.30,.76,.20), spin=30.)), (6,'x',flip(140.)), (10,'l',flip(215.)), (18,'o',D(AIR, spin=360.)), (32,'l',D(AIR, spin=360.))], tail=.6)
    drill = lambda a: D(AIR, F2(-.01,-.08,.07,r=-70), R(.16,1.02,.30), L(.10,1.02,.30), hips=2., root=(0,.14,0), turn=a, **TAIL(60,20,10,0,0))
    A('down_air', [(0,'l',AIR), (6,'o',D(AIR, F2(.02,.34,.15,r=0), R(.30,.92,.24), hips=-8., root=(0,.06,0))), (9,'x',drill(-90.)), (27,'l',drill(-1350.)), (34,'o',D(AIR, turn=-1440.)), (45,'l',D(AIR, turn=-1440.))], tail=.3)
    pose = D(PL, F2(-.01,.085,.24), R(.10,1.10,.62,p=(0,-1,1)), L(.10,1.10,.62,p=(0,-1,1)), turn=-68., chest=6., neck=4., head=(-4,0,0))
    A('neutral_special', [(0,'l',{}), (9,'s',D(PL, sip(1.), turn=-20.)), (16,'l',D(PL, sip(1.), turn=-24.)), (21,'s',D(PL, R(.34,.70,.40), L(.30,.70,.40), turn=-68., head=(-10,0,0), root=(0,-.05,0))), (26,'i',D(pose, root=(0,.03,0))), (62,'l',D(pose, root=(0,-.04,0))), (70,'o',D(PL, R(.36,.74,.28), L(.20,1.12,.06,p=(.2,-1,1)), turn=-24., head=(-4,10,0))), (76,'l',D(PL, R(.36,.74,.28), L(.20,1.14,.06,p=(.2,-1,1)), turn=-20., head=(-2,10,0))), (88,'s',{})])
    dash = D(FR(-.06,-.10,.10,r=-70), FL(-.10,-.06,.10,r=-74), R(.10,.62,.24), L(.04,.56,.24), hips=6., chest=2., neck=2., head=(0,0,0), root=(0,.05,0), **TAIL(24,10,-4,-6,-4))
    A('up_special', [(0,'l',{}), (6,'s',D(PL, sip(1.), {'cup.0': 62.}, head=(16,0,0))), (9,'l',D(PL, sip(1.), {'cup.0': 74.}, head=(20,0,0), root=(.006,0,0))), (12,'o',D(SQ, R(.30,.66,.24), root=(-.04,-.20,0), hips=-14.)), (14,'x',D(dash, spin=-90.)), (25,'l',D(dash, spin=-90.)), (32,'o',D(AIR, spin=0.)), (48,'s',K['helpless'])], tail=.6)
    A('grab', [(0,'l',{}), (4,'o',D(L(.06,.92,.44), PL, chest=(0,14,0), head=(0,-12,0), root=(-.05,-.02,0))), (7,'x',D(L(.66,.84,.06), R(.10,.74,.40), LUNGE, chest=(-4,-26,0), hips=(-4,-6,0), head=(2,26,0), root=(.20,-.05,0))), (10,'l',D(L(.62,.82,.0), R(.10,.74,.40), LUNGE, chest=(-4,-28,0), hips=(-4,-6,0), head=(2,28,0), root=(.20,-.05,0))), (20,'s',D(L(.34,.72,.14), root=(.07,-.03,0))), (35,'s',{})])
    A('dash_grab', [(0,'l',D(root=(0,-.04,0), hips=-8.)), (6,'o',D(L(.06,.92,.44), LUNGE, hips=-6., root=(.02,-.04,0))), (10,'x',D(L(.70,.78,.06), R(.10,.74,.40), LUNGE, FR(.32,.085,.18), chest=(-4,-24,0), hips=(-12,-6,0), head=(8,26,0), root=(.24,-.10,0))), (13,'l',D(L(.66,.76,.0), R(.10,.74,.40), LUNGE, FR(.32,.085,.18), chest=(-4,-26,0), hips=(-12,-6,0), head=(8,28,0), root=(.24,-.10,0))), (26,'s',D(SQ, root=(.06,-.10,0))), (43,'s',{})])
    A('pummel', [(0,'l',hold), (1,'x',D(hold, FR(.26,.30,.14,r=20), root=(.05,-.01,0), head=(-6,10,0))), (6,'s',hold)])
    A('forward_throw', [(0,'l',hold), (8,'o',D(hold, L(.40,.90,.12), FR(-.04,.40,.17,r=0), root=(-.06,-.02,0), hips=6.)), (15,'I',D(FR(.42,.42,.10,r=24), L(.0,.86,.46), R(-.02,.90,.40), hips=20., chest=-8., neck=-8., head=-8., root=(.10,.0,0))), (20,'l',D(FR(.40,.38,.10,r=20), L(.0,.86,.46), R(-.02,.90,.40), hips=18., chest=-8., neck=-8., head=-8., root=(.10,-.01,0))), (36,'s',{})])
    A('back_throw', [(0,'l',hold), (9,'s',D(hold, turn=-20., root=(0,-.06,0))), (17,'i',D(L(.60,.96,.0), R(.10,.80,.40), PL, turn=180., chest=(-4,-24,0), head=(2,24,0), root=(.10,-.03,0))), (22,'l',D(L(.56,.92,-.06), R(.10,.80,.40), PL, turn=180., chest=(-4,-26,0), head=(2,26,0), root=(.10,-.03,0))), (37,'s',D(turn=360.))], tail=.6)
    A('up_throw', [(0,'l',hold), (7,'o',D(SQ, L(.44,.50,.12))), (12,'I',D(L(.26,1.52,.06,p=(.3,-1,.8)), R(.02,.80,.42), PL, hips=6., chest=(8,-14,0), head=(16,10,0), root=(.02,.05,0))), (18,'l',D(L(.24,1.50,.08,p=(.3,-1,.8)), R(.02,.80,.42), PL, hips=6., chest=(8,-14,0), head=(16,10,0), root=(.02,.04,0))), (36,'s',{})])
    A('down_throw', [(0,'l',hold), (9,'o',D(L(.40,1.16,.10), HIGH, PL, hips=6., chest=4., root=(-.03,.03,0))), (19,'I',D(L(.54,.42,.06), HIGH, LUNGE, hips=-22., chest=(-10,-14,0), neck=8., head=(10,14,0), root=(.12,-.18,0))), (26,'l',D(L(.52,.40,.06), HIGH, LUNGE, hips=-23., chest=(-10,-14,0), neck=8., head=(10,14,0), root=(.12,-.19,0))), (41,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/gnocci/gnocci.glb')
