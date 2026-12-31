"""What an animal does with nobody to fight. Clips that are added to every fighter's own when it's written (Rig.glb):
fidget: what it does when it's bored; flourish: how it enters, wins, and answers when it's picked on the select screen;
dance: how it celebrates on the results screen (dances.py). Changed one? clips.py puts it into the game's models."""
import numpy as np
S, C = lambda t: float(np.sin(2*np.pi*t)), lambda t: float(np.cos(2*np.pi*t))
D = lambda *a, **k: {q: v for d in (*a, k) for q, v in d.items()}
def shake(f0, step, n, *poses): return [(f0+step*i, 'o' if i % 2 else 's', poses[i % len(poses)]) for i in range(n)]          # to and fro
def lent(r, *p, **k): return {**r.fit(D(*p)), **r.norm(k)}                                                                  # a tiger's (or gorilla's) pose on another body, then its own angles

def tiger(r):
    from tiger_moves import H, F2, R, L, REAR
    long = D(H(1.06,.23,.28,g=1), F2(-.80,.10,.26,g=1), root=(-.12,-.13,0), hips=-15, spine=-9, chest=4, neck=16, head=(14,0,0), tail1=(-34,0,0), tail2=(-10,0,0))
    roar = D(REAR, R(.72,1.16,.34), L(.66,1.02,.36), jaw=-22, head=(-8,0,0))
    return dict(
        fidget=(118, [(0,'l',{}), (22,'s',D(long, jaw=8)), (40,'s',D(long, jaw=-24, head=(22,0,0))), (58,'l',D(long, jaw=-26, head=(24,4,0))), (68,'s',D(long, jaw=6)), (84,'s',D(root=(.04,.0,0), chest=4, jaw=10)), *shake(90,4,5, D(head=(0,14,12)), D(head=(0,-14,-12))), (118,'s',{})]),
        flourish=(72, [(0,'l',{}), (9,'o',D(H(.56,.23,.32,g=1), F2(-.76,.10,.28,g=1), root=(-.06,-.26,0), neck=8, tail1=(20,0,0))), (19,'x',roar), *shake(24,3,8, D(roar, head=(-12,8,0)), D(roar, head=(-4,-8,0))), (54,'i',D(H(.66,.23,.32,g=1), root=(.02,-.20,0), hips=-3, neck=8, jaw=0)), (72,'s',{})]))
def puma(r):
    from tiger_moves import H, F2, R, L
    F = lambda *p, **k: lent(r, *p, **k); lick = lambda a, j: F(R(.86,.66,.08), hips=4, chest=2, neck=-8+a, head=(-20+a,14,8), jaw=j, root=(-.03,0,0))
    arch = F(H(.42,.23,.26,g=1), F2(-.52,.10,.24,g=1), root=(0,.16,0), hips=16, spine=-20, chest=-16, neck=2, head=(-6,0,0), jaw=-8, tail1=(-58,0,0), tail2=(-10,0,0))
    leap = F(H(.96,.62,.24), F2(-1.06,.30,.22,k=-60), root=(0,.0,0), all=(0,.50,0), hips=16, chest=2, neck=-8, jaw=-10, tail1=(-20,0,0))
    return dict(
        fidget=(120, [(0,'l',{}), (16,'s',lick(0,2)), *shake(24,8,8, lick(6,-10), lick(-4,4)), (92,'s',F(R(.70,.40,.24), neck=2)), (120,'s',{})]),
        flourish=(70, [(0,'l',{}), (10,'o',F(H(.56,.23,.32,g=1), F2(-.74,.10,.28,g=1), root=(-.04,-.26,0), neck=8)), (19,'o',leap), (28,'i',F(H(.70,.23,.32,g=1), F2(-.70,.10,.28,g=1), root=(.0,-.24,0), neck=6, jaw=2)), (38,'x',arch), (56,'l',D(arch, {'head.1': 12.})), (70,'s',{})]))
