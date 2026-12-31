"""Sammy: frame data and performance. The tiger's gait on a puppy's legs, and a skull for every occasion."""
from kin import *
import tiger_moves as T
from tiger_moves import R, L, H, FR, FL, F2, AIR, LIMBS, REAR
BASE = dict(jaw=4., head=(0,0,0), tail1=(0,0,0), tail2=(0,0,0))
EARS = [('earR',(-.01,-.30,.03),.30), ('earL',(-.01,-.30,-.03),.30)]
def raw():
    push = dict(set_knockback=0., reflects=True)
    return dict(
        jab=dict(display_name='Headbutt', total_frames=22, motion_start=3, motion_end=8, motion_velocity=(1.5,0.), hitboxes=[hb(5,8,(9.5,8.5),4.9,6.,361,26.,56.), hb(5,8,(3.5,7),4.4,6.,361,26.,56.)]),
        forward_tilt=dict(display_name='Shake Hands', total_frames=27, hitboxes=[hb(7,9,('handR',1.5,0),4.9,8.,361,14.,94.,near=.5)]),
        up_tilt=dict(display_name='Up, Boy', total_frames=27, hitboxes=[hb(6,10,('handR',0,1),6.2,7.,92,34.,96.), hb(6,8,(10,7),5.,7.,92,34.,96.)]),
        down_tilt=dict(display_name='Play Bow', total_frames=20, hitboxes=[hb(5,6,('handR',2,0),4.4,5.5,70,36.,52.,near=.5)]),
        dash_attack=dict(display_name='Zoomies', total_frames=37, motion_start=1, motion_end=15, motion_velocity=(2.35,0.), hitboxes=[hb(6,14,(9,7),5.4,9.,58,56.,68.), hb(6,14,(1,6),5.,9.,58,56.,68.)]),
        forward_smash=dict(display_name='Headstrong', total_frames=52, charge_frame=9, hitboxes=[], projectiles=[dict(scene='bone', spawn_frame=16, offset=(10.,8.), velocity=(5.,0.), returns_after=16, rehit=999, lifetime=120, end_strength=.5, hit=dict(radius=3.8, damage=10., angle=361, base_knockback=34., knockback_growth=100.))]),
        up_smash=dict(display_name='Sit. Stay. Fly.', total_frames=44, charge_frame=6, hitboxes=[hb(11,14,(6.5,18),6.8,15.,88,32.,97.), hb(11,13,(8,9),5.4,15.,88,32.,97.)]),
        down_smash=dict(display_name='Wet Dog', total_frames=50, charge_frame=5, hitboxes=[hb(s, s+2, (x,6.5), 6.4, 2., 60, 0., 100., set_knockback=16., group=g, away=True) for g, s in enumerate((9,13,17)) for x in (6.5,-6.5)]+[hb(22,24,(x,6.5),7.4,8.5,34,40.,96.,group=3,away=True) for x in (7.5,-7.5)]),
        neutral_air=dict(display_name='Tail Chaser', total_frames=40, landing_lag=7, autocancel_before=4, autocancel_after=33, hitboxes=[hb(4,8,(0,7),9.4,7.5,361,20.,88.), hb(9,22,(0,7),8.2,5.,361,20.,85.)]),
        forward_air=dict(display_name='Doggone', total_frames=36, landing_lag=9, autocancel_before=4, autocancel_after=30, hitboxes=[hb(9,12,(10,8),5.8,11.,361,20.,95.), hb(9,12,(3,7),4.8,9.5,361,20.,92.)]),
        back_air=dict(display_name='Dog Gone', total_frames=34, landing_lag=9, autocancel_before=4, autocancel_after=28, hitboxes=[hb(8,11,(-12,6.5),5.4,11.5,361,15.,98.,reverse=True), hb(8,11,(-5,6.5),4.8,10.,361,15.,96.,reverse=True)]),
        up_air=dict(display_name='Head in the Clouds', total_frames=32, landing_lag=7, autocancel_before=4, autocancel_after=26, hitboxes=[hb(6,10,(6,16),6.4,8.5,83,28.,95.)]),
        down_air=dict(display_name='Belly Flop', total_frames=44, landing_lag=15, autocancel_before=4, motion_start=13, motion_end=27, motion_velocity=(.3,-2.35), hitboxes=[hb(13,27,(3.5,1),6.4,11.5,68,38.,78.)]),
        neutral_special=dict(display_name='Bark', total_frames=42, landing_lag=6, continues_on_landing=True, hitboxes=[hb(14,17,(8,8.5),5.2,2.,40,0.,100.,**{**push, 'set_knockback': 26.}), hb(14,17,(15,9.5),5.0,2.5,32,62.,34.,reflects=True), hb(16,19,(22,10),6.4,2.5,32,62.,34.,reflects=True), hb(18,22,(30,10.5),7.8,2.5,32,58.,32.,reflects=True)]),
        up_special=dict(display_name='Fetch', total_frames=44, landing_lag=19, motion_start=7, motion_end=24, motion_velocity=(.75,2.35), motion_steer=.7, ends_in_helpless=True, ledge_grab_frame=12, reverse_frame=5, hitboxes=[hb(7,16,(6,11),7.,8.,66,55.,76.)]),
        grab=dict(display_name='Is That for Me?', total_frames=34, hitboxes=[grab(6,7,('jaw',4,-1),4.8)]),
        dash_grab=dict(display_name='Squirrel!', total_frames=42, motion_start=1, motion_end=9, motion_velocity=(1.75,0.), hitboxes=[grab(9,11,('jaw',4,-1),4.6)]),
        pummel=dict(display_name='Lick', total_frames=6, hitboxes=[pummel(1,1.2,1.9)]),
        forward_throw=dict(display_name='Return to Sender', total_frames=35, hitboxes=[throw(15,8.5,43,58.,62.)]),
        back_throw=dict(display_name='Dig, Dig, Dig', total_frames=38, hitboxes=[throw(18,9.5,42,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Good Boy', total_frames=35, hitboxes=[throw(12,7.,88,70.,49.)]),
        down_throw=dict(display_name='Bury the Bone', total_frames=39, hitboxes=[throw(19,6.5,76,62.,41.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('sammy', LIMBS, BASE, (-.06,.60,0), tail=['tail1','tail2'], front=.52, hind=.47, body=.52, jaw=(4.,1.1), flex=.7, mid=7.); r.flops = EARS; r.borrow(T, {q: m for q, m in M.items() if m['hitboxes']}); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k); F = lambda *p, **k: {**r.fit(D(*p)), **r.norm(k)}
    wag = lambda t, a=1., f=4: {'tail1.1': a*20*S(f*t), 'tail2.1': a*26*S(f*t-.10), 'tail1.0': -6., 'hips.1': -a*2.6*S(f*t)}
    A('idle', 96, lambda t: F(H(.50,.23,.30,g=1), root=(0,-.008+.010*C(2*t),0), chest=1.4*S(2*t), neck=(1.5*S(2*t-.05),0,0), head=(2*S(2*t-.1), -7+5*S(t), 9*np.clip(1.6*S(t+.10),-1,1)), jaw=2+4*S(4*t), **wag(t)), loop=True)
    gait = r.lent['walk'][1]; A('walk', 24, lambda t: {**r.fit(gait(t)), **r.norm(dict(root=(0,-.02+.030*C(2*t),0), head=(4+3*S(2*t), -3*C(t), 0), jaw=5., **{k: v for k, v in wag(t, .9, 2).items() if k[0] == 't'}))}, loop=True)
    gal = r.lent['run'][1]; A('run', 17, lambda t: {**r.fit(gal(t)), **r.norm({'root.1': .10*S(t+.18)+.02, 'jaw': -4., 'tail1.0': 10+16*S(t+.4), 'tail2.0': 8+12*S(t+.3)})}, loop=True, tail=.7)
    over = lambda a, y=-.05: F(H(.60,.52,.24), F2(-.62,.40,.24), hips=2, spine=-8, chest=-6, neck=2, jaw=0, all=(0,y,0), roll=a)
    A('roll', 30, [(0,'l',{}), (4,'o',over(50.)), (22,'l',over(330.)), (30,'s',{'roll': 360.})], tail=.6)
    # skull first
    wind = F(root=(-.13,-.05,0), hips=5, chest=4, neck=16, head=(16,0,0), jaw=9, tail1=(-14,0,0)); ram = F(H(.66,.23,.30,g=1), F2(-1.02,.10,.25,g=1), root=(.25,-.02,0), hips=-5, chest=-7, neck=-12, head=(-34,0,0), jaw=9, tail1=(20,0,0))
    A('jab', [(0,'l',{}), (3,'o',wind), (5,'x',ram), (8,'l',D(ram, F(root=(.27,-.03,0)))), (14,'s',F(root=(.08,-.02,0), neck=-2, head=(-6,0,0))), (22,'s',{})])
    # throws a bone with a flick of the head, watches it go and snaps it out of the air when it comes back
    big = F(H(.36,.23,.32,g=1), F2(-.80,.10,.28,g=1), root=(-.22,-.10,0), hips=10, chest=6, neck=18, head=(18,0,0), jaw=-7, tail1=(-24,0,0)); fling = F(H(.74,.23,.32,g=1), F2(-1.02,.10,.26,g=1), root=(.20,-.02,0), hips=2, chest=2, neck=4, head=(0,0,0), jaw=-28, tail1=(24,0,0), tail2=(14,0,0))
    look = lambda i: D(F(H(.54,.23,.30,g=1), root=(0,-.05,0), neck=5, head=(4,0,0), jaw=-10), {'tail1.1': 24.*(-1)**i, 'tail2.1': 28.*(-1)**i})
    A('forward_smash', [(0,'l',{}), (3,'o',F(jaw=-7)), (9,'o',big), (10,'l',D(big, F(root=(-.23,-.11,0)))), (16,'x',fling), (20,'l',D(fling, F(root=(.21,-.04,0)))), (27,'s',look(0)), (33,'s',look(1)), (39,'s',look(0)), (44,'s',D(look(1), F(jaw=-26, neck=2, head=(2,0,0)))), (47,'x',F(root=(.03,.01,0), hips=2, neck=6, head=(6,0,0), jaw=-7)), (49,'s',F(root=(-.04,-.02,0), hips=3, neck=9, head=(9,0,0), jaw=5)), (52,'s',{})])
    shake = lambda q, a: F(H(.62,.23,.36,g=1), F2(-.86,.10,.34,g=1), root=(0,-.06,0), hips=(0,0,-a*q*.6), spine=(0,0,a*q*.5), chest=(0,0,a*q*.6), neck=(-6,0,a*q*.7), head=(-6,0,a*q*.9), jaw=4, tail1=(0,a*q,0), tail2=(0,a*q,0))
    A('down_smash', 0 or [(0,'l',{}), (5,'o',shake(-1,14)), (6,'l',shake(-1,15)), *[(9+2*i,'s',shake((-1)**i,30)) for i in range(9)], (34,'s',shake(-1,10)), (50,'s',{})], tail=.5)
    leap = F(AIR, H(.96,.70,.24), F2(-1.20,-.02,.22,k=-60), hips=34, chest=6, neck=2, head=(8,0,0), jaw=-24, all=(.02,.30,0), tail1=(-20,0,0))
    A('up_smash', [(0,'l',{}), (6,'o',F(H(.48,.23,.32,g=1), F2(-.70,.10,.28,g=1), root=(-.08,-.26,0), hips=4, neck=22, head=(20,0,0), jaw=2)), (7,'l',F(H(.48,.23,.32,g=1), F2(-.70,.10,.28,g=1), root=(-.08,-.27,0), hips=4, neck=22, head=(21,0,0), jaw=2)), (10,'i',D(leap, F(all=(0,.12,0), hips=26))), (12,'x',leap), (15,'l',D(leap, F(jaw=9, all=(.03,.33,0)))), (24,'i',F(H(.60,.23,.34,g=1), F2(-.80,.10,.28,g=1), root=(0,-.18,0), neck=4, jaw=9)), (44,'s',{})])
    dive = F(AIR, H(.62,.30,.20), F2(-1.24,.30,.22,k=-60), root=(.08,.04,0), hips=-10, chest=-10, neck=-16, head=(-40,0,0), jaw=9, tail1=(20,0,0)); cock = F(AIR, H(.60,.46,.26), F2(-.70,.24,.24), hips=16, chest=6, neck=14, head=(22,0,0), jaw=6)
    A('forward_air', [(0,'l',F(AIR)), (6,'o',cock), (9,'x',dive), (13,'l',D(dive, F(hips=-14))), (22,'s',F(AIR, hips=-4)), (36,'s',F(AIR))])
    A('up_air', [(0,'l',F(AIR)), (4,'o',F(AIR, hips=-8, neck=-12, head=(-26,0,0))), (6,'x',F(AIR, H(.80,.30,.26), hips=34, chest=8, neck=16, head=(14,0,0), jaw=9, root=(0,.08,0))), (10,'l',F(AIR, H(.80,.30,.26), hips=40, chest=8, neck=16, head=(18,0,0), jaw=9, root=(0,.08,0))), (20,'s',F(AIR, hips=8)), (32,'s',F(AIR))])
    chase = lambda a: F(AIR, H(.70,.36,.30), F2(-.74,.30,.30), hips=(0,26,0), spine=(0,22,0), chest=(0,24,0), neck=(0,26,0), head=(0,24,0), jaw=-10, turn=a, tail1=(10,40,0), tail2=(0,40,0))
    A('neutral_air', [(0,'l',F(AIR)), (3,'o',chase(20.)), (22,'l',chase(-880.)), (30,'o',F(AIR, turn=-1080.)), (40,'l',F(AIR, turn=-1080.))], tail=0)
    flop = F(AIR, H(1.02,.46,.52), F2(-1.18,.34,.46,k=-60), root=(0,.04,0), hips=2, neck=8, head=(10,0,0), jaw=-12, tail1=(-20,0,0))
    A('down_air', [(0,'l',F(AIR)), (8,'o',F(AIR, H(.56,.50,.26), F2(-.56,.34,.24), hips=14, spine=-14, root=(0,.18,0), neck=-6, jaw=9)), (13,'x',flop), (27,'l',flop), (34,'s',F(AIR)), (44,'s',F(AIR))])
    # the special
    breath = F(H(.44,.23,.31,g=1), F2(-.82,.10,.26,g=1), root=(-.12,.02,0), hips=8, chest=9, neck=12, head=(16,-6,0), jaw=12, tail1=(-10,0,0)); woof = F(H(.62,.23,.34,g=1), F2(-.92,.10,.27,g=1), root=(.13,-.09,0), hips=-3, chest=-7, neck=-2, head=(6,-6,0), jaw=-30, tail1=(26,0,0), tail2=(20,0,0))
    A('neutral_special', [(0,'l',{}), (8,'s',breath), (12,'l',D(breath, F(root=(-.15,.03,0), head=(19,-6,0)))), (14,'x',woof), (18,'l',D(woof, F(root=(.11,-.08,0)))), (21,'s',D(woof, F(root=(.05,-.07,0), jaw=-12, head=(2,-6,0)))), (24,'s',D(woof, F(root=(.09,-.08,0), jaw=-24))), (32,'s',F(jaw=6, head=(2,-8,10))), (42,'s',{})])
    fetch = F(AIR, H(1.02,.66,.24), F2(-1.30,.04,.22,k=-60), hips=38, chest=4, neck=-8, head=(0,0,0), jaw=-22, tail1=(-24,0,0))
    A('up_special', [(0,'l',{}), (4,'o',F(H(.46,.23,.32,g=1), F2(-.72,.10,.28,g=1), root=(-.08,-.22,0), hips=6, neck=22, head=(22,0,0), jaw=9)), (8,'x',fetch), (19,'l',D(fetch, F(hips=30))), (23,'x',D(fetch, F(hips=14, neck=6, head=(10,0,0), jaw=9))), (32,'s',F(AIR, jaw=9)), (44,'s',F(AIR, H(.80,.34,.42), F2(-.92,.16,.38), hips=-8, neck=-6, head=(-4,0,0), jaw=6))])
    A('pummel', [(0,'l',r.fit(T.HOLD)), (1,'x',{**r.fit(T.HOLD), **r.norm(dict(head=(-14,0,0), jaw=-24., root=(.05,.0,0)))}), (6,'s',{**r.fit(T.HOLD), **r.norm(dict(head=(12,0,0), jaw=0.))})])
    dig = lambda i: F(H(.70,.30,.26) if i % 2 else {**R(.36,.23,.26), **L(.80,.44,.26)}, F2(-.80,.10,.27,g=1), root=(-.02,-.14,0), hips=6, chest=-10, neck=-8, head=(-14,0,0), jaw=6, turn=180.)
    A('back_throw', [(0,'l',r.fit(T.HOLD)), (7,'s',{**dig(1), 'turn': 180.}), *[(8+2*i,'s',dig(i)) for i in range(7)], (25,'s',{'turn': 180.}), (38,'s',{'turn': 360.})], tail=.4)
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/sammy/sammy.glb')
