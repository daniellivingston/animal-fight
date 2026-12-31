"""How every animal celebrates on the results screen: a loop of eight beats, played to the music (LivingAnimal.dance()).
A dance is a list of (beat, pose): the body snaps into a pose just before its beat and is there on it. On top of that it
bounces with every beat, hops, and moves whatever else has to keep going. BEAT frames are one beat; the game stretches
that to the tempo of the music. Poses are written like the moves: see rig.py and each fighter's <name>_moves.py."""
from moods import S, C, D, lent
BEAT = 28; BEATS = 8
def dance(r, *poses, end={}, bob=.05, snap=.42, hops=(), more=lambda b: {}):
    """end: what the first pose has turned into when it comes round again (a whole turn). snap: how many beats a change takes.
    hops: (beat, height, how many beats). more: beat -> channels that keep moving, added to the pose."""
    keys = []
    for b, p in (*poses, (BEATS, {**poses[0][1], **end})):
        p = r.norm(p)
        if keys and b-keys[-1][0] > snap: keys.append((b-snap, 'l', keys[-1][2]))
        keys.append((b, 'b' if keys else 'l', p))
    def at(t):
        b = t*BEATS; p = dict(r.key(keys, b)); add = r.norm(more(b)); up = lambda q, v: add.update({q: add.get(q, 0.)+v})
        up('root.1', -bob*(.5+.5*C(b)))
        for start, height, long in hops: u = (b-start)/long; up('all.1', height*4*u*(1-u) if 0 < u < 1 else 0.); up('root.1', -height*.22*sum(max(1-abs(b-x)/.22, 0) for x in (start, start+long)))
        return {**p, **{q: p.get(q, r.dflt(q))+v for q, v in add.items()}}
    return BEATS*BEAT, at, True
def swish(b, a=18., f=.5, n=5): return {f'tail{i+1}.1': a*(1+.25*i)*S(f*b-.10*i) for i in range(n)}
def mine(r): return (lambda *p, **k: lent(r, *p, **k)) if hasattr(r, 'fit') else D                  # a pose for this body: a tiger's (or gorilla's) that borrowed it, or its own
def paws(s, a, b, **k):
    """Paw a up on side s, the other planted."""
    from tiger_moves import R, L
    return {**(R if s > 0 else L)(*a, **k), **(L if s > 0 else R)(*b, g=1)}

def tiger(r):
    """Prances, wiggles, and then swats the air from up on its hind legs."""
    from tiger_moves import H, F2, REAR
    prance = lambda s: D(paws(s, (.86,.70,.24), (.50,.23,.28)), F2(-.80,.10,.28,g=1), root=(-.03,.03,-.11*s), hips=(2,8*s,-7*s), chest=(5,-13*s,8*s), neck=(10,-6*s,0), head=(4,-8*s,16*s), jaw=-6)
    crouch = lambda s: D(H(.92,.23,.32,g=1), F2(-.80,.10,.30,g=1), root=(-.06,-.12,.05*s), hips=(-16,12*s,9*s), spine=(-6,-4*s,0), chest=(6,-6*s,0), neck=16, head=(12,0,-9*s), jaw=2, tail1=(-40,0,0))
    swat = lambda s: D(REAR, paws(s, (.62,1.50,.40), (.62,.92,.34)), F2(-.70,.10,.30,g=1), hips=(52,0,5*s), chest=(4,-12*s,-7*s), head=(-20,8*s,10*s), jaw=-24)
    return dance(r, (0,prance(1)), (1,prance(-1)), (2,prance(1)), (3,prance(-1)), (4,crouch(1)), (4.5,crouch(-1)), (5,crouch(1)), (5.5,crouch(-1)), (6,swat(1)), (7,swat(-1)), more=lambda b: swish(b, 14))