def rhino(r):
    from tiger_moves import H, F2, R, L
    F = lambda *p, **k: lent(r, *p, **k); down = dict(root=(-.04,-.10,0), hips=-3, neck=-12, head=(-14,0,0))
    paw = lambda x, y: F(R(x,y,.28), down)
    toss = lambda a, y: F(H(.60,.23,.32,g=1), root=(.03,.05,0), hips=5, neck=14, head=(a,y,0), jaw=-12, tail1=(-50,0,0))
    return dict(
        fidget=(120, [(0,'l',{}), (16,'s',F(down)), *[k for i in range(3) for k in ((24+18*i,'s',paw(.80,.42)), (30+18*i,'x',paw(.62,.24)), (38+18*i,'o',paw(.24,.30)))], (90,'s',F(down, jaw=-6.)), *shake(94,4,4, F(down, jaw=-8.), F(down, jaw=2.)), (120,'s',{})]),
        flourish=(74, [(0,'l',{}), (9,'o',F(down)), (17,'x',toss(26,0)), (26,'s',F(down)), (33,'x',toss(20,-20)), (41,'s',F(down)), (48,'x',toss(30,18)), (58,'s',toss(20,6)), (74,'s',{})]))
def croc(r):
    from tiger_moves import H, F2
    gape = lambda j, h=0: lent(r, H(.52,.24,.34,g=1), root=(-.02,.03,0), chest=6., neck=9.+h, head=(8,0,0), jaw=j)
    snap = lambda y: [gape(-26., 4), gape(14.)]
    return dict(
        fidget=(140, [(0,'l',{}), (34,'s',gape(-30.,2)), (92,'l',gape(-32.,4)), (97,'i',gape(12.,-6)), (104,'o',gape(4.,-2)), (110,'s',gape(11.)), (140,'s',{})]),
        flourish=(70, [(0,'l',{}), *[k for i, y in enumerate((-16,14,0)) for k in ((9+14*i,'o',D(gape(-30.,5), {'chest.1': float(y), 'neck.1': float(y)})), (13+14*i,'i',D(gape(14.,-5), {'chest.1': float(y), 'neck.1': float(y)})))], (52,'o',D(gape(-34.,12), {'root.1': .08})), (60,'l',D(gape(-34.,12), {'root.1': .08})), (70,'s',{})]))
def wolverine(r):
    from tiger_moves import H, F2, R, L, REAR
    F = lambda *p, **k: lent(r, *p, **k); low = dict(root=(.02,-.16,0), hips=6, chest=-4, neck=-4)
    dig = lambda a: F(R(.92 if a else .46,.40 if a else .23,.20), L(.46 if a else .92,.23 if a else .40,.20), low, head=(-14,0,0), jaw=2.)
    mad = lambda y: F(H(.70,.23,.40,g=1), F2(-.70,.10,.34,g=1), root=(0,-.12,.05*y), hips=(0,0,6*y), chest=(4,0,-8*y), neck=6, head=(4,-14*y,10*y), jaw=-24.)
    up = F(REAR, H(.62,1.16,.50), jaw=-26.)
    return dict(
        fidget=(112, [(0,'l',{}), (10,'s',F(low)), *shake(14,5,13, dig(1), dig(0)), (84,'s',F(root=(0,.02,0), neck=8, head=(8,0,0))), *shake(88,4,3, F(head=(8,18,0)), F(head=(8,-18,0))), (112,'s',{})]),
        flourish=(72, [(0,'l',{}), (6,'o',F(low)), *shake(11,5,6, mad(1), mad(-1)), (43,'s',F(low)), (50,'o',up), (61,'l',up), (72,'s',{})]))
