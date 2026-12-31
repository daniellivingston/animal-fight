"""King Cobra: frame data and performance. Every angle is absolute: a snake is one long line, drawn again for each pose."""
from rig import Rig
from common import *
BODY = ('hips','spine','chest','neck','neck2','head'); REST = (53.,97.,108.,86.,68.,0.); TAIL = [f'tail{i+1}' for i in range(9)]
def P(*dirs, yaw=(0,0,0,-10,-26,-6), **k):                                                                   # headings of the raised body, in degrees up from straight ahead
    o = {}
    for b, a, d, y in zip(BODY, REST, dirs, yaw): o.update({b+'.0': d-a, b+'.1': float(y), b+'a': 1.})
    return {**o, **k}
def T(yaw, pitch=0.):                                                                                        # headings of the tail: + yaw towards the camera, + pitch down
    o = {}
    for i, b in enumerate(TAIL): o.update({b+'.0': float(pitch(i) if callable(pitch) else pitch), b+'.1': float(yaw(i) if callable(yaw) else yaw), b+'a': 1.})
    return o
def wave(ph=0., a=62.): return lambda i: a*min(.45+.22*i, 1.)*S(ph-i/6.5)
GROUND = T(wave()); COIL = T(lambda i: 30+52*i, 7.); STAND = P(*REST)
BASE = {**STAND, **GROUND, 'jaw': 0.}
def raw():
    return dict(
        jab=dict(display_name='Fang You', total_frames=18, hitboxes=[hb(4,5,('head',(.24,.0,0)),4.4,3.5,361,22.,48.,near=.55)]),
        forward_tilt=dict(display_name='Strike a Pose', total_frames=31, hitboxes=[hb(8,10,('head',(.24,.0,0)),5.,9.,361,16.,96.,near=.5)]),
        up_tilt=dict(display_name='Hood Ornament', total_frames=29, hitboxes=[hb(7,11,('head',(.05,.10,0)),6.6,7.5,89,35.,98.), hb(7,9,(8,8),5.,7.5,89,35.,98.)]),
        down_tilt=dict(display_name='Snake in the Grass', total_frames=26, hitboxes=[hb(7,9,('head',(.20,.0,0)),4.6,6.,68,38.,52.,near=.5)]),
        dash_attack=dict(display_name='Slither and Yon', total_frames=40, motion_start=1, motion_end=16, motion_velocity=(1.8,0.), hitboxes=[hb(8,11,('head',(.14,.0,0)),6.,10.,46,56.,70.,near=.3), hb(12,16,('head',(.14,.0,0)),5.,6.5,54,50.,60.,near=.5)]),
        forward_smash=dict(display_name='Coup de Fang', total_frames=54, charge_frame=11, hitboxes=[hb(18,20,('head',(.28,.0,0)),5.2,17.5,361,30.,99.), hb(18,20,(11,6),5.4,13.,361,28.,92.), hb(18,20,(4,6),5.,12.,361,28.,90.)]),
        up_smash=dict(display_name='Rise to the Occasion', total_frames=47, charge_frame=7, hitboxes=[hb(12,15,(3,20),7.4,15.,88,34.,97.), hb(12,13,(7,8),5.6,13.,88,34.,95.)]),
        down_smash=dict(display_name='Tail Spin', total_frames=47, charge_frame=5, hitboxes=[hb(9,18,(12,3.5),6.2,12.,32,30.,94.), hb(9,18,(-12,3.5),6.2,12.,32,30.,94.,reverse=True)]),
        neutral_air=dict(display_name='Hoop Dreams', total_frames=42, landing_lag=7, autocancel_before=4, autocancel_after=34, hitboxes=[hb(6,9,(0,8),9.2,8.,361,20.,90.), hb(10,24,(0,8),8.2,5.,361,20.,85.)]),
        forward_air=dict(display_name='Venom and Vigour', total_frames=40, landing_lag=10, autocancel_before=4, autocancel_after=33, hitboxes=[hb(10,12,('head',(.20,.0,0)),5.4,11.5,361,20.,95.,near=.5)]),
        back_air=dict(display_name='A Tall Tail', total_frames=37, landing_lag=10, autocancel_before=4, autocancel_after=30, hitboxes=[hb(9,12,(-16,8),5.6,12.5,361,15.,98.,reverse=True), hb(9,12,(-7,7),5.2,9.5,361,15.,94.,reverse=True)]),
        up_air=dict(display_name='Charm Offensive', total_frames=35, landing_lag=8, autocancel_before=4, autocancel_after=28, hitboxes=[hb(8,11,('head',(.10,.10,0)),6.4,9.,84,30.,96.)]),
        down_air=dict(display_name='Dead Weight', total_frames=46, landing_lag=14, autocancel_before=4, autocancel_after=39, hitboxes=[hb(13,17,(-1,-2),6.2,13.,272,22.,80.)]),
        up_special=dict(display_name='Coiled Spring', total_frames=48, landing_lag=21, motion_start=6, motion_end=26, motion_velocity=(.25,2.2), motion_steer=.8, ends_in_helpless=True, ledge_grab_frame=12, reverse_frame=4, hitboxes=[hb(6,14,(3,15),7.2,9.,80,56.,75.), hb(6,9,(5,6),6.2,9.,80,56.,75.)]),
        neutral_special=dict(display_name='Spit Take', total_frames=42, continues_on_landing=True, hitboxes=[], projectiles=[dict(scene='venom', spawn_frame=14, offset=(11.,14.), velocity=(2.3,.75), gravity=.055, lifetime=60, max_alive=2, hit=dict(radius=2.2, damage=2., angle=70, base_knockback=22., knockback_growth=16., poison=6))]),
        side_special=dict(display_name='Slip of the Tongue', total_frames=50, continues_on_landing=True, low=.36, low_from=5, low_to=22, motion_start=6, motion_end=23, motion_velocity=(2.35,0.), motion_end_speed=.3, one_motion_in_air=True, hitboxes=[hb(23,25,('head',(.20,.0,0)),5.6,11.,361,34.,88.,near=.5), hb(23,25,(-13,4),7.,7.5,52,34.,74.,away=True)]),  # the tail, for whoever it slipped past
        # leaves the skin standing
        down_special=dict(display_name='No Skin Off My Nose', total_frames=40, continues_on_landing=True, intangible_from=3, intangible_to=19, motion_start=5, motion_end=17, motion_velocity=(-2.3,0.), motion_end_speed=.25, one_motion_in_air=True, hitboxes=[], projectiles=[dict(scene='skin', spawn_frame=4, offset=(0.,7.), velocity=(.004,0.), lifetime=100, max_alive=1, decoy=True, hit=dict(radius=6., damage=0.))]),
        grab=dict(display_name='Wrap Party', total_frames=41, hitboxes=[grab(9,11,('head',(.10,.0,0)),5.2,near=.5)]),
        dash_grab=dict(display_name='Gift Wrap', total_frames=47, motion_start=1, motion_end=10, motion_velocity=(1.3,0.), hitboxes=[grab(11,13,('head',(.10,.0,0)),5.,near=.3)]),
        pummel=dict(display_name='Tight Squeeze', total_frames=6, hitboxes=[pummel(1,1.4,1.9)]),
        forward_throw=dict(display_name='Whiplash', total_frames=38, hitboxes=[throw(16,9.,42,60.,64.)]),
        back_throw=dict(display_name='Hissy Fit', total_frames=39, hitboxes=[throw(17,10.,45,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Up and Adder', total_frames=37, hitboxes=[throw(13,8.,90,70.,50.)]),
        down_throw=dict(display_name='Constrictive Criticism', total_frames=43, hitboxes=[throw(20,7.,74,62.,42.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Rig('cobra', {}, BASE, (-.10,.85,0)); r.mid = 8.; A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k)
    AIR = D(P(62,92,104,84,60,-4), COIL, root=(.02,.24,0)); LOW = D(P(28,70,140,118,40,0), root=(.02,0,0)); COCK = P(66,124,146,112,44,-8)
    hoop = D(P(10,34,60,86,108,134, yaw=(0,)*6), T(lambda i: 5*S(i/9), lambda i: -12-22.5*i), root=(.0,.02,0), jaw=-16.)
    def walk(t): return D(P(50,92+3*S(t),106,86,68-3*S(t),0, yaw=(12*S(t+.12),8*S(t+.24),-4*S(t),-10,-26,-6)), T(wave(t)), root=(0,.01*S(2*t),.03*S(t+.2)))
    def run(t): return D(P(24,34,48+4*S(t),44,24-4*S(t),-2, yaw=(26*S(t+.12),20*S(t+.26),6*S(t+.40),-8,-20,-4)), T(wave(t,70.)), root=(-.10,.0,.05*S(t+.2)), jaw=-6.)
    wrap = T(lambda i: (14,58,104,150,178,196,214,262,318)[i], lambda i: (0,-6,-14,-18,-14,-10,-4,0,0)[i])
    hold = D(P(56,102,120,92,56,-10), wrap, root=(-.06,.02,0), jaw=-6.)
    limp = lambda i: 20+24*S(.1+i/5)
    K = dict(idle_frames=100, idle={}, walk=(30,walk), run=(22,run), brake=D(P(66,118,128,96,60,-6), root=(-.10,0,0)), squat=LOW, push=D(P(80,90,92,86,74,10), T(lambda i: 20+30*i, lambda i: (64,56,40,20,6,0,0,0,0)[i]), root=(.04,.34,0)), rise=D(P(76,92,96,86,70,6), T(lambda i: 24+44*i, lambda i: 26-2*i), root=(.02,.34,0)), peak=AIR, coil=D(LOW, T(lambda i: 30+58*i, 3.), root=(0,.10,0)), air=AIR,
        fall=D(P(58,96,110,86,54,-14), T(lambda i: 24+44*i, lambda i: 16-2.5*i), root=(.02,.28,0)), helpless=D(P(60,80,80,50,10,-40), T(lambda i: 20+36*i, 14.), root=(.02,.26,0)), land0=D(P(48,90,116,96,56,-4)), land=LOW, crouch=D(P(20,46,158,138,20,0), T(lambda i: 40+30*i, 0.), root=(.02,0,0)), crouch_=0,
        shield=D(P(40,112,158,118,40,-34, yaw=(0,0,0,-8,-16,-4)), T(lambda i: 46+44*i, lambda i: -8 if i < 6 else 0), root=(-.02,0,0)), roll=[(0,'l',{}), (5,'o',D(hoop, spin=-10.)), (22,'s',D(hoop, spin=-350.)), (30,'s',{'spin': -360.})], slip=D(P(53,100,120,96,60,-4, yaw=(50,60,60,40,20,10)), root=(-.10,0,-.22)), air_slip=D(P(40,96,150,150,90,0), T(lambda i: 30+60*i, 3.), root=(0,.20,0), turn=-40.),
        hurt1=D(P(62,120,146,140,120,42), root=(-.14,0,0), jaw=-26.), hurt2=D(P(50,80,66,20,-24,-56), root=(-.10,0,0), jaw=-18.), tumble=D(P(70,110,150,166,150,70, yaw=(0,)*6), T(0., limp), root=(0,.30,0), jaw=-22.),
        lie=D(P(16,4,0,-2,0,2, yaw=(-26,-34,16,40,10,-18)), T(wave(.1,46.)), root=(-.40,-.02,0), jaw=-12., **{'neck2.2': 38., 'head.2': 62., 'neck.2': 14.}), rouse=D(P(24,40,60,60,40,-20), root=(-.10,0,0)), dizzy=D(P(54,90,96,74,50,-20), jaw=-12.),
        hang=D(P(82,96,92,70,14,-34, yaw=(0,)*6), T(0., lambda i: (70,82,88,84,74,60,36,8,-20)[i]), root=(.02,.12,0), jaw=4.), climb=D(P(50,60,96,90,50,-6), T(wave(0,40.), lambda i: (20,30,24,10,0,0,0,0,0)[i]), root=(.02,.16,0)), hold=hold, held=D(P(70,104,120,112,90,30), T(wave(0,30.), lambda i: 40+20*S(i/6)), root=(0,.24,0), jaw=-20.))
    slither = {f'{b}.1': (7,1,-i/6.5) for i, b in enumerate(TAIL)}; drift = {f'{b}.0': (6,1,-i/6.5) for i, b in enumerate(TAIL)}
    W = dict(idle={'spine.0': (2.5,1,0), 'chest.0': (3.5,1,.08), 'neck.0': (-3,1,.12), 'neck2.0': (-4,1,.16), 'spine.1': (7,1,.25), 'chest.1': (9,1,.30), 'neck.1': (9,1,.34), 'neck2.1': (7,1,.38), 'jaw': (3,4,0), **slither}, fall={'chest.0': (4,1,0), 'neck2.0': (-4,1,.1), **drift}, helpless={'neck2.0': (10,2,0), 'head.0': (12,2,.1), 'head.2': (14,1,0), **drift}, crouch={'chest.0': (1.5,1,0), 'neck.0': (-1.5,1,0), 'neck2.1': (6,1,.2)}, shield={'chest.0': (1,1,0)}, tumble={'neck.0': (12,1,.1), 'neck2.0': (18,1,.2), 'head.0': (16,1,.3), **{f'{b}.0': (18,1,-i/6) for i, b in enumerate(TAIL)}}, dizzy={'chest.1': (22,1,0), 'neck.1': (26,1,.05), 'neck2.1': (26,1,.1), 'chest.0': (9,1,.25), 'neck.0': (9,1,.3), 'head.2': (16,1,.1)}, hang={**{f'{b}.0': (6,1,-i/8) for i, b in enumerate(TAIL)}}, hold={'chest.0': (1.5,1,0)}, held={'chest.1': (16,1,0), 'neck2.0': (10,2,.2), **{f'{b}.0': (16,2,-i/6) for i, b in enumerate(TAIL)}})
    K.pop('crouch_'); states(r, K, W, tail=0)
    A('jab', [(0,'l',{}), (2,'o',D(COCK, jaw=-14.)), (4,'x',D(P(48,64,66,34,8,-12, yaw=(0,0,0,-6,-14,0)), root=(.08,0,0), jaw=-34.)), (6,'l',D(P(48,62,64,32,6,-12, yaw=(0,0,0,-6,-14,0)), root=(.08,0,0), jaw=0.)), (18,'s',{})])
    A('forward_tilt', [(0,'l',{}), (5,'o',D(COCK, root=(-.12,0,0), jaw=-10.)), (8,'x',D(P(38,40,40,22,4,-4, yaw=(0,0,0,-4,-10,0)), root=(.14,0,0), jaw=-40.)), (11,'l',D(P(37,38,38,20,3,-4, yaw=(0,0,0,-4,-10,0)), root=(.14,0,0), jaw=-6.)), (19,'s',D(P(46,72,86,60,40,-4), root=(.05,0,0))), (31,'s',{})])
    A('up_tilt', [(0,'l',{}), (4,'o',LOW), (7,'x',D(P(72,92,92,88,92,62, yaw=(0,0,-8,-30,-62,-20)), root=(.02,.10,0), jaw=-22., **T(wave(), lambda i: 24 if i < 1 else 0))), (11,'l',D(P(72,94,96,94,100,70, yaw=(0,0,-8,-30,-62,-20)), root=(.02,.10,0), jaw=-16., **T(wave(), lambda i: 24 if i < 1 else 0))), (18,'s',STAND), (29,'s',{})])
    A('down_tilt', [(0,'l',{}), (4,'o',D(P(20,46,158,138,10,-6))), (7,'x',D(P(24,14,4,2,2,0, yaw=(14,-10,-16,6,4,0)), root=(.0,-.02,0), jaw=-30.)), (10,'l',D(P(24,12,4,2,2,0, yaw=(14,-12,-18,8,6,0)), root=(.02,-.02,0), jaw=-6.)), (17,'s',D(LOW)), (26,'s',{})])
    dash = D(P(20,18,14,10,6,2, yaw=(10,-10,-10,8,6,0)), T(wave(.25,40.)), root=(.0,.0,0), jaw=-36.)
    A('dash_attack', [(0,'l',run(0)), (5,'o',D(P(30,60,120,100,20,-4), T(wave(0,70.)), root=(-.10,0,0), jaw=-10.)), (8,'x',dash), (16,'l',D(dash, T(wave(1.0,40.)), jaw=-20.)), (24,'s',D(LOW)), (40,'s',{})])
    cock = D(P(72,138,164,118,30,-12), T(wave(0,74.)), root=(-.16,.02,0)); lunge = D(P(26,20,14,8,2,0, yaw=(0,0,0,-4,-8,0)), T(wave(0,34.)), root=(.24,.02,0), jaw=-46.)
    A('forward_smash', [(0,'l',{}), (11,'o',cock), (12,'l',D(cock, root=(-.17,.02,0))), (15,'o',D(P(76,146,172,124,30,-14), T(wave(0,78.)), root=(-.22,.02,0), jaw=-24.)), (18,'I',lunge), (21,'l',D(lunge, jaw=2.)), (29,'o',D(P(28,26,20,8,-4,-10, yaw=(0,0,0,-4,-8,0)), T(wave(0,40.)), root=(.20,.0,0))), (42,'s',D(LOW)), (54,'s',{})])
    up = D(P(88,90,92,90,88,66, yaw=(0,0,-6,-20,-44,-16)), T(lambda i: 20*S(i/6)+max(i-3,0)*24, lambda i: (80,74,30,0,0,0,0,0,0)[i]), root=(.06,.46,0), jaw=-34.)
    A('up_smash', [(0,'l',{}), (7,'o',D(P(16,40,162,146,20,-10), T(lambda i: 40+50*i), root=(.02,0,0))), (8,'l',D(P(16,38,164,148,20,-10), T(lambda i: 40+50*i), root=(.02,0,0))), (12,'I',up), (15,'l',D(up, jaw=-26., root=(.06,.48,0))), (22,'s',D(P(78,96,100,88,70,10), root=(.03,.16,0), **T(lambda i: 20*S(i/6)+i*14, lambda i: (40,20,0,0,0,0,0,0,0)[i]))), (47,'s',{})])
    whip = lambda a, w: D(P(40,110,152,120,50,-4), T(lambda i: w*i, lambda i: -4 if i < 4 else 0), root=(.0,.02,0), turn=a, jaw=-20.)
    A('down_smash', [(0,'l',{}), (5,'o',D(P(30,90,156,126,44,-4), T(lambda i: 40+34*i), turn=36.)), (6,'l',D(P(30,90,156,126,44,-4), T(lambda i: 42+35*i), turn=40.)), (9,'i',whip(-90.,-15.)), (18,'l',whip(-660.,-17.)), (26,'o',D(LOW, T(lambda i: 24*i), turn=-720.)), (47,'s',{'turn': -720.})])
    A('neutral_air', [(0,'l',AIR), (4,'o',D(hoop, root=(0,.12,0), spin=20., jaw=0.)), (6,'x',D(hoop, root=(0,.14,0), spin=-60.)), (24,'l',D(hoop, root=(0,.14,0), spin=-700.)), (31,'o',D(AIR, spin=-720.)), (42,'l',D(AIR, spin=-720.))])
    A('forward_air', [(0,'l',AIR), (7,'o',D(P(70,130,154,116,40,-6), COIL, root=(-.04,.24,0), jaw=-12.)), (10,'I',D(P(42,40,34,14,-6,-14, yaw=(0,0,0,-4,-10,0)), T(lambda i: 14*i, lambda i: 12-3*i), root=(.10,.28,0), jaw=-42.)), (13,'l',D(P(34,24,12,-6,-20,-26, yaw=(0,0,0,-4,-10,0)), T(lambda i: 14*i, lambda i: 6-3*i), root=(.10,.28,0), jaw=-8.)), (22,'s',D(P(50,76,90,66,40,-6), COIL, root=(.05,.24,0))), (40,'s',AIR)])
    A('back_air', [(0,'l',AIR), (6,'o',D(P(48,60,80,70,50,0), T(lambda i: 60*i, 4.), root=(-.04,.30,0))), (9,'x',D(P(40,40,50,56,50,10), T(lambda i: 3*i, lambda i: (-34,-30,-20,-6,6,14,18,14,4)[i]), root=(.14,.30,0), jaw=-24.)), (13,'l',D(P(40,42,52,58,50,10), T(lambda i: 5*i, lambda i: (-28,-20,-8,6,16,22,22,14,4)[i]), root=(.14,.30,0), jaw=-16.)), (22,'s',D(AIR, T(lambda i: 26*i, 10.))), (37,'s',AIR)])
    A('up_air', [(0,'l',AIR), (5,'o',D(P(30,70,150,136,40,-6), COIL, root=(.0,.24,0))), (8,'x',D(P(80,88,88,86,84,66, yaw=(0,0,-6,-16,-36,-12)), T(lambda i: 24+40*i, lambda i: 30-3*i), root=(.04,.40,0), jaw=-38.)), (12,'l',D(P(82,94,98,98,98,78, yaw=(0,0,-6,-16,-36,-12)), T(lambda i: 24+40*i, lambda i: 30-3*i), root=(.04,.40,0), jaw=-14.)), (21,'s',AIR), (35,'s',AIR)])
    drop = T(lambda i: 0. if i < 4 else 60*(i-3), lambda i: (80,88,84,70,14,4,2,0,0)[i])
    A('down_air', [(0,'l',AIR), (10,'o',D(P(58,96,126,106,56,-10), T(lambda i: 20+70*i, -6.), root=(.0,.46,0))), (12,'l',D(P(58,96,128,108,56,-12), T(lambda i: 20+70*i, -8.), root=(.0,.50,0))), (13,'x',D(P(70,96,108,84,44,-34), drop, root=(.0,.62,0), jaw=-34.)), (18,'l',D(P(70,96,108,84,44,-34), drop, root=(.0,.62,0), jaw=-24.)), (30,'s',AIR), (46,'s',AIR)])
    spring = lambda y, p: D(P(86,90,92,88,84,40), T(lambda i: 30+72*i, lambda i: p), root=(.02,y,0), jaw=-24.)
    A('up_special', [(0,'l',{}), (5,'o',D(P(16,40,162,146,20,-6), T(lambda i: 30+72*i, 1.), root=(.0,.02,0))), (8,'x',spring(.80,34.)), (20,'s',spring(.64,26.)), (30,'s',AIR), (48,'s',K['helpless'])])
    A('grab', [(0,'l',{}), (5,'o',D(COCK, root=(-.10,0,0), jaw=-10.)), (9,'x',D(P(42,48,52,28,2,-16, yaw=(10,16,10,-20,-40,-50)), root=(.10,0,0), jaw=-20.)), (12,'l',D(P(42,48,52,28,2,-16, yaw=(10,20,14,-40,-80,-120)), root=(.10,0,0), jaw=-6.)), (22,'s',D(P(48,80,94,66,40,-6), root=(.04,0,0))), (41,'s',{})])
    A('dash_grab', [(0,'l',run(0)), (7,'o',D(P(40,90,140,110,36,-4), T(wave(0,70.)), root=(-.10,0,0), jaw=-10.)), (11,'x',D(P(34,40,46,26,2,-14, yaw=(10,16,10,-20,-40,-50)), T(wave(.2,40.)), root=(.12,0,0), jaw=-20.)), (14,'l',D(P(34,40,46,26,2,-14, yaw=(10,20,14,-40,-80,-120)), T(wave(.2,40.)), root=(.12,0,0), jaw=-6.)), (28,'s',LOW), (47,'s',{})])
    A('pummel', [(0,'l',hold), (1,'x',D(hold, P(60,110,134,104,56,-20), root=(-.10,.02,0), jaw=-24.)), (6,'s',hold)])
    A('forward_throw', [(0,'l',hold), (9,'o',D(P(66,126,150,116,44,-10), T(lambda i: 40+30*i, -6.), root=(-.10,.02,0))), (16,'I',D(P(36,36,34,20,4,-4), T(wave(0,34.)), root=(.18,0,0), jaw=-42.)), (21,'l',D(P(36,34,32,18,2,-6), T(wave(0,34.)), root=(.18,0,0), jaw=-20.)), (38,'s',{})])
    A('back_throw', [(0,'l',hold), (8,'o',D(P(60,110,130,104,50,-10), wrap, root=(-.06,.02,0), turn=-30.)), (17,'i',D(P(44,50,50,30,6,-6), T(lambda i: 12*i), root=(.10,0,0), turn=170., jaw=-36.)), (22,'l',D(P(44,50,50,30,6,-6), T(lambda i: 16*i), root=(.10,0,0), turn=180., jaw=-20.)), (30,'s',D(LOW, turn=180.)), (39,'s',{'turn': 360.})])
    A('up_throw', [(0,'l',hold), (8,'o',D(P(20,50,156,136,30,-6), wrap, root=(.0,0,0))), (13,'I',up), (19,'l',D(up, jaw=-20.)), (28,'s',D(STAND, root=(.02,.08,0))), (37,'s',{})])
    A('down_throw', [(0,'l',hold), (10,'o',D(P(70,96,100,92,70,20), wrap, root=(-.04,.10,0), jaw=-10.)), (13,'l',D(P(70,96,102,94,70,20), wrap, root=(-.04,.10,0), jaw=-10.)), (20,'I',D(P(48,60,50,0,-50,-40), T(wave(0,50.)), root=(.06,0,0), jaw=-40.)), (26,'l',D(P(48,58,46,-4,-54,-44), T(wave(0,50.)), root=(.06,0,0), jaw=-10.)), (43,'s',{})])
    # --- specials
    A('neutral_special', [(0,'l',{}), (9,'o',D(P(66,126,150,118,58,18, yaw=(0,0,0,-6,-14,0)), root=(-.10,.02,0), jaw=0.)), (12,'l',D(P(66,128,152,120,60,20, yaw=(0,0,0,-6,-14,0)), root=(-.11,.02,0), jaw=-6.)), (14,'x',D(P(50,72,76,56,30,14, yaw=(0,0,0,-4,-10,0)), root=(.08,.02,0), jaw=-48.)), (19,'l',D(P(50,70,74,54,28,10, yaw=(0,0,0,-4,-10,0)), root=(.08,.02,0), jaw=-40.)), (27,'s',D(P(52,92,100,78,54,-4), root=(.02,0,0), jaw=0.)), (42,'s',{})])
    flat = lambda ph, j=-4.: D(P(8,5,3,3,4,4, yaw=(30*S(ph),24*S(ph+.14),4*S(ph+.28),-14*S(ph+.38),-10*S(ph+.46),0)), T(wave(ph,72.)), root=(-.06,-.03,0), jaw=j)
    A('side_special', [(0,'l',{}), (3,'o',D(P(20,46,158,138,20,0), root=(-.08,-.02,0)))]+[(5+3*i,'l' if i else 'x',flat(.17*i)) for i in range(6)]+[(21,'o',D(P(24,60,128,110,24,-4), T(wave(1.02,60.)), root=(-.04,0,0), jaw=-20.)), (23,'x',D(P(34,34,26,12,2,-4, yaw=(0,0,0,-4,-8,0)), T(wave(1.1,40.)), root=(.20,.02,0), jaw=-46.)), (26,'l',D(P(33,32,24,10,0,-6, yaw=(0,0,0,-4,-8,0)), T(wave(1.1,40.)), root=(.20,.02,0), jaw=0.)), (36,'s',LOW), (50,'s',{})])
    back = lambda ph: D(P(34,60,96,96,60,-6, yaw=(20*S(ph),14*S(ph+.1),0,-10,-22,-6)), T(wave(-ph,58.)), root=(-.06,.0,0), jaw=-10.)
    A('down_special', [(0,'l',{}), (3,'x',D(P(24,44,90,84,40,-10), root=(.04,-.02,0), jaw=-10.)), (5,'l',back(0)), (11,'l',back(.35)), (17,'l',back(.7)), (24,'o',D(P(60,104,120,92,56,-4), root=(-.06,.01,0), jaw=-14.)), (40,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/cobra/cobra.glb')