def puma(r):
    """Slinks from side to side, then leaps round in a circle."""
    from tiger_moves import H, F2
    F = mine(r); slink = lambda s: F(paws(s, (.80,.46,.30), (.46,.23,.24)), F2(-.78,.10,.26,g=1), root=(0,-.05,-.16*s), hips=(5,16*s,-9*s), spine=(-4,-6*s,0), chest=(-2,-14*s,6*s), neck=(8,-10*s,0), head=(4,-12*s,14*s), jaw=0)
    coil = F(H(.52,.23,.26,g=1), F2(-.66,.10,.26,g=1), root=(-.04,-.24,0), hips=4, neck=12, head=(6,0,0), jaw=4); fly = lambda a: F(H(.96,.66,.26), F2(-1.02,.34,.24,k=-60), hips=14, chest=4, neck=-4, jaw=-16, turn=a)
    arch = lambda a: F(H(.44,.23,.26,g=1), F2(-.56,.10,.24,g=1), root=(0,.14,0), hips=14, spine=-18, chest=-14, neck=8, head=(4,0,10), jaw=-12, turn=a)
    return dance(r, (0,slink(1)), (1,slink(-1)), (2,slink(1)), (3,slink(-1)), (3.6,coil), (4.3,fly(170.)), (5,D(coil, turn=360.)), (6,arch(360.)), (7,D(slink(-1), turn=360.)), end=dict(turn=360.), hops=((3.7,.50,1.2),), more=lambda b: swish(b, 16))
def rhino(r):
    """Stamps, shakes a heavy behind, and hops, which the ground regrets."""
    from tiger_moves import H, F2
    F = mine(r); stamp = lambda s: F(paws(s, (.74,.60,.30), (.50,.23,.32)), F2(-.82,.10,.32,g=1), root=(-.03,.03,-.12*s), hips=(3,5*s,-8*s), chest=(4,-7*s,8*s), neck=(10,-6*s,0), head=(10,-8*s,10*s), jaw=-10)
    shimmy = lambda s: F(H(.72,.23,.34,g=1), F2(-.80,.10,.34,g=1), root=(-.02,-.10,.06*s), hips=(-9,13*s,8*s), spine=(0,-5*s,0), chest=(2,-7*s,0), neck=(6,0,0), head=(6,4*s,-9*s), jaw=-4)
    low = F(H(.56,.23,.34,g=1), F2(-.74,.10,.32,g=1), root=(0,-.16,0), neck=-4, head=(-6,0,0), jaw=2); up = F(H(.66,.44,.30), F2(-.90,.28,.28), hips=6, neck=16, head=(22,0,0), jaw=-14)
    return dance(r, (0,stamp(1)), (1,stamp(-1)), (2,shimmy(1)), (2.5,shimmy(-1)), (3,shimmy(1)), (3.5,shimmy(-1)), (4,stamp(1)), (5,stamp(-1)), (5.8,low), (6.3,up), (6.8,low), (7.3,up), hops=((5.95,.24,.8), (6.95,.24,.8)), more=lambda b: swish(b, 26, 1.))
def croc(r):
    """Press-ups with applause from its own jaws, and a death roll for joy."""
    from tiger_moves import H, F2
    F = mine(r); T = lambda y, p=0.: {f'tail{i+1}': (p*(1 if i else .6), y*(1+.25*i), 0) for i in range(5)}
    up = lambda s, j=-30.: F(H(.56,.23,.44,g=1), F2(-.80,.10,.38,g=1), T(22*s, -4), root=(0,.13,0), hips=(0,-8*s,0), chest=(8,8*s,0), neck=(9,8*s,0), head=(10,8*s,8*s), jaw=j)
    down = lambda s, j=14.: F(H(.62,.23,.50,g=1), F2(-.84,.10,.42,g=1), T(-22*s, -3), root=(0,-.17,0), hips=(0,6*s,0), chest=(2,-6*s,0), neck=(3,0,0), head=(4,-6*s,0), jaw=j)
    log = lambda a: {**F(H(.30,.36,.24), F2(-1.20,.26,.22,k=-60), T(0,4), root=(0,.02,0), head=(4,0,0), jaw=-20.), 'roll': a}
    return dance(r, (0,up(1)), (.5,down(1)), (1,up(-1)), (1.5,down(-1)), (2,up(1)), (2.5,down(1)), (3,up(-1)), (3.5,down(-1)), (4,up(1,-34.)), (4.6,down(1)), (5.1,log(-120.)), (5.6,log(-300.)), (6,{**down(1), 'roll': -360.}), (6.5,{**up(1,-36.), 'roll': -360.}), (7,{**up(-1,14.), 'roll': -360.}), (7.5,{**up(-1,-30.), 'roll': -360.}), end=dict(roll=-360.), bob=0., snap=.36, hops=((4.7,.42,1.2),))