def grizzly(r):
    from tiger_moves import H, F2, R, L, REAR
    F = lambda *p, **k: lent(r, *p, **k); stand = lambda y, h: F(REAR, H(.58,.96,.34), jaw=2., hips=(54,0,5*y), root=(-.04,.10+h,0), chest=(2,0,-6*y), head=(-20,0,6*y))
    big = lambda a: F(REAR, R(.52,1.52+.10*a,.62), L(.52,1.52-.10*a,.62), jaw=-24., hips=(58,0,4*a), root=(-.04,.14,0), head=(-10,0,-6*a))
    return dict(
        fidget=(130, [(0,'l',{}), (18,'s',stand(0,0)), *shake(28,9,8, stand(1,-.06), stand(-1,.04)), (106,'s',stand(0,0)), (130,'s',{})]),
        flourish=(76, [(0,'l',{}), (8,'o',F(root=(0,-.14,0), neck=8)), (20,'x',big(0)), *shake(27,7,4, big(1), big(-1)), (62,'i',F(H(.70,.23,.36,g=1), root=(.02,-.16,0), hips=-2, neck=8, jaw=2.)), (76,'s',{})]))
def sammy(r):
    from tiger_moves import H, F2, R, L, REAR
    F = lambda *p, **k: lent(r, *p, **k); wag = lambda i, a=1.: {'tail1.1': a*26.*(-1 if i % 2 else 1), 'tail2.1': a*30.*(-1 if i % 2 else 1), 'hips.1': a*4.*(1 if i % 2 else -1)}
    tilt = lambda s, i: D(F(H(.50,.23,.30,g=1), chest=2., neck=4., head=(4,-16,34*s), jaw=6.), wag(i, .5))
    bow = lambda i: D(F(H(.84,.23,.32,g=1), F2(-.70,.10,.28,g=1), root=(-.05,-.09,0), hips=-18, spine=-6, chest=6., neck=18., head=(12,0,6*(1 if i % 2 else -1)), jaw=-12.), wag(i))
    hop = lambda i: D(F(H(.70,.52,.26), F2(-.84,.40,.24,k=-30), all=(0,.40,0), hips=8, neck=4., head=(6,0,0), jaw=-16.), wag(i))
    return dict(
        fidget=(120, [(0,'l',{}), (12,'o',tilt(1,0)), (30,'l',tilt(1,1)), (40,'o',tilt(-1,0)), (58,'l',tilt(-1,1)), (68,'o',tilt(1,0)), (84,'l',tilt(1,1)), (92,'o',D(F(H(.58,.23,.30,g=1), root=(0,.04,0), neck=8., head=(10,0,0), jaw=-16.), wag(0))), (97,'s',D(F(neck=2., jaw=8.), wag(1))), (120,'s',{})]),
        flourish=(74, [(0,'l',{}), *[(8+5*i, 'o' if i == 0 else 's', bow(i)) for i in range(6)], (42,'o',hop(0)), (51,'i',D(F(H(.56,.23,.32,g=1), root=(0,-.14,0), neck=6., jaw=0.), wag(1))), (56,'s',D(F(jaw=-6.), wag(0))), (61,'s',D(F(jaw=-6.), wag(1))), (66,'s',D(F(jaw=0.), wag(0))), (74,'s',{})]))
def gorilla(r):
    from gorilla_moves import R, L, H, F2, UP
    scratch = lambda y: D(R(.50,1.92+y,.16,p=(-.2,-.6,1)), L(.72,.27,.66), hips=6, chest=4, neck=2, head=(2,14,-12), root=(-.04,.04,0), jaw=6)
    beat = lambda right: D(UP, R(*((.10,1.80,.18) if right else (.52,2.02,.66)), p=(-.1,-.5,1)), L(*((.52,2.02,.66) if right else (.10,1.80,.18)), p=(-.1,-.5,1)), F2(-.62,.16,.50), hips=(46,0,0), chest=(8,6 if right else -6,0), neck=-14, head=(-28,0,0), root=(-.10,.20,0), jaw=-14)
    wide = D(UP, H(.10,2.25,1.15,p=(-.1,-.5,1)), F2(-.62,.16,.50), hips=(50,0,0), chest=10, neck=-10, head=(-22,0,0), root=(-.08,.24,0), jaw=-18)
    return dict(
        fidget=(118, [(0,'l',{}), (16,'s',scratch(0)), *shake(22,6,9, scratch(.09), scratch(-.05)), (82,'s',D(chest=4, head=(0,-26,0))), (98,'s',D(chest=4, head=(0,-26,0), jaw=4)), (118,'s',{})]),
        flourish=(74, [(0,'l',{}), (9,'o',D(root=(0,-.10,0), chest=-6)), (17,'x',beat(1)), *shake(22,4,8, beat(0), beat(1)), (54,'o',wide), (63,'l',wide), (74,'s',{})]))
