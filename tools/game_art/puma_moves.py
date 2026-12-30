"""Hush: frame data and performance. Borrows the tiger's gait, then never quite lands where you look."""
from kin import *
import tiger_moves as T
from tiger_moves import R, L, H, FR, FL, F2, AIR, LIMBS, REAR
BASE = dict(jaw=12., head=(0,0,0), chest=-1., tail1=(-4,0,0), tail2=(4,0,0), tail3=(4,0,0), tail4=(6,0,0), tail5=(8,0,0))
def raw():
    return dict(
        jab=dict(display_name='Shush', total_frames=16, hitboxes=[hb(3,4,('handR',1,0),4.2,2.5,361,18.,40.,near=.5)]),
        forward_tilt=dict(display_name='Quiet Word', total_frames=25, hitboxes=[hb(6,8,('handR',1,0),4.6,7.,361,15.,90.,near=.5)]),
        up_tilt=dict(display_name='Hush Puppy', total_frames=26, hitboxes=[hb(5,9,('handR',0,0),5.6,6.,95,34.,92.), hb(5,7,(11,8),4.8,6.,95,34.,92.)]),
        down_tilt=dict(display_name='Slink', total_frames=27, motion_start=4, motion_end=13, motion_velocity=(1.9,0.), hitboxes=[hb(5,12,(11,3.5),4.6,6.5,70,48.,45.), hb(5,12,(3,3.5),4.4,6.5,70,48.,45.)]),
        dash_attack=dict(display_name='Silent Treatment', total_frames=36, hitboxes=[hb(6,13,(11,6),5.,8.,70,60.,62.), hb(6,13,(3,6),4.8,8.,70,60.,62.)], motion_start=1, motion_end=17, motion_velocity=(2.75,0.)),
        forward_smash=dict(display_name='Pin Drop', total_frames=49, charge_frame=10, motion_start=13, motion_end=20, motion_velocity=(1.7,0.), hitboxes=[hb(17,20,(13,7),6.,15.5,361,28.,97.), hb(17,20,(5,7),5.2,14.,361,28.,95.)]),
        up_smash=dict(display_name='Cat Flap', total_frames=41, charge_frame=6, hitboxes=[hb(9,10,'footR',6.4,13.5,86,32.,97.), hb(9,10,(6,7),5.4,13.5,86,32.,97.), hb(11,14,'footR',6.6,13.5,86,32.,97.)]),
        down_smash=dict(display_name='Pussyfoot', total_frames=42, charge_frame=4, hitboxes=[hb(6,8,(13.5,3.5),5.2,11.,28,30.,90.), hb(11,13,(-14.5,4),5.8,11.,28,30.,90.,reverse=True)]),
        neutral_air=dict(display_name='Purr-ouette', total_frames=38, landing_lag=6, autocancel_before=4, autocancel_after=31, hitboxes=[hb(4,7,(0,8),9.2,7.,361,20.,85.), hb(8,20,(0,8),7.8,4.5,361,20.,80.)]),
        forward_air=dict(display_name='Cat Burglar', total_frames=34, landing_lag=8, autocancel_before=4, autocancel_after=28, hitboxes=[hb(8,11,('handR',.5,0),5.2,8.5,361,20.,92.,near=.55)]),
        back_air=dict(display_name='Tail Wind', total_frames=33, landing_lag=8, autocancel_before=4, autocancel_after=26, hitboxes=[hb(7,10,(-15,8),5.4,11.5,361,15.,100.,reverse=True), hb(7,10,(-7,8),5.,10.,361,15.,96.,reverse=True)]),
        up_air=dict(display_name='Moonlight Flit', total_frames=30, landing_lag=6, autocancel_before=4, autocancel_after=24, hitboxes=[hb(5,9,(5,17),6.2,7.5,82,28.,95.)]),
        down_air=dict(display_name='Drop Dead Quiet', total_frames=42, landing_lag=16, autocancel_before=4, motion_start=12, motion_end=24, motion_velocity=(1.45,-2.3), hitboxes=[hb(12,24,(8,2.5),5.4,10.,60,40.,72.)]),
        up_special=dict(display_name='Lie Low, Leap High', total_frames=40, landing_lag=18, motion_start=6, motion_end=22, motion_velocity=(.25,2.75), motion_steer=.9, ends_in_helpless=True, ledge_grab_frame=11, reverse_frame=4, hitboxes=[hb(6,14,(5,12),7.,7.,70,55.,72.)]),
        neutral_special=dict(display_name='Hold That Thought', total_frames=50, landing_lag=16, charge_frame=8, charge_max=60, charge_power=1.6, charge_reach=1.75, motion_start=10, motion_end=22, motion_velocity=(2.0,.8), gravity_during_motion=True, motion_end_speed=.5, one_motion_in_air=True, hitboxes=[hb(11,23,(12,6.5),5.4,9.,48,42.,78.), hb(11,23,(4,6.5),5.,9.,48,42.,78.)]),
        side_special=dict(display_name='Not a Peep', total_frames=50, continues_on_landing=True, motion_start=8, motion_end=17, motion_velocity=(3.7,0.), motion_end_speed=.15, one_motion_in_air=True, passes_through=True, intangible_from=8, intangible_to=17, hitboxes=[hb(23,25,(x,7),7.5,9.,60,46.,72.,reverse=True) for x in (-7,-17,-27)]),
        down_special=dict(display_name='Lights Out', total_frames=38, continues_on_landing=True, condition_frame=14, boost_frame=14, boost=1.35, fade=120, hitboxes=[]),
        grab=dict(display_name='Hold Your Tongue', total_frames=33, hitboxes=[grab(6,7,('jaw',3,-1),4.6)]),
        dash_grab=dict(display_name='Catch and Carry', total_frames=40, motion_start=1, motion_end=9, motion_velocity=(1.9,0.), hitboxes=[grab(8,10,('jaw',3,-1),4.4)]),
        pummel=dict(display_name='Nip', total_frames=5, hitboxes=[pummel(1,1.,1.7)]),
        forward_throw=dict(display_name='Drop It', total_frames=34, hitboxes=[throw(14,8.,42,60.,60.)]),
        back_throw=dict(display_name='Out the Cat Door', total_frames=34, hitboxes=[throw(15,9.,45,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Curiosity', total_frames=34, hitboxes=[throw(11,6.,88,72.,48.)]),
        down_throw=dict(display_name='Scruffed', total_frames=36, hitboxes=[throw(16,5.,76,64.,38.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('puma', LIMBS, BASE, (-.12,.70,0), tail=['tail1','tail2','tail3','tail4','tail5'], front=.90, hind=.94, body=.95, jaw=(12.,.9), mid=7.); r.borrow(T, M); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k)
    slink = D(H(1.20,.26,.24), F2(-1.10,.10,.26,g=.8), root=(.12,-.40,0), hips=-2, chest=2, neck=6, head=(-4,0,0), jaw=0, tail1=(18,0,0), tail2=(-8,0,0), tail3=(-10,0,0), tail4=(-10,0,0))
    A('down_tilt', [(0,'l',{}), (3,'o',D(H(.62,.23,.32,g=1), F2(-.62,.10,.28,g=1), root=(-.08,-.36,0), hips=4, neck=8)), (5,'x',slink), (13,'l',D(slink, H(1.10,.23,.24), root=(.12,-.42,0))), (19,'s',D(H(.70,.23,.32,g=1), F2(-.74,.10,.28,g=1), root=(.04,-.30,0), neck=8)), (27,'s',{})])
    soar = D(H(1.42,.72,.18), F2(-1.50,.52,.18,k=-75), root=(.10,.18,0), hips=8, chest=2, neck=-6, head=(-2,0,0), jaw=-10, tail1=(10,0,0), tail3=(-6,0,0), tail4=(-10,0,0), tail5=(-10,0,0))
    coil = D(H(.34,.23,.30,g=1), F2(-.58,.10,.28,g=1), root=(-.22,-.36,0), hips=10, spine=-10, chest=-4, neck=6, head=(2,0,0), jaw=10, tail1=(-10,0,0))
    A('forward_smash', [(0,'l',{}), (10,'o',coil), (11,'l',D(coil, root=(-.23,-.37,0))), (13,'i',D(H(.90,.60,.24), F2(-.80,.10,.26,g=.7), root=(-.02,-.10,0), hips=18, chest=4, neck=-6, jaw=0)), (17,'o',soar), (20,'l',D(soar, H(1.40,.42,.16), root=(.12,.04,0), hips=-4, jaw=-14)), (25,'o',D(H(1.02,.23,.28,g=1), F2(-.70,.16,.26), root=(.08,-.20,0), hips=8, chest=-10, neck=8)), (49,'s',{})])
    flip = lambda a, **k: D(H(.78,.70,.24), F2(-.90,.34,.20,k=-40), hips=4, spine=8, chest=10, neck=6, head=(6,0,0), jaw=2, spin=a, **k)                       # a backflip that kicks on the way over
    A('up_smash', [(0,'l',{}), (6,'o',coil), (7,'l',coil), (9,'i',D(flip(60), F2(-1.10,.0,.18,k=-70), all=(0,.35,0))), (11,'l',D(flip(130), F2(-1.36,.10,.18,k=-70), all=(0,.62,0))), (14,'l',D(flip(215), F2(-1.36,.10,.18,k=-70), all=(0,.72,0))), (21,'o',D(flip(330), all=(0,.36,0))), (28,'o',D(H(.60,.23,.32,g=1), F2(-.78,.10,.26,g=1), root=(0,-.24,0), neck=8, spin=360)), (41,'s',D(spin=360))], tail=.6)
    curl = D(AIR, H(.76,.52,.36), F2(-.84,.44,.32), hips=-4, spine=-8, chest=-6, root=(0,.02,0), jaw=0, tail1=(16,0,0))
    A('neutral_air', [(0,'l',AIR), (3,'o',D(curl, roll=-60)), (6,'l',D(curl, roll=140)), (20,'o',D(curl, roll=690)), (28,'s',D(AIR, roll=720)), (38,'l',D(AIR, roll=720))], tail=.5)
    whip = D(AIR, H(.92,.56,.26), F2(-1.02,.14,.24), hips=(-10,0,0), chest=4, neck=6, head=(4,36,0), jaw=-6, tail1=(22,0,0), tail2=(8,0,0), tail3=(-14,0,0), tail4=(-22,0,0), tail5=(-22,0,0))
    A('back_air', [(0,'l',AIR), (4,'o',D(AIR, F2(-.66,.40,.24), hips=14, spine=-14, tail1=(-66,0,0), tail2=(-10,0,0), tail3=(-10,0,0))), (7,'x',D(whip, F2(-1.60,.66,.16,k=-80), root=(-.06,.08,0))), (11,'l',D(whip, F2(-1.56,.62,.16,k=-80), root=(-.06,.08,0))), (20,'s',D(AIR, F2(-1.0,.30,.22,k=-30))), (33,'s',AIR)], tail=.35)
    spear = D(AIR, H(1.40,-.30,.18), F2(-1.36,.86,.20,k=-70), hips=-40, spine=-2, chest=-2, neck=12, head=(6,0,0), root=(-.06,.18,0), jaw=-12, tail1=(24,0,0), tail3=(-6,0,0))
    A('down_air', [(0,'l',AIR), (8,'o',D(AIR, H(.50,.62,.30), F2(-.50,.44,.24), hips=22, spine=-16, neck=-14, root=(0,.14,0), jaw=2)), (12,'x',spear), (24,'l',spear), (32,'s',D(AIR, hips=-8)), (42,'s',AIR)])
    # --- specials
    A('neutral_special', [(0,'l',{}), (8,'o',coil), (9,'l',D(coil, root=(-.24,-.38,0))), (11,'x',soar), (18,'l',soar), (23,'l',D(soar, H(1.30,.30,.18), root=(.10,.04,0), hips=-8, neck=2, jaw=-14)), (32,'o',D(AIR, H(.96,.30,.26), hips=-6)), (50,'s',AIR)])
    r.anim('neutral_special_charge', 40, lambda t: D(coil, root=(-.23+.01*S(t),-.37,.03*S(3*t)), hips=(10,0,5*S(3*t)), tail1=(-10,14*S(3*t-.1),0), tail2=(4,16*S(3*t-.2),0), tail3=(4,18*S(3*t-.3),0), head=(2,0,0), jaw=10), loop=True)                     # the wiggle before the pounce
    A('side_special', [(0,'l',{}), (7,'o',D(coil, root=(-.16,-.40,0))), (9,'x',D(slink, jaw=6)), (17,'l',D(slink, H(1.14,.23,.24), jaw=6)), (21,'o',D(H(.60,.23,.32,g=1), F2(-.72,.10,.28,g=1), root=(-.08,-.06,0), hips=2, neck=6, head=(2,0,0), jaw=12, tail1=(-40,0,0), tail2=(-10,0,0))), (23,'x',D(R(.70,.62,.24), L(.56,.23,.28,g=1), F2(-.72,.10,.28,g=1), root=(-.04,.0,0), hips=0, neck=(14,0,0), head=(10,0,0), jaw=13, tail1=(24,0,0), tail2=(-10,0,0), tail3=(-16,0,0))), (32,'l',D(R(.70,.58,.24), L(.56,.23,.28,g=1), F2(-.72,.10,.28,g=1), root=(-.04,.0,0), neck=(14,0,0), head=(8,14,0), jaw=13, tail1=(20,0,0))), (50,'s',{})], tail=.6)
    hide = lambda y: D(H(.74,.23,.36,g=1), F2(-.72,.10,.34,g=1), root=(0,y,0), hips=0, chest=-2, neck=(-6,0,0), head=(-4,0,0), jaw=13, tail1=(24,0,0), tail2=(-4,0,0), tail3=(-8,0,0))
    A('down_special', [(0,'l',{}), (5,'o',D(root=(-.04,.05,0), neck=(12,0,0), head=(6,20,0), tail1=(-20,0,0))), (14,'s',hide(-.40)), (24,'l',hide(-.42)), (38,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/puma/puma.glb')
