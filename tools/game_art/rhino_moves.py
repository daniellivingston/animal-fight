"""Black Rhino: frame data and performance. Everything he has to say, he says with the horn."""
from kin import *
import tiger_moves as T
from tiger_moves import R, L, H, FR, FL, F2, AIR, LIMBS
BASE = dict(jaw=2., head=(0,0,0), tail1=(-4,0,0))
HORN, TIP = ('head',(.98,.34,0)), ('head',(1.04,.50,0))
def raw():
    return dict(
        jab=dict(display_name='Point Taken', total_frames=23, hitboxes=[hb(5,7,HORN,5.,6.5,361,25.,55.,near=.5)]),
        forward_tilt=dict(display_name='Counterpoint', total_frames=36, hitboxes=[hb(9,12,HORN,5.6,12.,361,14.,98.,near=.5)]),
        up_tilt=dict(display_name='Raise a Point', total_frames=38, hitboxes=[hb(8,12,TIP,6.2,10.,88,36.,98.), hb(8,10,(14,8),5.6,10.,88,36.,98.)]),
        down_tilt=dict(display_name='Fine Point', total_frames=29, hitboxes=[hb(7,9,HORN,5.,8.5,72,44.,60.,near=.5)]),
        dash_attack=dict(display_name='Point of No Return', total_frames=54, motion_start=1, motion_end=27, motion_velocity=(2.15,0.), hitboxes=[hb(8,23,HORN,5.8,14.,50,62.,74.), hb(8,23,(7,8),7.,14.,50,62.,74.)]),
        forward_smash=dict(display_name='Drive the Point Home', total_frames=62, charge_frame=14, hitboxes=[hb(22,24,HORN,6.6,23.,361,30.,100.), hb(22,24,(11,8),7.,21.,361,30.,96.)]),
        up_smash=dict(display_name='Exclamation Point', total_frames=55, charge_frame=8, hitboxes=[hb(14,17,TIP,7.2,19.,88,36.,96.), hb(14,15,(13,9),6.,19.,88,36.,96.)]),
        down_smash=dict(display_name='Stomping Grounds', total_frames=56, charge_frame=6, hitboxes=[hb(13,15,(12,3),7.4,17.,32,32.,96.), hb(13,15,(-12,3),7.4,17.,32,32.,96.,reverse=True)]),
        neutral_air=dict(display_name='Rolling Argument', total_frames=50, landing_lag=11, autocancel_before=4, autocancel_after=43, hitboxes=[hb(8,11,(0,9),10.5,12.,361,18.,95.), hb(12,26,(0,9),9.,8.,361,18.,90.)]),
        forward_air=dict(display_name='Ram It Through', total_frames=50, landing_lag=14, autocancel_before=4, autocancel_after=43, hitboxes=[hb(14,17,HORN,6.6,16.5,361,24.,95.,near=.55)]),
        back_air=dict(display_name='Moot Boot', total_frames=42, landing_lag=11, autocancel_before=4, autocancel_after=35, hitboxes=[hb(10,13,(-15,8),6.4,14.,361,15.,100.,reverse=True), hb(10,13,(-7,8),6.,14.,361,15.,100.,reverse=True)]),
        up_air=dict(display_name='High Point', total_frames=44, landing_lag=10, autocancel_before=4, autocancel_after=37, hitboxes=[hb(10,14,TIP,7.2,14.,80,30.,95.)]),
        down_air=dict(display_name='Full Stop', total_frames=62, landing_lag=24, autocancel_before=4, motion_start=16, motion_end=34, motion_velocity=(0.,-3.1), hitboxes=[hb(16,34,(4,2),7.4,16.,75,40.,80.), hb(16,34,(-5,2),7.4,16.,75,40.,80.)]),
        up_special=dict(display_name='Rising Point', total_frames=60, landing_lag=28, motion_start=9, motion_end=33, motion_velocity=(.55,1.9), motion_steer=.75, ends_in_helpless=True, ledge_grab_frame=14, reverse_frame=5, hitboxes=[hb(9,30,TIP,7.4,11.,60,58.,76.), hb(9,14,(9,8),7.,11.,60,58.,76.)]),
        neutral_special=dict(display_name='Dust-Up', total_frames=50, continues_on_landing=True, projectiles=[dict(spawn_frame=20, offset=(15,5), velocity=(2.0,0.), drag=.012, lifetime=70, max_alive=2, end_strength=.6, rolls=True, scene='dust', hit=dict(radius=5.2, damage=6., angle=74, base_knockback=46., knockback_growth=42.))], hitboxes=[]),
        side_special=dict(display_name='Get to the Point', total_frames=66, continues_on_landing=True, armor_from=9, armor_to=29, armor_hits=2, loop_from=14, loop_to=29, charge_max=90, charge_power=2., motion_start=12, motion_end=29, motion_velocity=(2.05,0.), gravity_during_motion=True, motion_end_speed=.55, one_motion_in_air=True, hitboxes=[hb(12,33,HORN,6.,9.,46,52.,76.), hb(12,33,(7,8),7.,9.,46,52.,76.)]),
        down_special=dict(display_name='Agree to Disagree', total_frames=86, continues_on_landing=True, counter_from=5, counter_to=34, counter_frame=47, counter_takes=1., counter_power=1.2, intangible_from=47, intangible_to=56, parts=[dict(last_frame=46), dict(last_frame=86)], hitboxes=[hb(53,56,HORN,7.,10.,361,42.,86.), hb(53,56,(8,8),7.4,10.,361,42.,86.)]),
        grab=dict(display_name='Case in Point', total_frames=41, hitboxes=[grab(9,10,('head',(.62,-.05,0)),5.6)]),
        dash_grab=dict(display_name='Press the Point', total_frames=49, motion_start=1, motion_end=11, motion_velocity=(1.5,0.), hitboxes=[grab(11,13,('head',(.62,-.05,0)),5.4)]),
        pummel=dict(display_name='Belabour', total_frames=8, hitboxes=[pummel(2,1.7,2.1)]),
        forward_throw=dict(display_name='Dismissed', total_frames=42, hitboxes=[throw(17,12.,40,62.,66.)]),
        back_throw=dict(display_name='Overruled', total_frames=44, hitboxes=[throw(20,13.,45,60.,68.,reverse=True)]),
        up_throw=dict(display_name='Up for Debate', total_frames=40, hitboxes=[throw(13,10.,90,72.,52.)]),
        down_throw=dict(display_name='Settled', total_frames=48, hitboxes=[throw(22,9.,68,60.,50.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('rhino', LIMBS, BASE, (-.05,.92,0), tail=['tail1','tail2','tail3'], front=.96, hind=.92, body=.72, flex=.5, jaw=(2.,.35), mid=9.); r.borrow(T, M); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k); G = lambda *p, **k: r.fit(D(*p, **k))
    # the body barely bends, so the neck and head carry everything
    aim = lambda n, h, y=0, c=0, cy=0, hp=0: dict(neck=(n/2+n/2,y,0), head=(h,y*.7,0), chest=(c,cy,0), hips=(hp,0,0))
    F = lambda *p, **k: {**r.fit(D(*p)), **r.norm(k)}
    A('idle' , 110, lambda t: F(dict(root=(.008*S(t),-.012+.012*C(t),0), tail1=(-4,20*S(2*t),0), tail2=(0,24*S(2*t-.1),0)), neck=(1.6*S(t-.05),3*S(t+.2),0), head=(-1.4*S(t),4*S(t+.2),0), jaw=2+1.*S(2*t)), loop=True)
    big = lambda a: {**r.fit(D(H(.40,.40,.24), F2(-.42,.30,.24))), 'hips.0': 6., 'spine.0': -10., 'chest.0': -12., 'neck.0': -14., 'head.0': -10., 'all.1': .16, 'spin': a}
    A('roll', 30, [(0,'l',{}), (4,'o',big(-20.)), (22,'s',big(-340.)), (30,'s',{'spin': -360.})], tail=0)
    A('jab', [(0,'l',{}), (3,'o',F(dict(root=(-.10,-.03,0)), **aim(-14,-16))), (5,'x',F(dict(root=(.20,-.02,0)), **aim(-12,-22), jaw=-4)), (8,'l',F(dict(root=(.20,.0,0)), **aim(-6,-14))), (14,'s',F(dict(root=(.06,0,0)), **aim(-4,-6))), (23,'s',{})])
    A('forward_tilt', [(0,'l',{}), (6,'o',F(dict(root=(-.10,-.04,0)), **aim(-16,-14,28,2,8))), (9,'x',F(dict(root=(.20,-.02,0)), **aim(-14,-22,-6,0,-4), jaw=-6)), (12,'l',F(dict(root=(.22,.02,0)), **aim(6,2,-26,2,-10), jaw=-4)), (22,'s',F(dict(root=(.08,0,0)), **aim(2,2,-12))), (36,'s',{})])
    A('up_tilt', [(0,'l',{}), (5,'o',F(dict(root=(-.04,-.16,0)), **aim(-24,-22))), (8,'x',F(H(.66,.23,g=1), dict(root=(.10,.06,0)), **aim(18,24,0,6,0,10), jaw=-8)), (12,'l',F(H(.62,.23,g=1), dict(root=(.08,.08,0)), **aim(26,34,0,8,0,12), jaw=-6)), (22,'s',F({}, **aim(10,10,0,2,0,4))), (38,'s',{})])
    A('down_tilt', [(0,'l',{}), (4,'o',F(dict(root=(-.08,-.18,0)), **aim(-20,-10,16))), (7,'x',F(dict(root=(.18,-.22,0)), **aim(-20,-14,-4,-4), jaw=-4)), (10,'l',F(dict(root=(.18,-.18,0)), **aim(-16,-8,-14,-4))), (29,'s',{})])
    bow = D(aim(-13,-15,0,-2), jaw=-4.); A('dash_attack', over(r, 54, 'run', 15, bow, 30, 50))
    A('forward_smash', [(0,'l',{}), (14,'o',F(H(.70,.62,.30), F2(-.66,.10,.28,g=1), dict(root=(-.16,.10,0)), **aim(16,6,0,4,0,20))), (15,'l',F(H(.70,.64,.30), F2(-.66,.10,.28,g=1), dict(root=(-.17,.11,0)), **aim(17,7,0,4,0,21))), (18,'o',F(H(.72,.76,.30), F2(-.66,.10,.28,g=1), dict(root=(-.24,.16,0)), **aim(22,10,0,4,0,27), jaw=-6)), (22,'I',F(H(.86,.23,.32,g=1), F2(-.98,.10,.28,g=.8), dict(root=(.50,-.10,0)), **aim(-18,-24,0,-4,0,-2), jaw=-10)), (25,'l',F(H(.86,.23,.32,g=1), F2(-.98,.10,.28,g=.8), dict(root=(.52,-.08,0)), **aim(-10,-16,0,-4), jaw=-8)), (31,'o',F(H(.86,.23,.32,g=1), F2(-.94,.10,.28,g=.8), dict(root=(.46,-.10,0)), **aim(-8,-10,0,-4))), (46,'s',F(dict(root=(.16,-.04,0)), **aim(-4,-4))), (62,'s',{})])
    A('up_smash', [(0,'l',{}), (8,'o',F(dict(root=(-.04,-.24,0)), **aim(-20,-16,0,-4))), (9,'l',F(dict(root=(-.04,-.25,0)), **aim(-20,-16,0,-4))), (14,'I',F(H(.66,.60,.30), F2(-.60,.10,.28,g=1), dict(root=(.02,.14,0)), **aim(24,28,0,10,0,28), jaw=-10)), (17,'l',F(H(.66,.64,.30), F2(-.60,.10,.28,g=1), dict(root=(.0,.16,0)), **aim(30,38,0,12,0,30), jaw=-8)), (23,'o',F(H(.68,.56,.30), F2(-.60,.10,.28,g=1), dict(root=(0,.10,0)), **aim(22,26,0,8,0,24))), (38,'s',F(H(.58,.23,g=1), dict(root=(0,-.06,0)), **aim(2,2))), (55,'s',{})])
    A('down_smash', [(0,'l',{}), (6,'o',F(H(.72,.80,.32), F2(-.58,.10,.28,g=1), dict(root=(-.10,.14,0)), **aim(10,4,0,6,0,28))), (10,'o',F(H(.74,.96,.32), F2(-.58,.10,.28,g=1), dict(root=(-.12,.18,0)), **aim(14,8,0,8,0,33), jaw=-4)), (13,'I',F(H(.58,.23,.42,g=1), F2(-.84,.10,.34,g=1), dict(root=(.02,-.34,0)), **aim(-10,4,0,-2,0,-3), jaw=-12)), (16,'l',F(H(.58,.23,.42,g=1), F2(-.84,.10,.34,g=1), dict(root=(.02,-.38,0)), **aim(-12,2,0,-2,0,-3), jaw=-10)), (22,'o',F(H(.58,.23,.42,g=1), F2(-.84,.10,.34,g=1), dict(root=(.02,-.30,0)), **aim(-8,2))), (56,'s',{})])
    A('forward_air', [(0,'l',F(AIR)), (10,'o',F(AIR, H(.60,.40,.30), F2(-.70,.24,.24), dict(root=(-.10,.06,0)), **aim(-24,-18,0,2,0,12))), (14,'x',F(AIR, H(.98,.40,.26), F2(-1.20,.20,.24,k=-50), dict(root=(.16,.06,0)), **aim(4,-8,0,4,0,6), jaw=-10)), (17,'l',F(AIR, H(.98,.40,.26), F2(-1.20,.20,.24,k=-50), dict(root=(.16,.08,0)), **aim(14,6,0,4,0,10), jaw=-8)), (28,'s',F(AIR, **aim(4,2,0,0,0,8))), (50,'s',F(AIR))])
    A('up_air', [(0,'l',F(AIR)), (6,'o',F(AIR, dict(root=(0,-.08,0)), **aim(-26,-20,0,-4,0,2))), (10,'x',F(AIR, H(.72,.50,.36), F2(-.94,.0,.22,k=-50), dict(root=(.08,.16,0)), **aim(24,28,0,10,0,28), jaw=-10)), (14,'l',F(AIR, H(.72,.50,.36), F2(-.94,.0,.22,k=-50), dict(root=(.08,.18,0)), **aim(30,36,0,10,0,30), jaw=-8)), (26,'s',F(AIR, **aim(6,6,0,2,0,14))), (44,'s',F(AIR))])
    flop = F(H(.80,.36,.62), F2(-1.02,.24,.56,k=-30), dict(root=(0,.10,0), tail1=(50,0,0)), **aim(12,10,0,0,0,-3), jaw=-10)
    A('down_air', [(0,'l',F(AIR)), (10,'o',F(AIR, H(.58,.56,.30), F2(-.60,.40,.24), dict(root=(0,.24,0)), **aim(-14,-12,0,0,0,8))), (15,'l',F(AIR, H(.58,.58,.30), F2(-.60,.42,.24), dict(root=(0,.28,0)), **aim(-16,-14,0,0,0,8))), (17,'x',flop), (36,'l',flop), (62,'s',F(AIR))])
    rise = F(AIR, H(.80,.72,.28), F2(-1.10,-.04,.22,k=-60), dict(root=(.10,.12,0), tail1=(-20,0,0)), **aim(18,14,0,6,0,38), jaw=-10)
    A('up_special', [(0,'l',{}), (7,'o',F(F2(-.66,.10,.28,g=1), dict(root=(-.08,-.30,0)), **aim(-22,-20))), (10,'x',rise), (32,'l',D(rise, r.norm(aim(28,30,0,8,0,42)))), (42,'s',F(AIR)), (60,'s',F(AIR, hips=-6.))])
    # --- specials
    paw = lambda x, y, n=0, rx=0.: F(R(x,y,.28), L(.56,.23,.30,g=1), F2(-.80,.10,.28,g=1), dict(root=(rx,-.08,0)), **aim(-16+n,-12+n,0,-2), jaw=2)
    A('neutral_special', [(0,'l',{}), (5,'o',paw(.92,.50)), (8,'x',paw(.36,.24,-2,-.04)), (12,'o',paw(.94,.52)), (15,'x',paw(.32,.24,-2,-.06)), (18,'o',paw(.20,.40,-4,-.10)), (20,'x',paw(1.06,.44,22,.12)), (25,'l',paw(1.04,.34,24,.12)), (34,'o',paw(.70,.23,6,.04)), (50,'s',{})])
    A('side_special', over(r, 66, 'run', 16, bow, 33, 60))
    calm = lambda y, n: F(H(.56,.23,.36,g=1), F2(-.80,.10,.34,g=1), dict(root=(-.06,y,0), tail1=(-4,0,0)), **aim(n,-6,0,4), jaw=5)                    # chest out, eyes front: go on, then
    drive = lambda x, n: F(H(.88,.23,.32,g=1), F2(-1.0,.10,.28,g=.8), dict(root=(x,-.08,0)), **aim(n,n-6,0,-4,0,-2), jaw=-10)
    A('down_special', [(0,'l',{}), (5,'o',calm(.04,14)), (20,'l',calm(.05,16)), (34,'l',calm(.04,14)), (46,'s',{}), (47,'o',F(dict(root=(-.10,-.10,0)), **aim(-18,-16,0,-4))), (49,'l',F(dict(root=(-.18,-.12,0)), **aim(-20,-18,0,-4))), (53,'x',drive(.50,-14)), (57,'l',drive(.52,8)), (66,'o',drive(.36,2)), (86,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/rhino/rhino.glb')