def chimp(r):
    from gorilla_moves import R, L, H, F2, UP
    F = lambda *p, **k: lent(r, *p, **k)
    pit = lambda y: F(UP, R(-.10,1.56+y,.34,p=(-.1,-.5,1)), L(.30,2.30,.60,p=(-.1,-.5,1)), F2(-.62,.16,.50), hips=(42,0,0), chest=(4,8,8), neck=-16., head=(-20,16,14), jaw=-10.)
    clap = lambda z, h: F(UP, H(.46,2.36,z,p=(-.1,-.5,1)), F2(-.62,.16 if not h else .30,.50), hips=(48,0,0), chest=(6,0,0), neck=-12., head=(-20,0,10 if h else -10), jaw=-18., all=(0,h,0))
    return dict(
        fidget=(112, [(0,'l',{}), (14,'s',pit(0)), *shake(20,5,11, pit(.10), pit(-.04)), (90,'s',F(chest=4, neck=0., head=(0,-20,-12), jaw=-8.)), (112,'s',{})]),
        flourish=(74, [(0,'l',{}), (9,'o',F(root=(0,-.12,0), chest=-6)), *[k for i in range(3) for k in ((17+15*i,'o',clap(.70,.34)), (24+15*i,'i',clap(.08,0.)))], (60,'l',clap(.12,0.)), (74,'s',{})]))
def kangaroo(r):
    from kangaroo_moves import R, L, H, F2, TAIL
    feet = F2(-.34,.15,.33); rub = lambda y: D(feet, R(.26,1.10+y,.16,p=(.2,-1,.8)), L(.40,1.30,.36), hips=4., chest=-2., neck=-6., head=(-12,0,6), root=(-.02,-.04,0))
    guard = D(feet, R(.42,1.80,.16), L(.52,1.72,.18), root=(.0,-.10,0), hips=-6., chest=-6.); one = lambda right: D(guard, R(1.24,1.70,.08) if right else R(.36,1.74,.20), L(1.24,1.70,.08) if not right else L(.36,1.74,.20), chest=(-6,-20 if right else 20,0), root=(.06,-.08,0), head=(0,10 if right else -10,0))
    champ = D(feet, H(.30,2.42,.50,p=(-.4,-.6,1)), hips=8., chest=6., neck=4., head=(6,0,0), root=(-.02,.06,0), jaw=-10., **TAIL(-12,-6,0,0))
    return dict(
        fidget=(112, [(0,'l',{}), (14,'s',rub(0)), *shake(20,6,10, rub(.12), rub(-.08)), (92,'s',D(feet, chest=2., head=(2,-20,0))), (112,'s',{})]),
        flourish=(74, [(0,'l',{}), (6,'o',guard), (12,'x',one(1)), (18,'x',one(0)), (24,'x',one(1)), (30,'s',D(guard, root=(-.02,-.24,0))), (39,'o',D(champ, all=(0,.42,0))), (49,'i',D(champ, root=(-.02,-.08,0))), (55,'o',champ), (64,'l',champ), (74,'s',{})]))
