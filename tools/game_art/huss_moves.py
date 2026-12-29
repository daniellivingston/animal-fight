"""HussHussHuss: frame data and performance. Six in the right hand, seven in the left, and that is the whole plan."""
from rig import Rig
from common import *
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-.4,-1,.5)), hL=dict(chain=['armL','foreL','handL'], pole=(-.4,-1,.5)), fR=dict(chain=['thighR','shinR','footR'], pole=(1,.2,.2)), fL=dict(chain=['thighL','shinL','footL'], pole=(1,.2,.2)))
R, L, H = ends((.40,.78,.44), 'h'); FR, FL, F2 = ends((.07,.06,.20), 'f'); TAIL = lambda *a: {f'tail{i+1}.0': float(v) for i, v in enumerate(a)}
BASE = dict(sixa=1., sevena=1.)
num = lambda six=0., seven=0.: {'six.0': float(six), 'seven.0': float(seven)}                     # how far each numeral leans (negative: forward)
WHIP = lambda *d, body=0.: aim([f'tail{i}' for i in range(1,6)], [193,182,166,140,112], d, body)
def raw():
    both = lambda s, e, x, y, r, dmg, ang, bk, kg, **k: [hb(s,e,(q*x,y),r,dmg,ang,bk,kg,away=True,**k) for q in (1,-1)]
    return dict(
        jab=dict(display_name='Six, Seven', total_frames=31, hitboxes=[hb(6,8,(10,8.5),4.8,6.,70,0.,100.,set_knockback=20.,exact_damage=True), hb(6,8,(4,7),4.4,6.,70,0.,100.,set_knockback=20.,exact_damage=True), hb(14,16,(11,8),5.4,7.,361,30.,72.,group=1,exact_damage=True), hb(14,16,(4,7),5.,7.,361,30.,72.,group=1,exact_damage=True)]),
        forward_tilt=dict(display_name='Long Division', total_frames=27, hitboxes=[hb(7,9,(11,7),5.,8.,361,14.,95.), hb(7,9,(4,6.5),4.6,8.,361,14.,95.)]),
        up_tilt=dict(display_name='Round Up', total_frames=26, hitboxes=[hb(6,10,(3,14),6.2,6.5,90,34.,96.), hb(6,8,(8,7),4.8,6.5,90,34.,96.)]),
        down_tilt=dict(display_name='Round Down', total_frames=19, hitboxes=[hb(5,6,(9.5,2.5),4.4,5.5,70,36.,52.), hb(5,6,(4,3),4.2,5.5,70,36.,52.)]),
        dash_attack=dict(display_name='Carry the One', total_frames=36, motion_start=1, motion_end=15, motion_velocity=(2.2,0.), hitboxes=[hb(6,14,(8,6),5.4,8.5,57,56.,68.), hb(6,14,(1,5),4.8,8.5,57,56.,68.)]),
        forward_smash=dict(display_name='Prime Suspect', total_frames=47, charge_frame=9, hitboxes=[hb(15,17,(12.5,7.5),6.2,16.,361,28.,97.), hb(15,17,(5,7),5.4,14.5,361,28.,95.)]),
        up_smash=dict(display_name='To the Nth', total_frames=43, charge_frame=6, hitboxes=[hb(10,14,(2,17),6.8,14.5,88,32.,97.), hb(10,12,(5,8),6.2,14.5,88,32.,97.)]),
        down_smash=dict(display_name='Divide and Conquer', total_frames=43, charge_frame=4, hitboxes=both(7,13,9.5,4,5.8,12.,30,30.,93.)),
        neutral_air=dict(display_name='Pi in the Sky', total_frames=38, landing_lag=7, autocancel_before=4, autocancel_after=31, hitboxes=[hb(4,7,(0,6.5),9.,7.5,361,20.,88.), hb(8,20,(0,6.5),7.8,5.,361,20.,84.)]),
        forward_air=dict(display_name='Times Table', total_frames=34, landing_lag=9, autocancel_before=4, autocancel_after=28, hitboxes=[hb(9,12,(10,6),5.8,10.5,361,20.,95.), hb(9,12,(3.5,6.5),4.8,9.,361,20.,92.)]),
        back_air=dict(display_name='Remainder', total_frames=33, landing_lag=8, autocancel_before=4, autocancel_after=27, hitboxes=[hb(7,10,(-13,6),5.2,11.,361,15.,97.,reverse=True), hb(7,10,(-5,6),4.8,9.5,361,15.,95.,reverse=True)]),
        up_air=dict(display_name='Exponent', total_frames=31, landing_lag=7, autocancel_before=4, autocancel_after=25, hitboxes=[hb(6,10,(2,15),6.4,8.,84,28.,95.)]),
        down_air=dict(display_name='Lowest Common Denominator', total_frames=44, landing_lag=14, autocancel_before=4, autocancel_after=37, hitboxes=[hb(12,16,(2,-1),6.2,12.5,275,20.,80.)]),
        neutral_special=dict(display_name='67', total_frames=82, landing_lag=8, continues_on_landing=True, hitboxes=[h for g, s in enumerate((12,19,26,33)) for h in both(s,s+2,5.5,8,7.,1.,88,0.,100.,set_knockback=13.,group=g,exact_damage=True)]+both(44,47,6.5,9,8.8,10.,48,44.,86.,group=4,jackpot_percent=67,jackpot=1.9)),
        up_special=dict(display_name='Tail-Copter', total_frames=62, landing_lag=20, motion_start=7, motion_end=48, motion_velocity=(0.,1.42), motion_steer=1.0, ends_in_helpless=True, ledge_grab_frame=14, reverse_frame=5, hitboxes=[hb(7,14,(0,13),7.4,7.,80,54.,72.), hb(15,48,(0,15),5.4,3.,70,40.,40.)]),
        grab=dict(display_name='Take Away', total_frames=33, hitboxes=[grab(6,7,(8.5,7),4.8), grab(6,7,(3.5,6.5),4.4)]),
        dash_grab=dict(display_name='Running Total', total_frames=41, motion_start=1, motion_end=9, motion_velocity=(1.7,0.), hitboxes=[grab(9,11,(8.5,6.5),4.8), grab(9,11,(3,6),4.4)]),
        pummel=dict(display_name='Count on It', total_frames=5, hitboxes=[pummel(1,1.1,1.7)]),
        forward_throw=dict(display_name='Factored Out', total_frames=34, hitboxes=[throw(14,8.,43,58.,62.)]),
        back_throw=dict(display_name='Negative Number', total_frames=35, hitboxes=[throw(16,9.,45,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Raised to a Power', total_frames=34, hitboxes=[throw(12,7.,90,70.,49.)]),
        down_throw=dict(display_name='Divide by Zero', total_frames=39, hitboxes=[throw(18,6.5,76,62.,41.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Rig('huss', LIMBS, BASE, (0,.62,0), tail=[f'tail{i}' for i in range(1,6)]); r.mid = 6.5; A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k)
    PL = F2(.07,.06,.22); AIR = D(FR(.16,.14,.20,r=-6), FL(.0,.10,.20,r=-26), H(.36,.86,.52), root=(0,.02,0), **TAIL(4,-4,0,0,0)); SQ = D(F2(.07,.06,.24), H(.40,.62,.52), root=(0,-.10,0), hips=-6., chest=-4., head=6., **TAIL(0,4,4,0,0))
    juggle = lambda t, a=.11, y=.80: {**R(.26,y+a*S(t),.55), **L(.26,y-a*S(t),.55), **num(-3*S(t), 3*S(t))}                      # the gesture: one up, one down
    def walk(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)): x, y, g = cyc((t+ph) % 1, .56, .13, .08); o[n] = (x+.02, y, 0); o[n+'r'] = -20*(y/.08)
        return D(o, juggle(t, .10), root=(0,-.01+.022*C(2*t),0), hips=(-2,3*S(t),6*S(t)), chest=(0,-3*S(t),-3*S(t)), head=(2,0,-3*S(t)), **{'tail1.1': 10*S(t), 'tail2.1': 12*S(t-.1), 'tail3.1': 12*S(t-.2)})
    def run(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)): x, y, g = cyc((t+ph) % 1, .34, .20, .17, .8); o[n] = (x+.02, y, 0); o[n+'r'] = -50*(y/.17)
        return D(o, H(.10,.98,.58), num(26,26), root=(.02,.03+.045*C(2*t),0), hips=(-14,5*S(t),5*S(t)), chest=(-2,0,0), head=(12,0,0), **TAIL(10+6*S(2*t),-4,-6,-8,-8))
    rise = D(F2(.0,-.02,.18,r=-60), H(.28,1.06,.50), hips=4., root=(0,.05,0), **TAIL(22,6,4,2,0)); tuck = D(F2(.16,.24,.18,r=20), H(.36,.66,.34), hips=-20., spine=-12., chest=-14., head=-10., root=(0,-.06,0), **TAIL(40,40,40,40,30))
    hold = D(H(.56,.70,.26), PL, num(-10,-10), hips=-2., root=(.02,-.01,0))
    K = dict(idle_frames=48, idle=D(PL, H(.24,.80,.56)), walk=(26,walk), run=(16,run), brake=D(F2(.20,.06,.24,r=14), H(.50,.90,.56), num(-14,-14), root=(-.08,-.04,0), hips=14., head=-6., **TAIL(-10,-4,0,0,0)), squat=SQ, push=rise, rise=rise, peak=D(AIR, F2(.12,.18,.20,r=0)), coil=D(AIR, tuck), air=AIR,
        fall=D(AIR, F2(.06,.08,.22,r=-20), H(.26,1.02,.60), **TAIL(20,8,4,0,0)), helpless=D(AIR, F2(.04,.08,.24,r=-34), H(.14,1.02,.66), num(20,20), hips=8., head=-10.), land0=D(PL, root=(0,-.03,0)), land=SQ, crouch=D(SQ, H(.42,.50,.46), root=(0,-.15,0), hips=-10., spine=-6., chest=-6., head=14., **TAIL(4,8,4,0,0)),
        shield=D(R(.50,.72,.17), L(.52,.80,.13), num(-4,4), PL, root=(-.04,-.04,0), hips=-2., chest=-4., head=-6.), tuck=tuck, slip=D(H(.36,.84,.46), PL, root=(-.10,-.03,-.24), hips=(2,-10,16), head=(2,20,-6)), air_slip=D(AIR, tuck, H(.40,.80,.30), turn=-40.),
        hurt1=D(H(.20,.98,.66), num(24,24), PL, hips=10., chest=6., head=(12,-12,0), root=(-.12,-.01,0), **TAIL(-10,0,0,0,0)), hurt2=D(H(.40,.56,.56), num(-24,-24), PL, hips=-10., chest=(-10,10,0), head=(-10,14,0), root=(-.10,-.05,0)), tumble=D(H(.18,1.06,.66), num(20,20), F2(.16,.18,.24,r=30), hips=18., head=6., root=(0,.0,0), **TAIL(8,8,6,4,4)),
        lie=D(H(.62,.18,.60,p=(0,1,.6)), num(-70,-70), F2(-.36,.14,.24,r=-40), root=(-.04,.02,0), hips=-78., head=(20,0,0), **TAIL(66,10,0,0,0)), rouse=D(SQ, H(.48,.42,.44), hips=-20., root=(0,-.12,0)), dizzy=D(H(.36,.66,.54), PL, root=(0,-.02,0), head=-4.),
        hang=D(H(.50,1.16,.30,p=(-.2,-1,.6)), F2(.04,-.06,.20,r=-60), root=(.06,-.08,0), hips=4., **TAIL(30,0,0,0,0)), climb=D(H(.52,.74,.32), F2(.16,.20,.20,r=0), root=(0,.02,0), hips=-12.), hold=hold, held=D(H(.24,.92,.62), num(16,16), F2(.10,.04,.22,r=-34), hips=6., head=4., root=(0,.05,0), **TAIL(14,4,0,0,0)))
    sway = lambda a, f=1: {f'tail{i+1}.1': (a*(1+.4*i), f, -.12*i) for i in range(5)}
    W = dict(idle={'hR.1': (.075,1,0), 'hL.1': (.075,1,.5), 'root.1': (.012,2,.1), 'hips.2': (2,1,.05), 'head.2': (3,1,.45), 'six.2': (0,1,0), **sway(7)}, fall={'hR.1': (.05,1,0), 'hL.1': (.05,1,.4), 'fR.0': (.03,1,.2), 'fL.0': (.03,1,.7), 'tail1.0': (5,1,0)}, helpless={'hR.1': (.10,2,0), 'hL.1': (.10,2,.5), 'head.2': (7,1,0), 'fR.0': (.05,2,.2), 'fL.0': (.05,2,.7)}, crouch={'hR.1': (.03,2,0), 'hL.1': (.03,2,.5), **sway(6)}, shield={'root.1': (.006,1,0)}, tumble={'hR.0': (.10,1,0), 'hL.0': (.10,1,.4), 'fR.1': (.05,1,.2), 'fL.1': (.05,1,.7), 'head.1': (9,1,0), 'tail1.0': (14,1,.2)}, dizzy={'root.0': (.04,1,0), 'hips.2': (8,1,.1), 'head.1': (12,1,0), 'head.2': (14,1,0), 'hR.1': (.05,1,.3), 'hL.1': (.05,1,.6)}, hang={'fR.0': (.04,1,0), 'fL.0': (.04,1,.4)}, hold={'root.1': (.006,1,0)}, held={'fR.0': (.06,2,0), 'fL.0': (.06,2,.5), 'head.1': (12,1,0), 'hR.1': (.08,2,.2), 'hL.1': (.08,2,.7), 'tail1.0': (12,2,.1)})
    states(r, K, W)
    six = D(R(.66,.86,.10), L(.10,.92,.56), num(-58,10), PL, hips=(-4,6,0), chest=(-2,18,0), head=(0,-18,0), root=(.12,-.02,0)); seven = D(L(.68,.84,.08), R(.10,.92,.56), num(10,-66), PL, hips=(-8,-8,0), chest=(-4,-24,0), head=(2,26,0), root=(.24,-.04,0), **TAIL(-10,0,0,0,0))
    A('jab', [(0,'l',{}), (4,'o',D(R(.10,1.00,.50), num(24,0), PL, chest=(2,-12,0), root=(-.05,-.01,0))), (6,'x',six), (9,'l',six), (12,'o',D(L(.06,1.02,.52), R(.50,.80,.24), num(-20,30), PL, chest=(2,14,0), head=(0,-10,0), root=(.02,0,0))), (14,'x',seven), (17,'l',D(seven, root=(.25,-.05,0))), (24,'s',D(H(.42,.80,.36), root=(.06,-.02,0))), (31,'s',{})])
    A('forward_tilt', [(0,'l',{}), (5,'o',D(L(.02,1.06,.54), R(.36,.84,.44), num(0,34), PL, hips=(4,8,0), chest=(2,24,0), head=(0,-26,0), root=(-.08,-.02,0))), (7,'x',D(L(.68,.66,.02), R(.06,.90,.56), num(6,-96), PL, hips=(-6,-8,0), chest=(-6,-30,0), head=(4,32,0), root=(.22,-.05,0))), (10,'l',D(L(.62,.56,-.06), R(.06,.90,.56), num(6,-108), PL, hips=(-6,-8,0), chest=(-6,-34,0), head=(4,34,0), root=(.23,-.06,0))), (18,'s',D(L(.42,.70,.30), num(0,-20), root=(.08,-.02,0))), (27,'s',{})])
    A('up_tilt', [(0,'l',{}), (4,'o',D(SQ, R(.40,.42,.40), num(-30,0))), (6,'x',D(R(.28,1.30,.14,p=(.3,-1,.8)), L(.26,.70,.54), PL, hips=4., chest=(6,14,0), head=(10,-10,0), root=(.02,.05,0))), (10,'l',D(R(.12,1.32,.18,p=(.3,-1,.8)), L(.26,.70,.54), num(18,0), PL, hips=5., chest=(8,14,0), head=(10,-10,0), root=(.01,.05,0))), (18,'s',D(R(.32,.94,.40), root=(0,.01,0))), (26,'s',{})])
    A('down_tilt', [(0,'l',{}), (3,'o',D(SQ, R(.20,.62,.44), num(10,0))), (5,'x',D(SQ, R(.62,.36,.12), num(-72,0), root=(.10,-.13,0), hips=-10., chest=(-4,16,0), head=(10,-14,0))), (7,'l',D(SQ, R(.60,.34,.06), num(-76,0), root=(.10,-.13,0), hips=-10., chest=(-4,20,0), head=(10,-18,0))), (12,'s',D(SQ, R(.44,.54,.40), num(-20,0))), (19,'s',{})])
    rush = D(H(.62,.74,.16), num(-34,-34), F2(-.10,.10,.20,r=-40), hips=-20., chest=-4., head=(16,0,0), root=(.12,.06,0), **TAIL(24,2,-2,-4,-4))
    A('dash_attack', [(0,'l',D(SQ)), (4,'o',D(SQ, H(.24,.84,.40)))]+[(6,'x',rush), (14,'l',rush), (22,'s',D(SQ, H(.46,.64,.40), root=(.04,-.11,0))), (36,'s',{})])
    back = D(H(-.04,1.12,.44), num(40,40), PL, hips=12., chest=8., head=-10., root=(-.14,-.01,0), **TAIL(-14,0,0,0,0)); clap = D(R(.70,.52,.10), L(.70,.96,.02), num(-40,-34), FR(.30,.06,.20), FL(-.16,.08,.20,r=-24), hips=-14., chest=-10., head=14., root=(.30,-.06,0), **TAIL(14,4,0,0,0))
    A('forward_smash', [(0,'l',{}), (9,'o',back), (10,'l',D(back, root=(-.15,-.02,0))), (13,'o',D(back, H(.16,1.26,.36), root=(-.10,.04,0))), (15,'I',clap), (19,'l',D(clap, R(.68,.46,.10), L(.68,.88,.02), num(-48,-42), root=(.31,-.08,0))), (32,'s',D(H(.48,.68,.30), num(-20,-20), root=(.12,-.04,0))), (47,'s',{})])
    A('up_smash', [(0,'l',{}), (6,'o',D(SQ, H(.40,.40,.52), num(-30,-30), root=(0,-.15,0))), (7,'l',D(SQ, H(.40,.39,.52), num(-32,-32), root=(0,-.155,0))), (10,'x',D(H(.22,1.34,.14,p=(.3,-1,.8)), F2(.05,.0,.17,r=-56), hips=4., chest=4., head=10., root=(0,.08,0), all=(0,.20,0), **TAIL(20,4,0,0,0))), (14,'l',D(H(.18,1.36,.24,p=(.3,-1,.8)), F2(.05,.0,.17,r=-56), hips=4., chest=4., head=10., root=(0,.08,0), all=(0,.26,0), **TAIL(20,4,0,0,0))), (24,'i',D(SQ, H(.38,.80,.54))), (43,'s',{})])
    split = lambda a: D(SQ, R(.20,.50,.62), L(.20,.50,.62), num(0,0), {'six.2': 78., 'seven.2': -78.}, root=(0,-.10,0), turn=a, **WHIP(182,180,180,178,176,body=-6))
    A('down_smash', [(0,'l',{}), (4,'o',D(SQ, H(.44,.80,.12), turn=20.)), (5,'l',D(SQ, H(.44,.80,.12), turn=22.)), (7,'i',split(-70.)), (13,'l',split(-500.)), (23,'o',D(SQ, turn=-720.)), (43,'s',D(turn=-720.))], tail=.4)
    spin = lambda a: D(AIR, H(.22,.74,.62), {'six.2': 60., 'seven.2': -60.}, F2(.10,.22,.22,r=10), turn=a, **WHIP(180,180,180,180,180))
    A('neutral_air', [(0,'l',AIR), (3,'o',D(AIR, tuck, turn=40.)), (4,'x',spin(-40.)), (20,'l',spin(-680.)), (29,'o',D(AIR, turn=-720.)), (38,'l',D(AIR, turn=-720.))], tail=.4)
    A('forward_air', [(0,'l',AIR), (6,'o',D(AIR, H(.0,1.14,.40), num(40,40), hips=10., head=-8.)), (9,'x',D(AIR, H(.68,.66,.10), num(-90,-90), F2(-.02,.10,.20,r=-40), hips=-14., chest=-8., head=12., root=(.06,.03,0))), (13,'l',D(AIR, H(.58,.50,.10), num(-112,-112), F2(-.02,.10,.20,r=-40), hips=-16., chest=-10., head=14., root=(.06,.03,0))), (21,'s',AIR), (34,'s',AIR)])
    A('back_air', [(0,'l',AIR), (4,'o',D(AIR, hips=8., **WHIP(230,240,250,250,250,body=8))), (7,'x',D(AIR, hips=-16., chest=4., head=(8,16,0), root=(.06,.04,0), **WHIP(184,179,176,174,172,body=-16))), (11,'l',D(AIR, hips=-16., chest=4., head=(8,16,0), root=(.06,.04,0), **WHIP(180,176,173,171,170,body=-16))), (21,'s',AIR), (33,'s',AIR)], tail=.3)
    A('up_air', [(0,'l',AIR), (4,'o',D(AIR, H(.42,.50,.44), num(-20,-20), hips=-6.)), (6,'x',D(AIR, H(.36,1.30,.12,p=(.3,-1,.8)), num(-24,-24), hips=8., head=10., root=(0,.06,0))), (10,'l',D(AIR, H(.02,1.34,.20,p=(.3,-1,.8)), num(26,26), hips=10., head=10., root=(0,.06,0))), (19,'s',AIR), (31,'s',AIR)])
    A('down_air', [(0,'l',AIR), (8,'o',D(AIR, H(.26,1.28,.24,p=(.3,-1,.8)), F2(.14,.26,.22), hips=4., root=(0,.12,0))), (12,'I',D(AIR, H(.40,.16,.14,p=(.2,.4,1)), num(-176,-176), F2(-.06,.20,.26,r=-30), hips=-16., head=12., root=(0,.14,0))), (16,'l',D(AIR, H(.38,.14,.14,p=(.2,.4,1)), num(-180,-180), F2(-.06,.20,.26,r=-30), hips=-16., head=12., root=(0,.14,0))), (26,'s',AIR), (44,'s',AIR)])
    def meme(f):                                                                           # to the camera: up, down, up, down... and SEVEN
        w = min(f/6, 1); w = w*w*(3-2*w); q = min(max((f-58)/24, 0), 1); q = q*q*(3-2*q); face = -48*w*(1-q)
        if f < 40: a = -C((f-5)/14)*w if f >= 5 else -w; p = D(R(.40,.80+.24*a,.46), L(.40,.80-.24*a,.46), root=(0,-.02+.03*abs(a),0), hips=(0,0,5*a), head=(0,0,-8*a))
        elif f < 44: p = D(SQ, H(.42,.44,.46), root=(0,-.14,0))
        elif f < 58: u = min((f-43)/3, 1); p = D(H(.30,1.22,.42,p=(.2,-1,.8)), F2(.07,.02,.24,r=-40), {'six.2': 10., 'seven.2': -10.}, root=(0,.08*u,0), all=(0,.10*u*max(0, 1-(f-46)/12),0), head=(10,0,0))
        else: p = r.lerp(D(H(.30,1.22,.42,p=(.2,-1,.8)), head=(10,0,0)), 1-q)
        return D(r.norm(p), turn=face)
    A('neutral_special', lambda t: meme(t*82))
    def copter(f):                                                                         # the tail stands up like a mast; its tip is the propeller (visuals.py draws the blur)
        w = min(f/6, 1); lift = min(max((f-3)/5, 0), 1)*(1-min(max((f-48)/10, 0), 1)); lift = lift*lift*(3-2*lift)
        g = r.lerp(D(AIR, H(.16,.66,.62), F2(.04,-.02,.18,r=-50), num(-6,-6), hips=-3., root=(0,.04+.012*S(f/5),0)), w if f < 48 else 1.)
        mast = {**{q: v*lift for q, v in WHIP(92,90,88,84,60).items()}, **{f'tail{i}o.0': -.115*lift for i in range(2, 6)}}; return D(g, mast, {'tail1.2': 5*S(f/9)*lift, 'head.0': 10*lift})
    A('up_special', lambda t: copter(t*62), tail=0)
    A('grab', [(0,'l',{}), (4,'o',D(H(.20,.90,.66), num(10,10), PL, root=(-.05,-.01,0))), (6,'x',D(H(.66,.72,.22), num(-30,-30), PL, hips=-10., head=8., root=(.18,-.04,0))), (9,'l',D(H(.62,.72,.12), num(-24,-24), PL, hips=-10., head=8., root=(.18,-.04,0))), (18,'s',D(H(.46,.76,.34), root=(.06,-.02,0))), (33,'s',{})])
    A('dash_grab', [(0,'l',D(SQ)), (6,'o',D(H(.20,.90,.66), PL, hips=-6.)), (9,'x',D(H(.66,.68,.22), num(-30,-30), F2(-.04,.06,.22), hips=-16., head=12., root=(.20,-.04,0))), (12,'l',D(H(.62,.68,.12), num(-24,-24), F2(-.04,.06,.22), hips=-16., head=12., root=(.20,-.04,0))), (24,'s',D(SQ)), (41,'s',{})])
    A('pummel', [(0,'l',hold), (1,'x',D(hold, R(.64,.80,.12), num(-60,-10), root=(.04,0,0))), (5,'s',hold)])
    A('forward_throw', [(0,'l',hold), (8,'o',D(back, H(.36,.94,.26))), (14,'I',clap), (19,'l',clap), (34,'s',{})])
    A('back_throw', [(0,'l',hold), (8,'s',D(hold, turn=-20., root=(0,-.04,0))), (16,'i',D(H(.62,.92,.20), num(-40,-40), PL, turn=170., root=(.08,-.01,0))), (21,'l',D(H(.60,.88,.24), num(-46,-46), PL, turn=180., root=(.08,-.01,0))), (35,'s',D(turn=360.))], tail=.6)
    A('up_throw', [(0,'l',hold), (7,'o',D(SQ, H(.46,.44,.24), num(-20,-20))), (12,'I',D(H(.24,1.34,.16,p=(.3,-1,.8)), PL, head=10., root=(0,.07,0))), (18,'l',D(H(.22,1.34,.24,p=(.3,-1,.8)), PL, head=10., root=(0,.06,0))), (34,'s',{})])
    A('down_throw', [(0,'l',hold), (9,'o',D(H(.32,1.24,.22,p=(.3,-1,.8)), PL, root=(0,.06,0))), (18,'I',D(H(.58,.34,.12), num(-150,-150), PL, hips=-16., head=12., root=(.08,-.09,0))), (25,'l',D(H(.56,.32,.12), num(-154,-154), PL, hips=-16., head=12., root=(.08,-.09,0))), (39,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/huss/huss.glb')