def wolverine(r):
    """Headbangs, as if there were a stage to be thrown off of."""
    from tiger_moves import H, F2, REAR
    F = mine(r); bang = lambda d, s=0: F(H(.66,.23,.40,g=1), F2(-.74,.10,.36,g=1), root=(-.02,-.04-.07*d,.04*s), hips=(2,6*s,0), chest=(5-9*d,-5*s,6*s), neck=(16-30*d,0,8*s), head=(16-34*d,-8*s,16*s), jaw=-24)
    up = lambda s: F(REAR, paws(s, (.52,1.44,.52), (.52,1.10,.52)), F2(-.68,.10,.34,g=1), hips=(54,0,6*s), head=(-14,0,14*s), jaw=-26.); spin = lambda a: F(H(.80,.40,.34), F2(-.80,.30,.32), root=(0,.02,0), neck=8, head=(6,0,0), jaw=-26., turn=a)
    return dance(r, (0,bang(1)), (.5,bang(0,1)), (1,bang(1)), (1.5,bang(0,-1)), (2,bang(1)), (2.5,bang(0,1)), (3,bang(1)), (3.5,bang(0,-1)), (4,up(1)), (4.5,up(-1)), (5,up(1)), (5.5,D(bang(.6), turn=0.)), (6.1,spin(180.)), (6.7,D(bang(1), turn=360.)), (7.2,D(bang(0,1), turn=360.)), end=dict(turn=360.), snap=.34, hops=((5.6,.40,1.),), more=lambda b: swish(b, 20, 1.))
def grizzly(r):
    """Stands up and sways like something out of a circus that it owns."""
    from tiger_moves import H, F2, REAR
    F = mine(r); sway = lambda s, a=0.: F(REAR, paws(s, (.40,1.72,.62), (.50,1.10,.60)), F2(-.60,.10,.34,g=1), jaw=-20., hips=(58,0,15*s), root=(-.04,.12,.15*s), chest=(2,-10*s,-17*s), head=(-12,6*s,15*s), turn=a)
    roof = lambda y, a=0.: F(REAR, H(.34,1.74+y,.66), F2(-.60,.10,.36,g=1), jaw=-24., hips=(60,0,0), root=(-.04,.10+.12*y,0), chest=4, head=(-8,0,0), turn=a)
    return dance(r, (0,sway(1)), (1,sway(-1)), (2,sway(1)), (3,sway(-1)), (4,roof(.34)), (4.5,roof(0)), (5,roof(.34)), (5.5,roof(0,60.)), (6.2,roof(.2,220.)), (7,roof(.3,360.)), end=dict(turn=360.), bob=.07, more=lambda b: swish(b, 16, 1.))
def sammy(r):
    """Bows, asks everybody to play, chases a tail, and catches it by jumping."""
    from tiger_moves import H, F2, REAR
    F = mine(r); wag = lambda b: {'tail1.1': 26*S(2*b), 'tail2.1': 30*S(2*b-.1), 'hips.1': 5*S(2*b+.5)}
    bow = lambda s: F(H(.86,.23,.34,g=1), F2(-.70,.10,.28,g=1), root=(-.05,-.10,.03*s), hips=(-18,0,4*s), spine=-6, chest=(6,-6*s,0), neck=18., head=(12,-6*s,16*s), jaw=-14.)
    skip = lambda s: F(paws(s, (.80,.62,.26), (.52,.23,.28)), F2(-.80,.10,.28,g=1), root=(-.02,.03,-.04*s), hips=(4,4*s,-4*s), chest=(4,-6*s,4*s), neck=10., head=(8,-8*s,16*s), jaw=-16.)
    chase = lambda a: {**F(H(.62,.34,.30), F2(-.70,.24,.28), hips=(0,18,0), spine=(0,14,0), chest=(0,16,0), neck=(0,20,0), head=(4,20,0), jaw=-12.), 'turn': a}
    beg = lambda s: {**F(REAR, H(.52,1.06+.12*s,.30), F2(-.66,.10,.28,g=1), hips=(54,0,4*s), head=(-14,0,12*s), jaw=-18.), 'turn': 360.}
    return dance(r, (0,bow(1)), (1,bow(-1)), (2,skip(1)), (2.5,skip(-1)), (3,skip(1)), (3.5,skip(-1)), (4,chase(40.)), (4.7,chase(170.)), (5.4,chase(300.)), (6,beg(1)), (6.5,beg(-1)), (7,beg(1)), end=dict(turn=360.), snap=.5, hops=((3.9,.14,.7), (4.6,.14,.7), (5.3,.14,.7)), more=wag)
