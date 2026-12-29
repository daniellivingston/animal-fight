"""Overbear: frame data and performance. On four legs a rug with opinions; on two, a landslide."""
from kin import *
import tiger_moves as T
from tiger_moves import R, L, H, FR, FL, F2, AIR
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-1,-.1,.4)), hL=dict(chain=['armL','foreL','handL'], pole=(-1,-.1,.4)), fR=dict(chain=['thighR','shinR','footR'], pole=(1,.2,.4)), fL=dict(chain=['thighL','shinL','footL'], pole=(1,.2,.4)))
BASE = dict(jaw=8., head=(0,0,0))
def raw():
    return dict(
        jab=dict(display_name='Bear Paw', total_frames=26, hitboxes=[hb(6,8,('handR',2.5,0),5.2,7.,361,25.,60.,near=.5)]),
        forward_tilt=dict(display_name='Bear Arms', total_frames=37, hitboxes=[hb(10,12,('handR',2.5,0),6.,12.5,361,12.,100.,near=.5)]),
        up_tilt=dict(display_name='Grin and Bear It', total_frames=39, hitboxes=[hb(9,13,('handR',0,1),7.,10.,90,35.,102.), hb(9,11,(12.5,8),5.8,10.,90,35.,102.)]),
        down_tilt=dict(display_name='Bear Down', total_frames=29, hitboxes=[hb(7,9,('handR',2.5,0),5.4,8.5,74,44.,58.,near=.5)]),
        dash_attack=dict(display_name='Bear With Me', total_frames=47, motion_start=1, motion_end=16, motion_velocity=(2.,0.), hitboxes=[hb(9,15,(13.5,8),6.2,12.5,48,60.,75.), hb(9,15,(4,8),6.2,12.5,48,60.,75.)]),
        forward_smash=dict(display_name='Unbearable', total_frames=60, charge_frame=13, hitboxes=[hb(21,23,('handR',1.5,1),7.2,22.5,361,30.,100.), hb(21,23,(8,9),6.4,20.,361,30.,96.)]),
        up_smash=dict(display_name='Bear Necessity', total_frames=54, charge_frame=8, hitboxes=[hb(14,17,('handR',0,0),7.6,18.5,88,35.,97.), hb(14,16,(9,10),6.4,18.5,88,35.,97.)]),
        down_smash=dict(display_name='Overbear', total_frames=54, charge_frame=6, hitboxes=[hb(13,15,(12,3),7.,17.,32,30.,97.), hb(13,15,(-11,3),7.,17.,32,30.,97.,reverse=True)]),
        neutral_air=dict(display_name='Loose Bearing', total_frames=47, landing_lag=10, autocancel_before=4, autocancel_after=40, hitboxes=[hb(7,10,(0,9),10.,11.,361,18.,95.), hb(11,25,(0,9),8.6,7.5,361,18.,90.)]),
        forward_air=dict(display_name='Overbearing', total_frames=52, landing_lag=14, autocancel_before=4, autocancel_after=45, hitboxes=[hb(15,18,('handR',1.5,0),6.8,16.,361,22.,95.,near=.55)]),
        back_air=dict(display_name='Bear Behind', total_frames=41, landing_lag=10, autocancel_before=4, autocancel_after=34, hitboxes=[hb(9,12,(-15,8),6.2,13.5,361,15.,100.,reverse=True), hb(9,12,(-7,8),6.,13.5,361,15.,100.,reverse=True)]),
        up_air=dict(display_name='Salmon Run', total_frames=42, landing_lag=9, autocancel_before=4, autocancel_after=35, hitboxes=[hb(9,13,('jaw',2,1),7.2,13.,82,30.,95.)]),
        down_air=dict(display_name='Hibernate', total_frames=60, landing_lag=23, autocancel_before=4, motion_start=16, motion_end=32, motion_velocity=(0.,-2.9), hitboxes=[hb(16,32,(4,2),7.,15.5,75,40.,80.), hb(16,32,(-5,2),7.,15.5,75,40.,80.)]),
        up_special=dict(display_name='Upstream', total_frames=56, landing_lag=26, motion_start=7, motion_end=33, motion_velocity=(.4,1.65), motion_steer=.9, ends_in_helpless=True, ledge_grab_frame=13, reverse_frame=4, hitboxes=[hb(7,28,(8,15),8.,9.,64,56.,76.), hb(7,12,(9,8),7.,9.,64,56.,76.)]),
        grab=dict(display_name='Bear Hug', total_frames=40, hitboxes=[grab(9,11,('handR',0,1),6.4,near=.5)]),
        dash_grab=dict(display_name='Bring It In', total_frames=48, motion_start=1, motion_end=10, motion_velocity=(1.6,0.), hitboxes=[grab(11,13,('handR',0,1),6.,near=.5)]),
        pummel=dict(display_name='Squeeze', total_frames=8, hitboxes=[pummel(2,1.7,2.1)]),
        forward_throw=dict(display_name='Bear Toss', total_frames=41, hitboxes=[throw(18,12.,42,62.,66.)]),
        back_throw=dict(display_name='Bear Back', total_frames=42, hitboxes=[throw(19,13.,45,60.,68.,reverse=True)]),
        up_throw=dict(display_name='Bear Aloft', total_frames=40, hitboxes=[throw(14,10.,90,70.,54.)]),
        down_throw=dict(display_name='Bearskin Rug', total_frames=47, hitboxes=[throw(21,9.,70,60.,48.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('grizzly', LIMBS, BASE, (-.10,.88,0), tail=['tail1'], front=1.14, hind=.90, body=.88, flex=.7, jaw=(8.,1.2), heel=.7, mid=9.); r.borrow(T, M); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k); F = lambda *p, **k: {**r.fit(D(*p)), **r.norm(k)}
    # standing: hips over the hind feet, the whole chest open to whoever is in front
    up = lambda h=62, x=.0, y=.10: dict(hips=(h,0,0), spine=(6,0,0), chest=(2,0,0), neck=(-28,0,0), head=(-30,0,0), **{'root.0': x, 'root.1': y}); FEET = F2(-.44,.10,.32,g=1)
    P = lambda arms, h=62, x=.0, y=.10, **k: {**F(arms, FEET), **r.norm(up(h, x, y)), **r.norm(k)}
    A('idle', 116, lambda t: F(dict(root=(.010*S(t),-.014+.014*C(t),0)), chest=(1.4*S(t),0,1.5*S(t+.2)), neck=(1.5*S(t-.06),4*S(t+.25),0), head=(-1.5*S(t-.06),5*S(t+.25),0), jaw=8+1.5*S(t)), loop=True)
    A('forward_smash', [(0,'l',{}), (13,'o',P(H(.16,1.62,.70), 64, -.04, .12, jaw=2)), (14,'l',P(H(.15,1.64,.70), 65, -.05, .13, jaw=2)), (18,'o',P(H(-.06,1.74,.72), 72, -.10, .16, chest=(8,0,0), jaw=-26)), (21,'I',F(H(1.62,.72,.12), F2(-.60,.10,.30,g=1), dict(root=(.40,.04,0)), hips=(16,0,0), chest=(-12,0,0), neck=(4,0,0), head=(0,0,0), jaw=-30)), (24,'l',F(H(1.44,.34,.12), F2(-.60,.10,.30,g=1), dict(root=(.42,-.10,0)), hips=(2,0,0), chest=(-16,0,0), neck=(8,0,0), head=(2,0,0), jaw=-26)), (31,'o',F(H(1.30,.23,.24,g=.6), F2(-.62,.10,.30,g=1), dict(root=(.36,-.12,0)), chest=(-12,0,0), neck=(6,0,0), jaw=0)), (46,'s',F(H(.86,.23,.30,g=.9), dict(root=(.12,-.05,0)))), (60,'s',{})])
    A('up_smash', [(0,'l',{}), (8,'o',F(H(.40,.40,.62), F2(-.60,.10,.30,g=1), dict(root=(.02,-.30,0)), hips=(10,0,0), chest=(-8,0,0), jaw=4)), (9,'l',F(H(.40,.40,.62), F2(-.60,.10,.30,g=1), dict(root=(.02,-.31,0)), hips=(10,0,0), chest=(-8,0,0), jaw=4)), (12,'i',P(H(.74,1.36,.78), 56, .04, .10, jaw=-10)), (14,'l',P(H(.46,2.44,.02), 70, .10, .22, neck=(-12,0,0), head=(-14,0,0), jaw=-30)), (18,'l',P(H(.44,2.40,.02), 71, .10, .21, neck=(-12,0,0), head=(-14,0,0), jaw=-28)), (24,'o',P(H(.48,2.2,.14), 70, .08, .18, neck=(-16,0,0), jaw=-6)), (38,'s',F(H(.66,.60,.40), hips=(20,0,0), neck=(-8,0,0))), (54,'s',{})])
    A('down_smash', [(0,'l',{}), (6,'o',P(H(.60,1.30,.50), 58, -.02, .10, jaw=0)), (7,'l',P(H(.60,1.32,.50), 59, -.02, .11, jaw=0)), (10,'o',P(H(.62,1.46,.46), 66, -.02, .18, jaw=-24)), (13,'I',F(H(.62,.23,.46,g=1), F2(-.92,.10,.42,g=1), dict(root=(.02,-.40,0)), chest=(-4,0,0), neck=(8,0,0), head=(10,0,0), jaw=-34)), (17,'l',F(H(.62,.23,.46,g=1), F2(-.92,.10,.42,g=1), dict(root=(.02,-.46,0)), chest=(-4,0,0), neck=(6,0,0), head=(8,0,0), jaw=-30)), (28,'o',F(H(.60,.23,.42,g=1), F2(-.90,.10,.38,g=1), dict(root=(.02,-.30,0)), jaw=0)), (54,'s',{})])
    flop = F(H(.90,.52,.70), F2(-1.06,.40,.56,k=-30), dict(root=(0,.12,0)), neck=(10,0,0), head=(8,0,0), jaw=-24)
    A('down_air', [(0,'l',F(AIR)), (9,'o',P(H(.50,1.40,.70), 50, 0, .30, jaw=-10)), (14,'l',P(H(.50,1.44,.70), 54, 0, .34, jaw=-16)), (17,'x',flop), (34,'l',flop), (60,'s',F(AIR))])
    A('grab', [(0,'l',{}), (6,'o',P(H(.70,1.10,.86), 40, .0, .02, jaw=0)), (9,'x',P(H(1.46,.96,.34), 34, .24, .02, jaw=-14)), (12,'l',P(H(1.36,.90,.10), 34, .24, .0, jaw=-8)), (24,'s',F(H(.90,.60,.30), dict(root=(.06,-.02,0)), hips=(14,0,0), neck=(-8,0,0))), (40,'s',{})])
    A('dash_grab', [(0,'l',{}), (6,'o',P(H(.70,1.10,.86), 36, .0, -.06, jaw=0)), (11,'x',P(H(1.50,.86,.34), 28, .30, -.06, jaw=-14)), (14,'l',P(H(1.40,.80,.10), 28, .30, -.08, jaw=-8)), (28,'s',F(H(.90,.50,.30), dict(root=(.08,-.04,0)), hips=(12,0,0), neck=(-6,0,0))), (48,'s',{})])
    hug = P(H(1.16,.98,.06), 46, .04, .04, jaw=4, neck=(-18,0,0), head=(-22,0,0)); A('hold', 60, lambda t: {**hug, 'root.1': .04+.006*S(t), 'chest.0': 2+1.5*S(t)}, loop=True); A('pummel', [(0,'l',hug), (2,'x',{**hug, **F(H(.98,1.0,-.04)), 'chest.0': -6., 'jaw': -12.}), (8,'s',hug)])
    A('forward_throw', [(0,'l',hug), (10,'o',{**hug, **F(R(.70,1.40,.40), L(.80,1.30,.10)), 'hips.0': 54., 'chest.1': -22., 'root.0': -.10}), (18,'I',F(H(1.60,.90,.16), FEET, dict(root=(.32,.04,0)), hips=(24,0,0), chest=(-8,14,0), neck=(-6,0,0), jaw=-28)), (25,'l',F(H(1.54,.82,.18), FEET, dict(root=(.32,.02,0)), hips=(22,0,0), chest=(-8,16,0), neck=(-6,0,0), jaw=-24)), (41,'s',{})])
    A('up_throw', [(0,'l',hug), (8,'o',{**hug, **F(H(1.0,.70,.10)), 'hips.0': 34., 'root.1': -.18}), (14,'I',P(H(.60,2.06,.24), 68, .06, .20, neck=(-14,0,0), head=(-14,0,0), jaw=-26)), (21,'l',P(H(.58,2.0,.34), 67, .06, .18, neck=(-14,0,0), head=(-14,0,0), jaw=-22)), (40,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/grizzly/grizzly.glb')