def cassowary(r):
    from cassowary_moves import P, FR, FL, F2
    S0 = F2(-.12,.075,.21); preen = lambda a, y: P(8,96,176+a,214+a, S0, **{'neck.1': 34., 'neck2.1': 30.+y, 'head.1': 20.}, root=(-.02,-.02,0))
    stomp = lambda right, up: P(4,58,82,-8, FR(.16,.46 if up else .075,.20) if right else FR(-.10,.075,.21,k=0.,g=1.), FL(.16,.46 if up else .075,.20) if not right else FL(-.10,.075,.21,k=0.,g=1.), root=(0,.02 if up else -.08,0), jaw=-6.)
    kick = P(26,82,96,6, FR(.72,1.04,.12,k=60), FL(-.12,.075,.17,k=0.,g=1.), root=(-.04,-.02,0), jaw=-24.)
    return dict(
        fidget=(118, [(0,'l',{}), (22,'s',preen(0,0)), *shake(28,6,9, preen(8,6), preen(-6,-4)), (86,'s',P(0,52,82,0,S0,**{'head.2': 16., 'head.1': -20.})), (98,'l',P(0,52,82,0,S0,**{'head.2': 16., 'head.1': -20.})), (118,'s',{})]),
        flourish=(74, [(0,'l',{}), *[k for i in range(4) for k in ((6+9*i,'o',stomp(i % 2 == 0, True)), (11+9*i,'i',stomp(i % 2 == 0, False)))], (47,'x',kick), (58,'l',kick), (74,'s',{})]))
def eagle(r):
    from eagle_moves import S0, W2, WR, WL
    ruffle = lambda a: D(S0, W2(.34,6*a,8,0,8), root=(0,-.17,0), hips=(4,0,5*a), chest=(2,0,-6*a), neck=(-6,0,0), head=(-6,22*a,12*a))
    preen = lambda y: D(S0, WR(.42,14,10,0,6), WL(0), root=(0,-.18,0), chest=(-4,16,0), neck=(-20,44,0), head=(-30+y,40,20))
    grand = lambda a: D(S0, W2(1,34+a,-8,-6,22), root=(0,-.06,0), hips=16., chest=6., neck=8., head=(16,0,0), jaw=-26., tail1=-14.)
    return dict(
        fidget=(122, [(0,'l',{}), (20,'s',preen(0)), *shake(26,6,6, preen(12), preen(-6)), (72,'s',D(S0, W2(.1))), *shake(76,4,7, ruffle(1), ruffle(-1)), (122,'s',{})]),
        flourish=(74, [(0,'l',{}), (9,'o',D(S0, W2(.18,6,14), root=(-.02,-.36,0), hips=-14., neck=6., head=6.)), (18,'x',grand(0)), *shake(25,6,6, grand(-20), grand(14)), (62,'s',grand(-6)), (74,'s',{})]))
def cobra(r):
    from cobra_moves import P, T, wave, COIL
    look = lambda y, ph: D(P(56,100,112,86,62,-4, yaw=(0,.4*y,.7*y,y,y,.6*y)), T(wave(ph)))
    tall = lambda s, ph, j=-10.: D(P(74,94,98,92,78,4, yaw=(0,6*s,10*s,-4-6*s,-16-8*s,-6)), T(wave(ph)), root=(0,.06,0), jaw=j)
    bite = D(P(30,40,34,24,14,4, yaw=(0,0,0,-6,-10,-4)), T(wave(.2)), root=(.06,0,0), jaw=-34.); cock = D(P(66,124,146,112,44,-8), T(wave(.1)), jaw=-8.)
    return dict(
        fidget=(130, [(0,'l',{}), (26,'s',look(-46,.1)), (50,'l',look(-50,.2)), (78,'s',look(30,.1)), (100,'l',look(34,.05)), (130,'s',{})]),
        flourish=(74, [(0,'l',{}), (11,'s',cock), (16,'x',bite), (20,'l',bite), (31,'s',tall(1,.1)), (41,'s',tall(-1,.2)), (51,'s',tall(1,.1,-24.)), (60,'l',tall(.6,.05,-24.)), (74,'s',{})]))
