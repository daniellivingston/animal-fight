"""Short Fuse: frame data and performance. The smallest one here, and nobody has told him."""
from kin import *
import tiger_moves as T
from tiger_moves import R, L, H, FR, FL, F2, AIR
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-1,-.1,.35)), hL=dict(chain=['armL','foreL','handL'], pole=(-1,-.1,.35)), fR=dict(chain=['thighR','shinR','footR'], pole=(1,.2,.4)), fL=dict(chain=['thighL','shinL','footL'], pole=(1,.2,.4)))
BASE = dict(jaw=10., head=(0,0,0))
def raw():
    return dict(
        jab=dict(display_name='Spark', total_frames=14, hitboxes=[hb(3,4,('handR',1.5,0),4.2,2.8,361,20.,40.,near=.5)]),
        forward_tilt=dict(display_name='Flare-Up', total_frames=24, hitboxes=[hb(6,8,('handR',1.5,0),4.8,8.5,361,15.,95.,near=.5)]),
        up_tilt=dict(display_name='Hit the Roof', total_frames=25, hitboxes=[hb(5,9,('handR',0,1),5.6,6.5,92,34.,96.), hb(5,7,(9.5,5),4.8,6.5,92,34.,96.)]),
        down_tilt=dict(display_name='Slow Burn', total_frames=17, hitboxes=[hb(4,5,('handR',1.5,0),4.2,5.,68,34.,50.,near=.5)]),
        dash_attack=dict(display_name='Short Circuit', total_frames=35, motion_start=1, motion_end=14, motion_velocity=(2.45,0.), hitboxes=[hb(6,13,(8.5,5),5.2,9.,60,56.,68.), hb(6,13,(1,5),5.,9.,60,56.,68.)]),
        forward_smash=dict(display_name='Blow a Gasket', total_frames=44, charge_frame=8, hitboxes=[hb(14,16,('handR',2,0),6.,16.5,361,28.,99.), hb(14,16,(6,6),5.6,15.,361,28.,96.)]),
        up_smash=dict(display_name='Blow Your Top', total_frames=40, charge_frame=6, hitboxes=[hb(10,13,('handR',0,0),6.4,14.5,88,32.,97.), hb(10,12,(9,7),5.4,14.5,88,32.,97.)]),
        down_smash=dict(display_name='Meltdown', total_frames=42, charge_frame=4, hitboxes=[hb(6,15,(9,4),5.6,12.5,32,30.,93.), hb(6,15,(-9,4),5.6,12.5,32,30.,93.,reverse=True)]),
        neutral_air=dict(display_name='Powder Keg', total_frames=38, landing_lag=6, autocancel_before=3, autocancel_after=31, hitboxes=[hb(3,6,(0,6),8.4,8.,361,20.,90.), hb(7,20,(0,6),7.2,5.,361,20.,85.)]),
        forward_air=dict(display_name='Flash Point', total_frames=31, landing_lag=8, autocancel_before=4, autocancel_after=26, hitboxes=[hb(7,9,('handR',1,0),5.2,9.5,361,20.,94.,near=.5)]),
        back_air=dict(display_name='Backfire', total_frames=33, landing_lag=8, autocancel_before=4, autocancel_after=27, hitboxes=[hb(7,10,(-11.5,6),5.2,11.5,361,15.,98.,reverse=True), hb(7,10,(-5,6),4.8,11.5,361,15.,98.,reverse=True)]),
        up_air=dict(display_name='Fly Into a Rage', total_frames=31, landing_lag=7, autocancel_before=4, autocancel_after=25, hitboxes=[hb(6,9,('jaw',2,1),6.2,8.5,84,28.,96.)]),
        down_air=dict(display_name='Drop the Bomb', total_frames=46, landing_lag=16, autocancel_before=4, motion_start=11, motion_end=26, motion_velocity=(.5,-2.5), hitboxes=[hb(11,26,(3,1),6.,11.5,70,38.,80.)]),
        up_special=dict(display_name='Fly Off the Handle', total_frames=40, landing_lag=20, motion_start=5, motion_end=21, motion_velocity=(.75,2.3), motion_steer=.7, ends_in_helpless=True, ledge_grab_frame=10, reverse_frame=3, hitboxes=[hb(5,20,(4,9),7.4,8.5,62,56.,76.)]),
        neutral_special=dict(display_name='Raise a Stink', total_frames=46, continues_on_landing=True, projectiles=[dict(spawn_frame=17, offset=(12,6.5), velocity=(1.3,.10), drag=.10, lifetime=150, max_alive=1, rehit=34, solid=False, scene='musk', hit=dict(radius=8., damage=2., angle=70, base_knockback=0., knockback_growth=100., set_knockback=26.))], hitboxes=[]),
        side_special=dict(display_name='Throw a Fit', total_frames=48, continues_on_landing=True, loop_from=8, loop_to=15, loop_rehits=True, charge_max=80, motion_start=6, motion_end=15, motion_velocity=(1.0,0.), gravity_during_motion=True, motion_end_speed=.6, one_motion_in_air=True, hitboxes=[hb(9,10,('handR',1.5,0),5.2,1.3,14,0.,100.,near=.5,set_knockback=36.), hb(13,14,('handL',1.5,0),5.2,1.3,14,0.,100.,near=.5,set_knockback=36.,group=1), hb(20,22,(9.5,6),6.4,5.,42,52.,96.,group=2), hb(20,22,(3,5),5.4,5.,42,52.,96.,group=2)]),
        down_special=dict(display_name='See Red', total_frames=50, continues_on_landing=True, condition_frame=24, self_damage=8., rage=360, rage_speed=1.2, rage_power=1.25, hitboxes=[]),
        grab=dict(display_name='Hold a Grudge', total_frames=34, hitboxes=[grab(6,7,('jaw',2.5,0),4.8)]),
        dash_grab=dict(display_name='Pick a Fight', total_frames=41, motion_start=1, motion_end=9, motion_velocity=(1.8,0.), hitboxes=[grab(8,10,('jaw',2.5,0),4.6)]),
        pummel=dict(display_name='Gnash', total_frames=5, hitboxes=[pummel(1,1.2,1.7)]),
        forward_throw=dict(display_name='Temper Toss', total_frames=34, hitboxes=[throw(14,9.,42,58.,64.)]),
        back_throw=dict(display_name='Sore Loser', total_frames=34, hitboxes=[throw(15,10.,45,58.,68.,reverse=True)]),
        up_throw=dict(display_name='Go Ballistic', total_frames=34, hitboxes=[throw(11,7.,88,70.,50.)]),
        down_throw=dict(display_name='Rub It In', total_frames=40, hitboxes=[throw(20,7.,74,62.,42.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('wolverine', LIMBS, BASE, (-.08,.50,0), tail=['tail1','tail2','tail3'], front=.62, hind=.50, body=.55, jaw=(10.,1.2), heel=.7, mid=5.); r.borrow(T, M); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k); F = lambda *p, **k: {**r.fit(D(*p)), **r.norm(k)}
    # both paws at once, thrown like he means it
    A('forward_smash', [(0,'l',{}), (8,'o',F(H(.10,1.10,.60), F2(-.62,.10,.28,g=1), dict(root=(-.16,.06,0), tail1=(-20,0,0)), hips=(44,0,0), neck=(-20,0,0), head=(-12,0,0), jaw=0)), (9,'l',F(H(.08,1.12,.60), F2(-.62,.10,.28,g=1), dict(root=(-.17,.07,0), tail1=(-20,0,0)), hips=(45,0,0), neck=(-20,0,0), head=(-12,0,0), jaw=0)), (11,'o',F(H(-.06,1.30,.66), F2(-.62,.10,.28,g=1), dict(root=(-.24,.10,0)), hips=(52,0,0), neck=(-22,0,0), head=(-10,0,0), jaw=-20)), (14,'I',F(H(1.80,.72,.10), F2(-.84,.10,.28,g=1), dict(root=(.52,.04,0), tail1=(10,0,0)), hips=(10,0,0), chest=(-6,0,0), jaw=-26)), (17,'l',F(H(1.66,.30,.02), F2(-.84,.10,.28,g=1), dict(root=(.52,-.08,0)), hips=(-2,0,0), chest=(-10,0,0), neck=(6,0,0), jaw=-24)), (23,'o',F(H(1.40,.23,.20,g=.6), dict(root=(.40,-.10,0)), chest=(-8,0,0), jaw=0)), (44,'s',{})])
    whirl = lambda a, **k: F(H(.90,.40,.52), F2(-.80,.10,.34,g=.6), dict(root=(0,-.10,0), tail1=(10,0,0)), turn=a, jaw=-22, hips=(6,0,0), head=(8,0,0), **k)
    A('down_smash', [(0,'l',{}), (4,'o',F(H(.40,.40,.40), F2(-.70,.10,.30,g=1), dict(root=(0,-.26,0)), turn=40., jaw=4)), (5,'l',F(H(.40,.40,.40), F2(-.70,.10,.30,g=1), dict(root=(0,-.27,0)), turn=44., jaw=4)), (6,'i',whirl(-30.)), (15,'l',whirl(-660.)), (22,'o',{**whirl(-720.), 'jaw': 0.}), (42,'s',{'turn': -720.})], tail=.6)
    star = F(AIR, H(1.02,.66,.70), F2(-1.04,.44,.60,k=-30), dict(root=(0,.08,0), tail1=(10,0,0)), jaw=-26, hips=(4,0,0), head=(8,0,0))
    A('neutral_air', [(0,'l',F(AIR)), (2,'o',F(AIR, H(.40,.50,.24), F2(-.50,.40,.24), hips=(0,0,0), jaw=8)), (3,'x',star), (6,'l',star), (20,'o',{**star, 'roll': 360.}), (28,'s',{**F(AIR), 'roll': 360.}), (38,'l',{**F(AIR), 'roll': 360.})], tail=.6)
    bore = F(AIR, H(1.30,.10,.10), F2(-1.40,.70,.18,k=-70), dict(root=(-.08,.24,0), tail1=(10,0,0)), hips=(-62,0,0), neck=(12,0,0), head=(8,0,0), jaw=-20)
    A('down_air', [(0,'l',F(AIR)), (8,'o',F(AIR, H(.44,.60,.30), F2(-.50,.44,.24), dict(root=(0,.26,0)), hips=(20,0,0), chest=(-10,0,0), jaw=4)), (11,'x',{**bore, 'roll': 0.}), (26,'l',{**bore, 'roll': 900.}), (34,'s',{**F(AIR), 'roll': 1080.}), (46,'l',{**F(AIR), 'roll': 1080.})], tail=.5)
    cork = F(AIR, H(1.30,.66,.12), F2(-1.36,.30,.14,k=-60), dict(root=(.10,.14,0)), hips=(52,0,0), neck=(-6,0,0), head=(-4,0,0), jaw=-22)
    A('up_special', [(0,'l',{}), (4,'o',F(F2(-.66,.10,.28,g=1), dict(root=(-.10,-.34,0)), jaw=6)), (6,'x',cork), (20,'l',{**cork, 'roll': 1080.}), (28,'s',{**F(AIR), 'roll': 1080.}), (40,'s',{**F(AIR), 'roll': 1080., 'hips.0': -8.})], tail=.6)
    # --- specials
    rump = lambda y, h, t: F(H(.80,.23,.30,g=1), F2(-.62,.10,.34,g=1), dict(root=(.06,y,0), tail1=(t,0,0), tail2=(-10,0,0)), turn=180., hips=(h,0,0), chest=(4,0,0), neck=(4,30,0), head=(4,34,0), jaw=6)                    # rear first, looking back over the shoulder
    A('neutral_special', [(0,'l',{}), (8,'o',rump(-.06,-6,-20)), (13,'o',rump(-.12,-10,-50)), (17,'x',rump(.0,-20,-84)), (22,'l',rump(.0,-20,-80)), (24,'l',rump(-.04,-17,-80)), (26,'l',rump(.0,-20,-80)), (36,'s',{'turn': 340.}), (46,'s',{'turn': 360.})], tail=.5)
    r1 = F(R(.40,.98,.50), L(1.10,.34,.20), F2(-.62,.10,.28,g=1), dict(root=(.02,.04,0)), hips=(36,0,0), chest=(0,-18,0), neck=(-16,0,0), head=(-10,8,0), jaw=-16); r2 = F(R(1.52,.62,.02), L(.50,.96,.44), F2(-.62,.10,.28,g=1), dict(root=(.14,.04,0)), hips=(30,0,0), chest=(0,20,0), neck=(-14,0,0), head=(-8,-8,0), jaw=-26)
    l1 = F(L(.40,.98,.50), R(1.10,.34,.20), F2(-.66,.10,.28,g=1), dict(root=(.04,.06,0)), hips=(36,0,0), chest=(0,18,0), neck=(-16,0,0), head=(-10,-8,0), jaw=-16); l2 = F(L(1.52,.62,.02), R(.50,.96,.44), F2(-.66,.10,.28,g=1), dict(root=(.14,.04,0)), hips=(30,0,0), chest=(0,-20,0), neck=(-14,0,0), head=(-8,8,0), jaw=-26)
    both = lambda x, y, h, j=-26: F(H(x,y,.10), F2(-.80,.10,.28,g=1), dict(root=(.34,-.04,0)), hips=(h,0,0), chest=(-6,0,0), jaw=j)
    A('side_special', [(0,'l',{}), (5,'o',l2), (8,'l',r1), (9,'x',r2), (12,'l',l1), (13,'x',l2), (16,'l',r1), (18,'o',F(H(.10,1.16,.60), F2(-.62,.10,.28,g=1), dict(root=(-.10,.10,0)), hips=(48,0,0), neck=(-20,0,0), head=(-10,0,0), jaw=-16)), (20,'x',both(1.70,.60,6)), (24,'l',both(1.50,.24,-4,-20)), (32,'o',F(H(1.0,.23,.26,g=.7), dict(root=(.16,-.08,0)), jaw=4)), (48,'s',{})], tail=.5)
    stamp = lambda s: F(({**R(.62,.62,.36), **L(.54,.23,.36,g=1)} if s else {**L(.62,.62,.36), **R(.54,.23,.36,g=1)}), F2(-.74,.10,.32,g=1), dict(root=(0,.0,0)), chest=(4,0,8 if s else -8), neck=(4,0,0), head=(0,0,-10 if s else 10), jaw=0)
    blow = lambda z: F(H(.74,1.02,.86), F2(-.56,.10,.32,g=1), dict(root=(.02,.10,0), tail1=(-40,0,0)), hips=(52,0,0), chest=(8,0,0), neck=(2,0,0), head=(16,0,z), jaw=-30)
    A('down_special', [(0,'l',{}), (4,'o',stamp(1)), (8,'x',stamp(0)), (12,'x',stamp(1)), (16,'x',stamp(0)), (20,'o',F(dict(root=(0,-.24,0)), chest=(-4,0,0), neck=(-8,0,0), head=(-10,0,0), jaw=10)), (24,'x',blow(0))]+[(24+2*i,'l',blow(9*(-1)**i*(1-i/9))) for i in range(1, 8)]+[(50,'s',{})], tail=.5)
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/wolverine/wolverine.glb')
