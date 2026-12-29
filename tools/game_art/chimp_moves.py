"""Shenanigan: frame data and performance. The gorilla's playbook, read upside down and at speed."""
from kin import *
import gorilla_moves as G
from gorilla_moves import R, L, H, FR, FL, F2, AIR
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-1,-.1,.75)), hL=dict(chain=['armL','foreL','handL'], pole=(-1,-.1,.75)), fR=dict(chain=['thighR','shinR','footR'], pole=(1,.35,.55)), fL=dict(chain=['thighL','shinL','footL'], pole=(1,.35,.55)))
BASE = dict(jaw=0., head=(0,0,0))
def raw():
    return dict(
        jab=dict(display_name='Ape-ology', total_frames=17, hitboxes=[hb(3,4,('handR',1.5,0),4.4,3.6,361,22.,50.,near=.5)]),
        forward_tilt=dict(display_name='Long Arm of the Lawless', total_frames=28, hitboxes=[hb(7,9,('handR',1.5,0),5.,8.,361,14.,96.,near=.5)]),
        up_tilt=dict(display_name='High Five', total_frames=27, hitboxes=[hb(6,10,('handR',0,1),6.2,6.5,90,36.,98.), hb(6,8,(8,7),4.8,6.5,90,36.,98.)]),
        down_tilt=dict(display_name='Banana Peel', total_frames=20, hitboxes=[hb(5,6,('handR',1,0),4.6,5.5,72,38.,50.,near=.5)]),
        dash_attack=dict(display_name='Head Over Heels', total_frames=39, motion_start=1, motion_end=20, motion_velocity=(1.95,0.), hitboxes=[hb(7,10,(5,8),7.2,9.,62,58.,66.), hb(11,18,(3,8),6.4,6.,62,52.,58.)]),
        forward_smash=dict(display_name='Slapstick', total_frames=46, charge_frame=9, hitboxes=[hb(15,17,('handR',1.5,0),6.,15.,361,28.,98.,near=.5)]),
        up_smash=dict(display_name='Round of Applause', total_frames=42, charge_frame=6, hitboxes=[hb(11,13,('handR',0,0),7.,14.,88,32.,97.), hb(11,13,(7,7),5.2,14.,88,32.,97.)]),
        down_smash=dict(display_name='Break Dance', total_frames=45, charge_frame=5, hitboxes=[hb(8,17,(9,5),6.,11.5,34,30.,92.), hb(8,17,(-9,5),6.,11.5,34,30.,92.,reverse=True)]),
        neutral_air=dict(display_name='Barrel of Laughs', total_frames=40, landing_lag=6, autocancel_before=3, autocancel_after=33, hitboxes=[hb(4,7,(0,8),9.,8.,361,20.,90.), hb(8,22,(0,8),7.8,5.,361,20.,85.)]),
        forward_air=dict(display_name='Swing Shift', total_frames=36, landing_lag=9, autocancel_before=4, autocancel_after=30, hitboxes=[hb(9,11,('handR',1,0),5.6,10.,361,20.,95.,near=.5)]),
        back_air=dict(display_name='Back Talk', total_frames=33, landing_lag=8, autocancel_before=4, autocancel_after=27, hitboxes=[hb(6,9,('footR',-1,0),5.4,10.5,361,14.,98.,reverse=True), hb(6,9,(-4,8),4.8,10.5,361,14.,98.,reverse=True)]),
        up_air=dict(display_name='Overbite', total_frames=33, landing_lag=7, autocancel_before=4, autocancel_after=27, hitboxes=[hb(6,9,(4,15.5),6.4,8.5,82,28.,95.)]),
        down_air=dict(display_name='Drop In Uninvited', total_frames=44, landing_lag=13, autocancel_before=4, autocancel_after=38, hitboxes=[hb(12,16,(-1,-1),5.8,12.,272,20.,80.)]),
        up_special=dict(display_name='Branch Manager', total_frames=48, landing_lag=20, motion_start=5, motion_end=31, motion_velocity=(.3,1.75), motion_steer=1.1, ends_in_helpless=True, ledge_grab_frame=11, reverse_frame=3, hitboxes=[hb(5,30,(3,14),7.,8.,70,54.,74.)]),
        grab=dict(display_name='Got Your Nose', total_frames=34, hitboxes=[grab(6,8,('handR',0,0),5.2,near=.45)]),
        dash_grab=dict(display_name='Yoink', total_frames=42, motion_start=1, motion_end=9, motion_velocity=(1.5,0.), hitboxes=[grab(9,11,('handR',0,0),5.,near=.4)]),
        pummel=dict(display_name='Noogie', total_frames=5, hitboxes=[pummel(1,1.1,1.7)]),
        forward_throw=dict(display_name='Fling Fling', total_frames=35, hitboxes=[throw(15,8.,44,58.,60.)]),
        back_throw=dict(display_name='Behind Your Back', total_frames=35, hitboxes=[throw(17,10.,45,58.,68.,reverse=True)]),
        up_throw=dict(display_name='Juggling Act', total_frames=35, hitboxes=[throw(12,7.,88,70.,48.)]),
        down_throw=dict(display_name='Monkey on Your Back', total_frames=39, hitboxes=[throw(17,6.,76,62.,40.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Kin('chimp', LIMBS, BASE, (-.08,.82,0), front=.93, hind=.86, body=.84, jaw=(-2.,1.), lender_jaw=9., mid=7.); r.borrow(G, M); A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k); F = lambda *p, **k: {**r.fit(D(*p)), **r.norm(k)}
    # never quite still: bobs, looks about, scratches
    A('idle', 100, lambda t: F(dict(root=(.02*S(t),-.05+.035*C(2*t),0), hips=(6+2*S(2*t),0,3*S(t)), chest=(-2+2*S(2*t+.1),6*S(t),0), hRs=(0,.02*S(2*t),0), hLs=(0,.02*S(2*t),0)), neck=(-4,8*S(t+.1),0), head=(-2+3*S(2*t+.2),12*S(t+.15),9*S(t+.3)), jaw=-3+3*S(2*t)), loop=True)
    wheel = F(AIR, H(.70,1.95,.66), F2(-.66,-.30,.66,-20), hips=48, chest=4, neck=-10, head=(-6,0,0), jaw=-16, all=(0,.10,0))
    A('dash_attack', [(0,'l',F(H(.9,.4,.5))), (5,'o',F(H(.80,1.70,.7), F2(-.70,.16,.44), hips=20, root=(-.04,-.04,0), jaw=-8)), (7,'l',{**wheel, 'spin': -50.}), (19,'l',{**wheel, 'spin': -330.}), (25,'o',{**F(H(.85,.27,.7,g=1), root=(.04,-.18,0), chest=-8, head=(10,0,0)), 'spin': -360.}), (39,'s',{'spin': -360.})])
    A('forward_smash', [(0,'l',{}), (9,'o',F(R(-.52,1.50,1.0,p=(-.5,.4,1)), L(.95,.80,.60), F2(-.62,.16,.46), hips=(26,-20,0), chest=(8,-40,-8), root=(-.16,.04,0), head=(-14,46,0), jaw=2)), (10,'l',F(R(-.54,1.52,1.0,p=(-.5,.4,1)), L(.95,.80,.60), F2(-.62,.16,.46), hips=(26,-20,0), chest=(8,-41,-8), root=(-.17,.04,0), head=(-14,46,0), jaw=2)), (12,'o',F(R(-.30,2.3,1.0), L(.75,.7,.70), F2(-.62,.16,.46), hips=(28,-14,0), chest=(10,-34,-8), root=(-.12,.08,0), head=(-14,36,0), jaw=-16)), (15,'I',F(R(1.78,1.0,.05), L(-.05,.95,1.0), F2(-.50,.16,.46), hips=(8,20,0), chest=(-8,44,6), root=(.40,-.02,0), head=(-2,-50,0), jaw=-24)), (18,'l',F(R(1.68,.80,-.25), L(-.05,.95,1.0), F2(-.50,.16,.46), hips=(6,22,0), chest=(-10,52,8), root=(.42,-.05,0), head=(0,-56,0), jaw=-20)), (27,'s',F(R(1.1,.6,.1), chest=(-6,24,3), root=(.20,-.04,0), head=(0,-20,0), jaw=-4)), (46,'s',{})])
    A('up_smash', [(0,'l',{}), (6,'o',F(H(.10,.60,1.40), F2(-.56,.16,.50), hips=6, chest=-12, root=(0,-.24,0), head=(8,0,0), jaw=0)), (7,'l',F(H(.08,.60,1.42), F2(-.56,.16,.50), hips=6, chest=-12, root=(0,-.25,0), head=(8,0,0), jaw=0)), (9,'i',F(H(.45,1.80,1.40), F2(-.58,.16,.46), hips=34, root=(-.02,.10,0), jaw=-8)), (11,'l',F(H(.42,2.94,.04), F2(-.60,.12,.40,-20), hips=48, chest=8, neck=2, head=(8,0,0), root=(.02,.30,0), jaw=-24)), (13,'l',F(H(.42,2.90,.16), F2(-.60,.12,.40,-20), hips=47, chest=8, neck=2, head=(8,0,0), root=(.02,.29,0), jaw=-22)), (17,'o',F(H(.44,2.80,.30), F2(-.60,.14,.44,-10), hips=44, chest=8, root=(.0,.24,0), jaw=-14)), (29,'s',F(H(.70,1.0,.9), hips=14)), (42,'s',{})])
    flare = lambda a, i, x: {**F(H(.42,.27,.44,g=1), F2(-1.30,.86,.72,-60), root=(.0,.02,0), hips=-52, spine=-4, chest=30, neck=20, head=(20,0,0), jaw=-20), 'turn': a}
    A('down_smash', [(0,'l',{}), (5,'o',F(H(.50,.27,.60,g=1), F2(-.40,.20,.36), root=(0,-.30,0), chest=-14, turn=40., jaw=2)), (6,'l',F(H(.50,.27,.60,g=1), F2(-.40,.20,.36), root=(0,-.31,0), chest=-14, turn=44., jaw=2)), (8,'i',flare(-60.,0,0)), (17,'l',flare(-660.,0,0)), (24,'o',{**F(H(.60,.27,.60,g=1), F2(-.56,.20,.44), root=(0,-.20,0), chest=-6), 'turn': -720.}), (45,'s',{'turn': -720.})])
    ball = F(AIR, H(1.12,.90,.90), F2(-.86,.40,.60,-20), hips=4, chest=-14, neck=-4, head=(-6,0,0), jaw=-24)
    A('neutral_air', [(0,'l',F(AIR)), (2,'o',F(AIR, H(.5,.8,.4), F2(-.2,.5,.3), chest=-24, jaw=0)), (4,'x',{**ball, 'spin': -40.}), (22,'l',{**ball, 'spin': -700.}), (28,'o',{**F(AIR), 'spin': -720.}), (40,'l',{**F(AIR), 'spin': -720.})])
    A('forward_air', [(0,'l',F(AIR)), (6,'o',F(AIR, R(-.35,2.0,.95,p=(-.5,.2,1)), L(1.0,.9,.5), F2(-.80,.10,.36,-45), hips=24, chest=(6,-34,0), head=(-10,30,0), jaw=0)), (9,'I',F(AIR, R(1.76,1.0,.10), L(.1,1.2,1.0), F2(-.30,.40,.36,0), hips=8, chest=(-8,36,0), head=(0,-34,0), root=(.10,.04,0), jaw=-22)), (12,'l',F(AIR, R(1.40,.40,-.20), L(.1,1.2,1.0), F2(-.30,.40,.36,0), hips=4, chest=(-14,46,0), head=(0,-40,0), root=(.10,.02,0), jaw=-18)), (20,'s',F(AIR, R(1.0,.5,.3), chest=(-6,18,0))), (36,'s',F(AIR))])
    # hand over hand up a tree that is not there
    def climb(i):
        a, b = (R, L) if i % 2 else (L, R); return F(AIR, a(.66,2.86,.36,p=(-.6,.2,1)), b(.62,1.30,.50), (FR if i % 2 else FL)(-.10,.60,.40,0), (FL if i % 2 else FR)(-.52,-.16,.36,-50), hips=46, chest=(6,(-1)**i*12.,0), neck=-10, head=(6,0,0), root=(.04,.16,0), jaw=-14)
    A('up_special', [(0,'l',{}), (4,'o',F(H(.60,.40,.70), F2(-.52,.16,.46), root=(0,-.26,0), chest=-8, jaw=2)), (7,'x',climb(1)), (13,'s',climb(0)), (19,'s',climb(1)), (25,'s',climb(0)), (31,'s',climb(1)), (39,'s',F(AIR, hips=14)), (48,'s',F(AIR, hips=0))])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/chimp/chimp.glb')