def gorilla(r):
    """Raises the roof, then plays the only drum it needs."""
    from gorilla_moves import R, L, H, F2, UP
    legs = F2(-.62,.16,.54); roof = lambda s, y=.0: D(UP, H(.16,2.86+y,.74,p=(-.1,-.5,1)), legs, hips=(54,0,13*s), chest=(8,9*s,-15*s), neck=-12, head=(-24,6*s,16*s), root=(-.08,.18,.16*s), jaw=-18)
    beat = lambda s: D(UP, R(*((.10,1.80,.18) if s > 0 else (.52,2.02,.66)), p=(-.1,-.5,1)), L(*((.52,2.02,.66) if s > 0 else (.10,1.80,.18)), p=(-.1,-.5,1)), legs, hips=(46,0,4*s), chest=(8,8*s,0), neck=-14, head=(-28,0,6*s), root=(-.10,.18,.03*s), jaw=-18)
    wide = D(UP, H(.10,2.20,1.20,p=(-.1,-.5,1)), legs, hips=(52,0,0), chest=12, neck=-10, head=(-20,0,0), root=(-.08,.24,0), jaw=-24)
    return dance(r, (0,roof(1)), (1,roof(-1)), (2,roof(1)), (3,roof(-1)), (4,beat(1)), (4.5,beat(-1)), (5,beat(1)), (5.5,beat(-1)), (6,beat(1)), (6.5,beat(-1)), (7,wide), bob=.08, more=lambda b: {q: (0,-.20*C(b) if b < 3.6 else 0.,0) for q in ('hR','hL')})
def chimp(r):
    """Claps overhead from one foot to the other, and turns a somersault, as for every occasion."""
    from gorilla_moves import R, L, H, F2, FR, FL, UP, AIR
    F = mine(r); clap = lambda s, z: F(UP, H(.20,2.60,z,p=(-.1,-.5,1)), (FR if s > 0 else FL)(-.44,.42,.60), (FL if s > 0 else FR)(-.60,.16,.44), hips=(48,0,-9*s), chest=(6,0,9*s), neck=-12., head=(-20,0,-14*s), jaw=-18., root=(-.06,.18,-.08*s))
    low = lambda a=0.: {**F(H(.70,.50,.80), F2(-.56,.16,.50), root=(0,-.22,0), chest=-6, head=(8,0,0), jaw=-6.), 'spin': a}; ball = lambda a: {**F(AIR, H(.60,.80,.44), F2(-.30,.56,.36), chest=-24, spine=-10, neck=-12, jaw=-20.), 'spin': a}
    grin = lambda s: {**F(UP, H(.24,1.60,1.30,p=(-.2,-.8,1)), F2(-.60,.16,.52), hips=(48,0,7*s), chest=(4,0,-7*s), neck=-12., head=(-20,0,16*s), jaw=-20., root=(-.06,.14,.07*s)), 'spin': -360.}
    return dance(r, *[(i+q, clap((-1)**i, .06 if q == 0 else .50)) for i in range(4) for q in (0,.5)], (4,low()), (4.45,ball(-90.)), (5.05,ball(-290.)), (5.5,low(-360.)), (6,grin(1)), (6.5,grin(-1)), (7,grin(1)), (7.5,grin(-1)), end=dict(spin=-360.), snap=.34, bob=.06, hops=((4.15,.95,1.2),))
def kangaroo(r):
    """The champion's shuffle: a one-two, and a lap of honour on the spot."""
    from kangaroo_moves import R, L, H, F2, TAIL
    feet = F2(-.34,.15,.34); guard = D(feet, R(.42,1.78,.18), L(.54,1.70,.20), hips=-5., chest=-6., head=(0,0,0), root=(0,-.04,0))
    jab = lambda s: D(guard, (R if s > 0 else L)(1.22,1.74,.10), (L if s > 0 else R)(.38,1.76,.22), chest=(-6,22*s,0), head=(2,-14*s,6*s), root=(.06,-.05,0)); champ = lambda y, a, s=0: D(feet, H(.10,2.52+y,.62,p=(-.4,-.6,1)), hips=(8,0,6*s), chest=(6,0,-6*s), neck=4., head=(8,0,10*s), root=(-.02,.03,.05*s), jaw=-12., turn=a, **TAIL(-10,-6,0,0))
    return dance(r, (0,jab(1)), (.5,jab(-1)), (1,guard), (2,jab(1)), (2.5,jab(-1)), (3,jab(1)), (3.5,guard), (4,champ(.2,60.)), (5,champ(.2,210.)), (6,champ(.2,360.)), (6.5,champ(-.16,360.,1)), (7,champ(.2,360.,-1)), (7.5,champ(-.16,360.,1)), end=dict(turn=360.), snap=.34, hops=[(i+.08,.13,.84) for i in range(8)], more=lambda b: swish(b, 9, .5, 4))
