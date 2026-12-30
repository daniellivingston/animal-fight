"""Kick Drum: frame data and performance. All percussion: the beak keeps time, the feet are the point."""
from rig import Rig
from common import *
LIMBS = {f'f{q}': dict(chain=[f'thigh{q}',f'shin{q}',f'hock{q}',f'foot{q}'], pole=(1,.3,.1), hock=True) for q in 'RL'}
BASE = dict(jaw=0.)
FR, FL, F2 = ends((-.12,.075,.20), 'f', .15); NECK = ('neck','neck2','head')
N = lambda a, b, h=0., body=0.: aim(NECK, (52.,81.,0.), (a,b,h), body)                 # neck: lower and upper half and the head, in degrees up from straight ahead
def P(body, a, b, h, *more, **k): return D(N(a,b,h,body), *more, **{'hips.0': float(body)}, **k)
def raw():
    return dict(
        jab=dict(display_name='Rimshot', total_frames=17, hitboxes=[hb(4,5,('head',(.30,-.02,0)),4.2,3.5,361,22.,48.,near=.55)]),
        forward_tilt=dict(display_name='Backbeat', total_frames=28, hitboxes=[hb(7,9,('footR',(.20,0,0)),5.2,10.,361,14.,98.,near=.5)]),
        up_tilt=dict(display_name='High Hat', total_frames=28, hitboxes=[hb(7,11,('head',(0,.25,0)),6.2,8.,88,35.,100.), hb(7,9,(8,9),5.,8.,88,35.,100.)]),
        down_tilt=dict(display_name='Floor Tom', total_frames=21, hitboxes=[hb(5,7,('footR',(.20,0,0)),4.8,6.5,70,40.,52.,near=.5)]),
        dash_attack=dict(display_name='Drum Roll', total_frames=38, motion_start=1, motion_end=16, motion_velocity=(2.3,0.), hitboxes=[hb(7,10,('footR',(.15,0,0)),6.,10.5,48,58.,70.,near=.45), hb(11,15,('footR',(.15,0,0)),5.,7.,56,50.,60.,near=.45)]),
        forward_smash=dict(display_name='Crash Cymbal', total_frames=50, charge_frame=10, hitboxes=[hb(16,18,('footR',(.20,0,0)),6.2,18.,361,30.,99.,near=.5)]),
        up_smash=dict(display_name='Crescendo', total_frames=46, charge_frame=7, hitboxes=[hb(11,14,(5,19),7.4,15.5,86,34.,97.), hb(11,12,(9,9),5.8,15.5,86,34.,97.)]),
        down_smash=dict(display_name='Double Bass', total_frames=46, charge_frame=5, hitboxes=[hb(8,10,('footR',(.18,0,0)),5.6,13.5,30,30.,94.,near=.5), hb(14,16,(-12,6),5.8,13.5,30,30.,94.,reverse=True), hb(14,16,(-6,6),5.4,13.5,30,30.,94.,reverse=True)]),
        neutral_air=dict(display_name='Paradiddle', total_frames=40, landing_lag=7, autocancel_before=4, autocancel_after=33, hitboxes=[hb(4,7,(1,8),9.2,8.5,361,20.,90.), hb(8,20,(1,8),8.,5.5,361,20.,85.)]),
        forward_air=dict(display_name='Downbeat', total_frames=37, landing_lag=10, autocancel_before=4, autocancel_after=31, hitboxes=[hb(9,12,('footR',(.18,0,0)),5.8,12.,361,20.,96.,near=.5)]),
        back_air=dict(display_name='Offbeat', total_frames=34, landing_lag=9, autocancel_before=4, autocancel_after=28, hitboxes=[hb(8,11,('footR',(.05,0,0)),5.6,12.,361,15.,98.,reverse=True,near=.5)]),
        up_air=dict(display_name='Upbeat', total_frames=33, landing_lag=7, autocancel_before=4, autocancel_after=27, hitboxes=[hb(6,9,('head',(.05,.25,0)),6.4,9.,84,30.,96.)]),
        down_air=dict(display_name='Bass Drop', total_frames=50, landing_lag=17, autocancel_before=4, motion_start=14, motion_end=30, motion_velocity=(1.1,-2.5), hitboxes=[hb(14,30,('footR',(.10,-.05,0)),6.2,12.5,60,40.,80.)]),
        up_special=dict(display_name='Winging It', total_frames=46, landing_lag=21, motion_start=5, motion_end=25, motion_velocity=(.55,2.05), motion_steer=.75, ends_in_helpless=True, ledge_grab_frame=11, reverse_frame=3, hitboxes=[hb(5,22,(7,11),7.4,8.5,66,55.,75.)]),
        # three beats, each louder than the last, for whoever can count
        neutral_special=dict(display_name='Low End Theory', total_frames=166, continues_on_landing=True, parts=[dict(last_frame=50, press_from=26, press_to=36, on_the_beat=True), dict(last_frame=100, press_from=76, press_to=86, on_the_beat=True), dict(last_frame=166)],
            hitboxes=[hb(f+a,f+a+2,(sg*x,2.5),5.2,d,78,b,g,away=True,group=i) for i, (f, d, b, g, xs) in enumerate(((12,5.,46.,22.,(7,14)), (62,7.,50.,36.,(7,14,21)), (112,12.,54.,74.,(7,14,21,28)))) for a, x in enumerate(xs) for sg in (1,-1)]),
        side_special=dict(display_name='Blast Beat', total_frames=52, continues_on_landing=True, motion_start=6, motion_end=27, motion_velocity=(1.7,0.), motion_end_speed=.4, one_motion_in_air=True, hitboxes=[h for i in range(5) for h in (hb(7+4*i,8+4*i,(12,9),5.2,1.8,14,0.,100.,set_knockback=56.,group=i), hb(7+4*i,8+4*i,(4,8),5.6,1.8,14,0.,100.,set_knockback=62.,group=i))]+[hb(27,29,(13,9),6.2,6.,42,60.,86.,group=5), hb(27,29,(5,8),5.6,6.,42,60.,86.,group=5)]),
        down_special=dict(display_name='More Cowbell', total_frames=112, continues_on_landing=True, parts=[dict(last_frame=32, press_from=8, press_to=15), dict(last_frame=64, press_from=40, press_to=47), dict(last_frame=112)],
            hitboxes=[hb(7,9,(11,11),5.6,4.5,82,0.,100.,set_knockback=36.,group=0), hb(7,9,(4,9),5.4,4.5,78,0.,100.,set_knockback=36.,group=0), hb(39,41,(11,11),5.6,4.5,82,0.,100.,set_knockback=36.,group=1), hb(39,41,(4,9),5.4,4.5,78,0.,100.,set_knockback=36.,group=1), hb(75,79,(6,17),6.6,8.5,87,44.,92.,group=2), hb(75,77,(9,10),6.,8.5,87,44.,92.,group=2)]),
        grab=dict(display_name='Hold That Note', total_frames=35, hitboxes=[grab(7,8,('head',(.30,-.02,0)),5.,near=.5)]),
        dash_grab=dict(display_name='Catch the Beat', total_frames=43, motion_start=1, motion_end=9, motion_velocity=(1.6,0.), hitboxes=[grab(9,11,('head',(.30,-.02,0)),4.8,near=.35)]),
        pummel=dict(display_name='Metronome', total_frames=6, hitboxes=[pummel(1,1.2,1.9)]),
        forward_throw=dict(display_name='Solo Act', total_frames=37, hitboxes=[throw(16,10.,42,60.,65.)]),
        back_throw=dict(display_name='Encore', total_frames=37, hitboxes=[throw(16,10.,45,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Kick It Up', total_frames=36, hitboxes=[throw(12,8.,88,70.,50.)]),
        down_throw=dict(display_name='Drop the Beat', total_frames=42, hitboxes=[throw(19,7.,72,62.,42.)]))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Rig('cassowary', LIMBS, BASE, (-.16,1.0,0)); r.mid = 9.; A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k)
    S0 = F2(-.12,.075,.21); AIR = P(4,60,84,-2, FR(-.02,.30,.18,k=-14), FL(-.34,.24,.18,k=-44)); SQ = P(-10,40,78,0, S0, root=(-.02,-.26,0))
    def walk(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)):
            x, y, g = cyc((t+ph) % 1, .58, .34, .26, .8); o[n] = (x, y, 0); o[n+'k'] = -40*(y/.26)-8*(x < 0)*g; o[n+'g'] = 1. if g else .4
        b = 4*C(2*t+.1); return D(P(-2,48+b,80-b,0), o, root=(0,-.05+.025*C(2*t),0), chest=(0,0,2*S(t)))                                                                                                              # the head stays level and lets the body catch up
    def run(t):
        o = {}
        for n, ph in (('fR',0.), ('fL',.5)):
            x, y, g = cyc((t+ph) % 1, .34, .66, .52, .8); o[n] = (x+.06, y, 0); o[n+'k'] = (-34*max(-x,0) if g else -70*np.sin(np.pi*((t+ph) % 1-.34)/.66)); o[n+'g'] = 1. if g else .2
        b = 5*C(2*t); return D(P(-16,26+b,50-b,0), o, root=(.02,-.05+.055*C(2*t+.25),0), jaw=-6.)
    tuck = P(-44,-60,-110,-120, F2(-.06,.62,.18,k=-6), root=(0,-.22,0)); hold = P(-4,36,62,4, S0, jaw=-14.)
    K = dict(idle_frames=88, idle=P(0,52,82,0,S0,root=(0,-.03,0)), walk=(27,walk), run=(19,run), brake=P(14,66,96,-4,F2(.12,.075,.24),root=(-.16,-.16,0)), squat=SQ, push=P(16,62,84,4,F2(-.30,-.20,.17,k=-62),root=(0,.10,0)), rise=P(12,60,84,4,FR(-.10,.12,.18,k=-30),FL(-.36,-.04,.18,k=-56),root=(0,.06,0)), peak=AIR, coil=P(-10,40,70,0,F2(-.02,.50,.18)), air=AIR,
        fall=P(-2,64,92,-8,FR(.02,.18,.20,k=-10),FL(-.30,.20,.20,k=-34)), helpless=P(-14,30,40,-20,F2(-.24,.14,.22,k=-40)), land=SQ, crouch=P(-14,2,32,0,S0,root=(-.02,-.42,0)), shield=P(-6,96,150,-34,S0,root=(-.04,-.16,0)), tuck=tuck, slip=P(0,84,110,-6,F2(-.14,.075,.14),root=(-.22,-.12,-.30),chest=(0,-14,14)), air_slip=P(-14,70,130,-20,F2(-.04,.46,.18),turn=-50.),
        hurt1=P(16,96,122,30,FR(-.04,.12,.20),FL(-.24,.075,.20),root=(-.20,.0,0),jaw=-20.), hurt2=P(-14,10,-20,-50,S0,root=(-.18,-.14,0),jaw=-14.), tumble=P(26,96,130,40,FR(.24,.52,.24,k=30),FL(-.10,.40,.24,k=10),jaw=-18.), lie=P(-24,-20,-2,10,F2(-.66,.10,.30,k=-60,g=.3),root=(.02,-.70,0),jaw=-6.,chest=(0,0,10)), rouse=P(-16,30,60,-6,S0,root=(-.02,-.40,0)), dizzy=P(4,60,70,-20,F2(-.12,.075,.26),root=(0,-.10,0),jaw=-8.),
        hang=P(24,54,20,-26,F2(-.10,-.52,.18,k=-60),root=(.10,-.42,0),jaw=4.), climb=P(-8,40,70,0,FR(.20,.46,.18),FL(-.20,.20,.18),root=(0,.0,0)), hold=hold, held=P(10,80,96,20,F2(-.12,.14,.20,k=-30),jaw=-16.))
    head = lambda f=1: {'neck.0': (4,f,0), 'neck2.0': (-4,f,.03), 'head.1': (10,f,.2)}
    W = dict(idle={'root.1': (.012,1,0), 'neck.0': (3,1,.05), 'neck2.0': (-3,1,.0), 'head.0': (0,1,0), 'neck2.1': (7,1,.2), 'head.1': (12,1,.28)}, fall={'fR.0': (.07,1,0), 'fL.0': (.07,1,.5), **head()}, helpless={'fR.0': (.10,2,0), 'fL.0': (.10,2,.5), 'head.2': (12,1,0), **head(2)}, crouch={'root.1': (.010,1,0), 'neck.1': (5,1,0)}, shield={'root.1': (.006,1,0)}, tumble={'fR.1': (.10,1,0), 'fL.1': (.10,1,.5), 'neck.0': (12,1,.2), 'neck2.0': (10,1,.3)}, dizzy={'neck.1': (16,1,0), 'neck.0': (9,1,.25), 'neck2.1': (18,1,.1), 'head.2': (16,1,.1), 'hips.2': (5,1,.1), 'root.0': (.05,1,0)}, hang={'fR.0': (.08,1,0), 'fL.0': (.08,1,.5)}, hold={'neck.0': (1.5,1,0), 'root.1': (.006,1,0)}, held={'fR.0': (.16,2,0), 'fL.0': (.16,2,.5), 'neck.1': (14,1,0), 'neck2.0': (8,2,.2)})
    states(r, K, W)
    A('jab', [(0,'l',{}), (2,'o',P(4,76,112,6,S0,jaw=-10.)), (4,'x',P(-10,18,6,-10,S0,root=(.10,-.06,0),jaw=2.)), (6,'l',P(-10,16,4,-10,S0,root=(.10,-.06,0),jaw=2.)), (17,'s',{})])
    A('forward_tilt', [(0,'l',{}), (4,'o',P(6,58,88,0,FR(.04,.62,.18,k=-6),FL(-.14,.075,.17),root=(-.10,.0,0))), (7,'x',P(18,74,100,-2,FR(.92,.96,.14,k=58),FL(-.16,.075,.16),root=(.02,.04,0),jaw=-14.)), (10,'l',P(18,74,100,-2,FR(.88,.86,.14,k=52),FL(-.16,.075,.16),root=(.03,.03,0),jaw=-12.)), (17,'s',P(6,60,88,0,FR(.20,.50,.18,k=0),FL(-.14,.075,.17))), (28,'s',{})])
    A('up_tilt', [(0,'l',{}), (4,'o',P(-14,2,16,-30,S0,root=(-.02,-.24,0))), (7,'x',P(16,80,92,46,F2(-.18,.075,.20),root=(.04,.06,0),jaw=-14.)), (11,'l',P(18,88,104,50,F2(-.18,.075,.20),root=(.03,.05,0),jaw=-10.)), (18,'s',P(4,62,88,10,S0)), (28,'s',{})])
    A('down_tilt', [(0,'l',{}), (3,'o',P(-6,46,78,0,FR(-.10,.34,.18,k=-10),FL(-.18,.075,.18),root=(-.04,-.26,0))), (5,'x',P(6,50,80,0,FR(.88,.16,.14,k=20),FL(-.26,.075,.18),root=(-.02,-.36,0),jaw=-10.)), (8,'l',P(6,50,80,0,FR(.84,.14,.12,k=18),FL(-.26,.075,.18),root=(-.02,-.36,0),jaw=-8.)), (21,'s',{})])
    fly = P(20,70,92,0,FR(.86,.72,.14,k=44),FL(-.30,.40,.18,k=-20),root=(-.02,.08,0),jaw=-16.)
    A('dash_attack', [(0,'l',P(-12,30,54,0,S0)), (4,'o',P(-4,44,74,0,FR(.10,.56,.18),FL(-.20,.075,.18),root=(-.04,-.12,0))), (7,'x',fly), (15,'l',D(fly,FR(.80,.60,.14,k=36))), (21,'i',P(-6,44,78,0,FR(.10,.075,.20),FL(-.34,.12,.20,k=-20),root=(.02,-.22,0))), (38,'s',{})])
    cock = P(-8,72,110,-6,FR(.02,.74,.17,k=-14),FL(-.18,.075,.15),root=(-.16,-.04,0)); slash = P(30,86,112,-4,FR(1.02,1.20,.12,k=66),FL(-.10,.075,.15),root=(.10,.06,0),jaw=-22.)
    A('forward_smash', [(0,'l',{}), (10,'o',cock), (11,'l',D(cock,root=(-.17,-.05,0))), (13,'o',D(cock,FR(-.04,.90,.17,k=-20),root=(-.18,.0,0),jaw=-10.)), (16,'I',slash), (19,'l',D(slash,FR(1.0,.80,.10,k=44),**{'hips.0': 18.})), (24,'o',P(4,60,90,0,FR(.62,.075,.14,k=10),FL(-.20,.075,.15),root=(.12,-.14,0),jaw=-6.)), (50,'s',{})])
    # flips clean over; the claws come round the top
    kick = lambda a, q=1.: P(24,80,104,6,FR(.52+.20*q,1.16,.15,k=66),FL(.30,1.02,.17,k=50),spin=a,root=(0,.10,0),jaw=-18.,all=(.0,.34*q,0))
    A('up_smash', [(0,'l',{}), (7,'o',P(-18,30,70,0,S0,root=(-.02,-.40,0))), (8,'l',P(-18,30,70,0,S0,root=(-.02,-.41,0))), (11,'i',kick(34.)), (14,'l',kick(112.)), (22,'l',kick(270.,.9)), (28,'s',P(-10,40,78,0,F2(-.10,.16,.20),spin=360.,all=(0,.04,0))), (31,'i',D(SQ,spin=360.)), (46,'s',{'spin': 360.})])
    A('down_smash', [(0,'l',{}), (5,'o',P(-4,50,84,0,FR(.0,.60,.18,k=-6),FL(-.16,.075,.17),root=(-.08,-.10,0))), (6,'l',P(-4,50,84,0,FR(.0,.62,.18,k=-6),FL(-.16,.075,.17),root=(-.08,-.11,0))), (8,'x',P(10,64,90,0,FR(.92,.30,.13,k=30),FL(-.22,.075,.17),root=(-.02,-.14,0),jaw=-16.)), (10,'l',P(8,64,90,0,FR(.86,.24,.13,k=26),FL(-.22,.075,.17),root=(-.02,-.14,0),jaw=-12.)), (12,'s',P(-18,20,40,0,FR(-.10,.50,.17,k=-20),FL(-.02,.075,.17),root=(.06,-.08,0))), (14,'x',P(-40,0,20,0,FR(-1.28,.66,.14,k=-96),FL(.02,.075,.17),root=(.12,-.02,0),jaw=-16.)), (17,'l',P(-38,0,20,0,FR(-1.24,.60,.14,k=-92),FL(.02,.075,.17),root=(.12,-.02,0),jaw=-12.)), (27,'s',P(-12,40,74,0,FR(-.30,.24,.18,k=-30),FL(-.10,.075,.18),root=(.04,-.08,0))), (46,'s',{})])
    wind = lambda a: P(2,40,40,0,FR(.62,.62,.16,k=36),FL(-.70,.50,.16,k=-70),turn=a,jaw=-14.)
    A('neutral_air', [(0,'l',AIR), (2,'o',P(-10,40,70,0,F2(-.08,.46,.17),turn=40.)), (4,'x',wind(-40.)), (20,'l',wind(-680.)), (27,'o',D(AIR,turn=-720.)), (40,'l',D(AIR,turn=-720.))])
    A('forward_air', [(0,'l',AIR), (6,'o',P(16,70,100,0,FR(.10,.90,.17,k=0),FL(-.30,.34,.18,k=-30),root=(-.04,.04,0))), (9,'x',P(16,72,98,0,FR(.94,.96,.13,k=58),FL(-.40,.24,.18,k=-50),root=(.04,.06,0),jaw=-18.)), (13,'l',P(-4,54,84,0,FR(.84,.34,.13,k=20),FL(-.40,.24,.18,k=-50),root=(.06,.02,0),jaw=-14.)), (22,'s',AIR), (37,'s',AIR)])
    A('back_air', [(0,'l',AIR), (5,'o',P(-8,50,80,0,FR(-.02,.56,.17),FL(-.20,.30,.18,k=-20))), (8,'x',P(-34,6,26,0,FR(-1.26,.80,.14,k=-98,g=.75,r=-60),FL(-.10,.36,.18,k=-10),root=(.06,.06,0),jaw=-18.)), (12,'l',P(-32,8,28,0,FR(-1.22,.74,.14,k=-94,g=.75,r=-60),FL(-.10,.36,.18,k=-10),root=(.06,.06,0),jaw=-14.)), (21,'s',AIR), (34,'s',AIR)])
    A('up_air', [(0,'l',AIR), (4,'o',P(-12,20,40,-20,F2(-.10,.46,.18))), (6,'x',P(34,86,96,40,FR(-.20,-.04,.18,k=-50),FL(-.40,.02,.18,k=-60),root=(.02,.14,0),jaw=-20.)), (10,'l',P(36,96,112,46,FR(-.20,-.04,.18,k=-50),FL(-.40,.02,.18,k=-60),root=(.02,.14,0),jaw=-14.)), (19,'s',AIR), (33,'s',AIR)])
    dive = P(22,76,104,-20,FR(.44,-.06,.13,k=20),FL(-.02,.42,.18,k=-10),root=(-.06,.10,0),jaw=-18.)
    A('down_air', [(0,'l',AIR), (10,'o',P(8,70,110,0,FR(.10,.84,.17),FL(-.10,.66,.18),root=(0,.18,0))), (13,'l',P(8,70,110,0,FR(.10,.90,.17),FL(-.10,.70,.18),root=(0,.20,0),jaw=-8.)), (14,'x',dive), (31,'l',dive), (50,'s',AIR)])
    def flap(t): q = np.sin(np.pi*2*t*2); return P(26,72,84,10,FR(.10+.46*q,.34+.14*q,.18,k=-24+50*q),FL(.10-.46*q,.34-.14*q,.18,k=-24-50*q),root=(0,.08,0),jaw=-14.,chest=(0,0,8*q))
    A('up_special', [(0,'l',{}), (4,'o',P(-14,34,70,0,S0,root=(-.02,-.36,0)))]+[(5+2*i,'l',flap((i % 8)/8)) for i in range(11)]+[(34,'s',AIR), (46,'s',K['helpless'])])
    A('grab', [(0,'l',{}), (4,'o',P(4,84,118,4,S0,root=(-.06,-.02,0),jaw=-10.)), (7,'x',P(-14,10,-2,-6,FR(.10,.075,.20),FL(-.26,.075,.20),root=(.16,-.10,0),jaw=-32.)), (9,'l',P(-14,10,-2,-6,FR(.10,.075,.20),FL(-.26,.075,.20),root=(.16,-.10,0),jaw=-2.)), (19,'s',P(-4,36,60,0,S0,root=(.06,-.05,0))), (35,'s',{})])
    A('dash_grab', [(0,'l',P(-12,30,54,0,S0)), (6,'o',P(-6,60,90,0,FR(.16,.20,.20),FL(-.30,.075,.20),root=(-.04,-.10,0),jaw=-10.)), (9,'x',P(-20,6,-6,-8,FR(.28,.075,.20),FL(-.52,.12,.20,k=-40,g=.6),root=(.18,-.18,0),jaw=-32.)), (12,'l',P(-20,6,-6,-8,FR(.28,.075,.20),FL(-.52,.12,.20,k=-40,g=.6),root=(.18,-.18,0),jaw=-2.)), (25,'s',P(-6,34,60,0,S0,root=(.06,-.08,0))), (43,'s',{})])
    A('pummel', [(0,'l',hold), (1,'x',P(-10,20,30,-14,S0,root=(.05,-.04,0),jaw=-2.)), (6,'s',hold)])
    A('forward_throw', [(0,'l',hold), (7,'s',P(4,60,80,0,FR(.10,.66,.18),FL(-.14,.075,.17),root=(-.08,.0,0),jaw=-10.)), (13,'o',P(0,66,100,0,FR(.02,.80,.17,k=-10),FL(-.16,.075,.16),root=(-.14,.0,0))), (16,'I',P(24,80,108,0,FR(1.0,1.02,.12,k=60),FL(-.12,.075,.15),root=(.08,.05,0),jaw=-20.)), (21,'l',P(22,78,106,0,FR(.96,.92,.12,k=54),FL(-.12,.075,.15),root=(.08,.04,0),jaw=-16.)), (37,'s',{})])
    A('back_throw', [(0,'l',hold), (6,'o',P(-8,20,40,0,S0,root=(.04,-.12,0),jaw=0.)), (11,'i',P(20,96,120,40,F2(-.14,.075,.22),root=(-.02,.06,0),jaw=0.)), (16,'l',P(30,128,176,120,F2(-.14,.075,.22),root=(-.04,.05,0),jaw=-30.)), (22,'o',P(24,112,150,90,F2(-.14,.075,.22),root=(-.04,.03,0),jaw=-20.)), (37,'s',{})])
    A('up_throw', [(0,'l',hold), (7,'o',P(-16,10,30,-20,S0,root=(-.02,-.30,0),jaw=0.)), (12,'I',P(24,84,94,60,F2(-.18,.075,.20),root=(.02,.08,0),jaw=-26.)), (18,'l',P(22,84,96,56,F2(-.18,.075,.20),root=(.02,.07,0),jaw=-20.)), (36,'s',{})])
    A('down_throw', [(0,'l',hold), (9,'o',P(8,60,86,-10,FR(.24,.90,.18,k=6),FL(-.16,.075,.16),root=(-.02,.05,0),jaw=-8.)), (12,'l',P(8,60,86,-10,FR(.24,.94,.18,k=6),FL(-.16,.075,.16),root=(-.02,.06,0),jaw=-8.)), (19,'I',P(-10,40,56,-20,FR(.44,.10,.18,k=6),FL(-.24,.075,.16),root=(.08,-.22,0),jaw=-20.)), (25,'l',P(-10,40,56,-20,FR(.44,.075,.18,k=6),FL(-.24,.075,.16),root=(.08,-.24,0),jaw=-14.)), (42,'s',{})])
    # --- specials
    def boom(f, w, end, last):                                                                               # head to the ground, throat full, and out it comes. w: how loud
        full = P(-10-6*w,-8-10*w,-40,-62,F2(-.12,.075,.24),root=(-.02,-.16-.08*w,0),jaw=0.); out = P(-14-6*w,-20-8*w,-26,-40,F2(-.12,.075,.26),root=(.04+.02*w,-.24-.08*w,0),jaw=-22-6*w); up = P(6,66,96,-8,S0,root=(-.04,-.02,0),jaw=-6.)
        return [(f-5,'o',full), (f,'x',out), (f+5,'l',D(out, root=(.04,-.22-.08*w,0), jaw=-18.)), (f+14,'s',P(-8,20,30,-30,S0,root=(0,-.14,0),jaw=-4.))]+([(f+24,'o',up), (f+27,'s',P(-2,48,76,-4,S0,root=(0,-.08,0)))] if not last else [(f+30,'s',P(0,52,84,0,S0,root=(0,-.05,0)))])+[(end,'s',{})]
    nod = P(4,60,92,-10,S0,root=(-.02,-.04,0),jaw=-6.)
    A('neutral_special', [(0,'l',{}), *boom(12,0.,50,False), (51,'l',nod), *boom(62,1.,100,False), (101,'l',nod), *boom(112,2.2,166,True)])
    lk = P(30,64,86,-4,FR(.98,.86,.15,k=52),FL(.10,.60,.17,k=0),root=(-.06,.18,0),jaw=-14.); rk = P(30,68,90,-4,FL(.98,.80,.15,k=48),FR(.10,.64,.17,k=0),root=(-.06,.20,0),jaw=-10.)
    A('side_special', [(0,'l',P(-12,30,54,0,S0)), (4,'o',P(-12,36,66,0,FR(.16,.52,.18),FL(-.24,.075,.18),root=(-.08,-.20,0)))]+[(7+4*i,'x',lk if i % 2 == 0 else rk) for i in range(5)]+[(25,'o',P(36,76,104,0,F2(.20,.78,.17,k=10),root=(-.10,.20,0),jaw=-4.)), (27,'x',P(34,70,92,0,FR(1.04,.92,.13,k=56),FL(1.0,.74,.13,k=48),root=(-.04,.20,0),jaw=-24.)), (31,'l',P(28,66,88,0,FR(1.0,.80,.13,k=48),FL(.96,.62,.13,k=40),root=(-.04,.16,0),jaw=-16.)), (38,'i',P(-6,44,78,0,FR(.10,.075,.20),FL(-.30,.075,.20),root=(.02,-.22,0))), (52,'s',{})])
    draw = P(8,86,120,10,FR(-.06,.075,.20),FL(-.22,.075,.20),root=(-.12,.0,0),jaw=0.); bonk = P(-16,22,8,-58,FR(.08,.075,.20),FL(-.34,.075,.20),root=(.18,-.10,0),jaw=2.); bash = P(18,82,92,34,F2(-.16,.075,.20),root=(.10,.10,0),jaw=-12.); wound = P(-18,-4,-6,-52,S0,root=(.02,-.34,0),jaw=0.)
    A('down_special', [(0,'l',{}), (4,'o',draw), (7,'x',bonk), (10,'l',D(bonk, root=(.17,-.11,0))), (15,'s',P(0,64,92,0,S0,root=(-.02,-.02,0))), (32,'s',{}), (33,'l',P(0,64,92,0,S0,root=(-.02,-.02,0))), (36,'o',draw), (39,'x',bonk), (42,'l',D(bonk, root=(.17,-.11,0))), (47,'s',P(-8,30,50,-20,S0,root=(.02,-.10,0))), (64,'s',{}), (65,'l',P(-8,30,50,-20,S0,root=(.02,-.10,0))), (71,'o',wound), (75,'x',bash), (80,'l',D(bash, root=(.10,.12,0))), (92,'s',P(4,62,88,10,S0)), (112,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/cassowary/cassowary.glb')