def toast(r):
    from toast_moves import P
    yawn = lambda j, a=0.: P(-10.+a, 0., h=.03, x=-.02, lv=1.6, jaw=j)
    flip = lambda a, y: D(P(-8., h=.02), spin=a, all=(0,y,0))
    return dict(
        fidget=(126, [(0,'l',{}), (24,'s',P(0., 26., h=.02)), (48,'s',P(0., -26., h=.02)), (68,'s',P(0., 0., h=.02)), (84,'s',yawn(-20.)), (98,'l',yawn(-24.,-2.)), (106,'s',yawn(4.)), (126,'s',{})]),
        flourish=(70, [(0,'l',{}), (9,'o',P(-6., h=-.19)), (15,'l',flip(-60.,.55)), (23,'l',flip(-210.,.95)), (31,'l',flip(-345.,.50)), (36,'i',D(P(0., h=-.19), spin=-360.)), (43,'o',D(P(4., 10., h=.10), spin=-360.)), (52,'s',D(P(0., -8., h=.02), spin=-360.)), (70,'s',dict(spin=-360.))]))
def gnocci(r):
    from gnocci_moves import R, L, F2, BACK, TAIL
    PL = F2(-.01,.085,.19)
    sip = lambda w: D(R(.36-.02*w,.76+.32*w,.24-.13*w,p=(-.4,-1,.7+.5*w)), {'cup.0': 34.*w, 'cup.1': -10.*w, 'head.0': 3+12.*w, 'neck.0': 5.*w})
    swirl = lambda a: D(PL, BACK, R(.46+.05*C(a),.84+.02*S(a),.20+.07*S(a)), {'cup.0': 10*C(a), 'cup.2': 10*S(a)}, head=(-10,-8,6), neck=-4.)
    cheers = D(PL, BACK, R(.50,1.36,.24,p=(-.4,-1,.8)), hips=4., chest=(4,8,0), head=(10,-6,-8), root=(0,.02,0), **TAIL(-10,-4,0,0,0))
    bow = D(PL, R(.62,.80,.40), L(.10,.66,.10), hips=-24., spine=-8., chest=-8., neck=8., head=(14,0,0), root=(-.08,-.04,0), **TAIL(26,4,0,0,0))
    return dict(
        fidget=(140, [(0,'l',{}), (12,'s',swirl(0)), *[(12+5*i,'l',swirl(i/6)) for i in range(1,13)], (90,'s',D(PL, BACK, sip(1))), (114,'l',D(PL, BACK, sip(1))), (140,'s',{})]),
        flourish=(76, [(0,'l',{}), (8,'o',D(PL, BACK, R(.40,.66,.24), root=(0,-.06,0), hips=-4.)), (18,'x',cheers), (36,'l',cheers), (50,'s',bow), (60,'l',bow), (76,'s',{})]))
def huss(r):
    from huss_moves import R, L, H, F2, num, TAIL
    PL = F2(.07,.06,.22)
    show = lambda right, a=.34: D(PL, R(.26,.80+(a if right else -a*.6),.56), L(.26,.80+(-a*.6 if right else a),.56), num(-8 if right else 8, 8 if right else -8), hips=(0,0,7 if right else -7), head=(4,0,-9 if right else 9), root=(0,.02,0), jaw=-8.)
    both = D(PL, H(.16,1.34,.60), num(6,6), hips=6., chest=4., head=(8,0,0), root=(0,.03,0), jaw=-14.)
    return dict(
        fidget=(104, [(0,'l',{}), *[(10+9*i,'s',show(i % 2 == 0, .20)) for i in range(9)], (104,'s',{})]),
        flourish=(74, [(0,'l',{}), (9,'x',show(1)), (17,'l',show(1)), (25,'x',show(0)), (33,'l',show(0)), (39,'s',D(PL, H(.36,.62,.50), root=(0,-.09,0))), (47,'o',D(both, all=(0,.34,0))), (55,'i',D(both, root=(0,-.05,0))), (60,'o',both), (66,'l',both), (74,'s',{})]))
def of(r):
    """The clips of rig r's fighter: name -> what Rig.anim() needs."""
    import dances
    return {**globals()[r.n](r), 'dance': getattr(dances, r.n)(r)}
def add(r):
    """Gives rig r its moods, if it's a fighter."""
    from cast import FIGHTERS
    if r.n in FIGHTERS:
        for name, clip in of(r).items(): r.anim(name, *clip)