def cassowary(r):
    """All percussion: the beak keeps time, and every fourth beat is a kick."""
    from cassowary_moves import P, FR, FL, F2
    up = lambda s, h=.46: D((FR if s > 0 else FL)(.18,h,.20), (FL if s > 0 else FR)(-.12,.075,.20,k=0.,g=1.)); S0 = F2(-.12,.075,.22)
    step = lambda s: P(6,64,92,-4, up(s), root=(0,.03,-.05*s), chest=(0,0,5*s), **{'neck.1': 10.*s, 'neck2.1': 8.*s, 'head.1': 12.*s, 'jaw': -8.}); peck = lambda s: P(-4,34,60,4, S0, root=(.03,-.09,0), chest=(0,0,-3*s), jaw=0.)
    kick = lambda s: P(26,82,98,8, (FR if s > 0 else FL)(.74,1.06,.12,k=60), (FL if s > 0 else FR)(-.12,.075,.17,k=0.,g=1.), root=(-.04,.0,0), jaw=-24.); shake = lambda s: P(-2,56,84,0, S0, root=(0,-.04,.07*s), jaw=-14., chest=(0,-10*s,12*s), **{'neck.1': -14.*s, 'neck2.1': -10.*s, 'head.2': 18.*s})
    return dance(r, (0,step(1)), (.5,peck(1)), (1,step(-1)), (1.5,peck(-1)), (2,step(1)), (2.5,peck(1)), (3,kick(-1)), (3.7,peck(1)), (4,shake(1)), (4.5,shake(-1)), (5,shake(1)), (5.5,shake(-1)), (6,step(1)), (6.5,peck(1)), (7,kick(1)), (7.6,peck(-1)), snap=.32, bob=.03)
def eagle(r):
    """Tips its wings to the audience, and applauds itself with them."""
    from eagle_moves import S0, F2, WR, WL, W2
    tip = lambda s: D(S0, WR(1,16+34*s,-4,-4,14+10*s), WL(1,16-34*s,-4,-4,14-10*s), root=(0,-.12,.06*s), hips=(10,0,-9*s), chest=(4,0,-5*s), neck=(4,-10*s,0), head=(6,-10*s,18*s), jaw=-14.)
    flap = lambda e, a=0., h=0.: D(S0 if h == 0. else F2(-.16,.30,.16,k=-40), W2(1,e,-6,0,e*.35), root=(0,-.12,0), hips=8., neck=6., head=(12,0,0), jaw=-24., tail1=-8., turn=a)
    hug = lambda s: D(S0, W2(.42,-22,30,0,-10), root=(0,-.16,.05*s), hips=(6,0,8*s), chest=(0,0,-8*s), head=(6,0,20*s), jaw=-10., turn=360.)
    return dance(r, (0,tip(1)), (1,tip(-1)), (2,tip(1)), (3,tip(-1)), (3.6,flap(62)), (4.1,flap(-34,70.,1)), (4.6,flap(58,180.,1)), (5.1,flap(-34,290.,1)), (5.6,flap(50,360.)), (6,hug(1)), (6.5,hug(-1)), (7,D(flap(60), turn=360.)), end=dict(turn=360.), hops=((3.95,.62,1.6),), snap=.44)
def cobra(r):
    """The flute was never the one in charge."""
    from cobra_moves import P, T, wave
    sway = lambda s, j=-8.: D(P(72+4*s,94,100,92,78,6, yaw=(6*s,22*s,36*s,8*s,-32*s,-38*s)), root=(0,.06,.05*s), jaw=j); dip = lambda s: D(P(44,76,132,116,60,2, yaw=(0,8*s,12*s,0,-14*s,-10*s)), root=(0,-.02,0), jaw=0.)
    ring = lambda a: D(P(66+8*C(a),94+10*C(a),104,92,74,2, yaw=tuple(k*S(a) for k in (10,28,42,16,-24,-36))), root=(0,.05,0), jaw=-14.); tall = D(P(82,92,92,92,86,16, yaw=(0,0,0,-6,-16,-6)), root=(0,.16,0), jaw=-32.)
    return dance(r, (0,sway(1)), (.5,dip(1)), (1,sway(-1)), (1.5,dip(-1)), (2,sway(1)), (2.5,dip(1)), (3,sway(-1)), (3.6,dip(0)), *[(4+i*.25,ring(i/8)) for i in range(9)], (6.4,dip(0)), (7,tall), snap=.46, bob=.03, more=lambda b: {f'tail{i+1}': (0, 62*min(.45+.22*i, 1.)*(S(b/4-i/6.5)-S(-i/6.5)), 0) for i in range(9)})
def toast(r):
    """Surfs its bread, does a flip on it, and lands on neither side."""
    from toast_moves import P, H
    out = lambda y, z=.24: {**H(.34,y,z), 'hRc': 0., 'hLc': 0.}; ride = lambda s, a=0.: P(3., 17.*s, 9.*s, h=.05, lv=1.5, root=(0,.05,.08*s), jaw=-8., spin=a); flip = lambda a, y: D(P(-6., h=.02), spin=a, all=(0,y,0), jaw=-20.)
    twirl = lambda y: P(-4., 0., y, h=.08, lv=.4, jaw=-14.)
    return dance(r, (0,ride(1)), (1,ride(-1)), (2,ride(1)), (3,ride(-1)), (3.6,P(-8., h=-.17)), (4.2,flip(-110.,0.)), (4.8,flip(-300.,0.)), (5.3,D(P(0., h=-.17), spin=-360.)), (6.2,D(twirl(-200.), spin=-360.)), (7,D(twirl(-360.), spin=-360.)), end={'spin': -360., 'hips.1': -360.+9.}, hops=((3.75,.95,1.5),), snap=.55, bob=.04, more=lambda b: {'tail2.1': 8*S(b), 'tail3.1': 20*S(b-.1)})
def gnocci(r):
    """Dances the way one does with a full cup in hand: from the hips, and not a drop."""
    from gnocci_moves import R, L, F2, BACK, TAIL
    PL = F2(-.01,.085,.20); lift = lambda s: D(PL, BACK, R(.46,.90+.10*s,.40), hips=(2,8*s,13*s), spine=(0,0,-4*s), chest=(3,-8*s,-13*s), head=(6,-8*s,-15*s), root=(0,-.01,.07*s))
    cheers = lambda a=0.: D(PL, BACK, R(.26,1.24,.62,p=(-.4,-1,1)), hips=4., chest=(4,8,0), head=(12,-6,-10), root=(0,.02,0), turn=a, **TAIL(-10,-4,0,0,0)); out = lambda a: D(PL, L(.10,1.06,.52,p=(-.4,-1,1)), R(.40,1.00,.36), hips=2., chest=(4,0,0), head=(10,0,0), root=(0,.03,0), turn=a)
    bow = D(PL, R(.60,.82,.40), L(.10,.66,.10), hips=-22., spine=-8., chest=-8., neck=8., head=(16,0,8), root=(-.08,-.04,0), turn=360., **TAIL(26,4,0,0,0))
    return dance(r, (0,lift(1)), (1,lift(-1)), (2,lift(1)), (3,lift(-1)), (4,out(90.)), (4.7,out(240.)), (5.4,cheers(360.)), (6.4,bow), (7.3,cheers(360.)), end=dict(turn=360.), snap=.6, bob=.022, more=lambda b: swish(b, 12, .5))
def huss(r):
    """Six, seven. Six, seven. Then both."""
    from huss_moves import R, L, H, F2, FR, FL, num, TAIL
    PL = F2(.07,.06,.23)
    show = lambda s, a=.34: D(PL, R(.26,.80+(a if s > 0 else -a*.6),.56), L(.26,.80+(-a*.6 if s > 0 else a),.56), num(-10*s, 10*s), hips=(0,0,9*s), chest=(0,0,-6*s), head=(4,0,-14*s), root=(0,.02,.05*s), jaw=-8.)
    both = lambda y, a=0., s=0: D(PL, H(.16,1.20+y,.60), num(6,6), hips=(5,0,7*s), chest=(4,0,-7*s), head=(8,0,12*s), root=(0,.02,.03*s), jaw=-14., turn=a)
    return dance(r, *[(i*.5, show(1 if i % 2 == 0 else -1, .24 if i % 4 else .36)) for i in range(8)], (4,both(-.4)), (4.5,both(.14,60.)), (5,both(.14,200.)), (5.6,both(-.3,360.)), (6,both(.14,360.,1)), (6.5,both(-.1,360.,-1)), (7,both(.14,360.,1)), (7.5,both(-.1,360.,-1)), end=dict(turn=360.), snap=.34, bob=.03, hops=((4.2,.34,1.2),), more=lambda b: swish(b, 10, 1.))
