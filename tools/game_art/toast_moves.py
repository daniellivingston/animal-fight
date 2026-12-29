"""Toast: frame data and performance. The bread does all the work; the cat was going to sit there anyway."""
from rig import Rig
from common import *
LIMBS = dict(hR=dict(chain=['armR','foreR','handR'], pole=(-.3,-1,.5)), hL=dict(chain=['armL','foreL','handL'], pole=(-.3,-1,.5)))
BASE = dict(hRc=1., hLc=1.)
R, L, H = ends((.14,.48,.13), 'h')
def shot(**k): return dict(dict(max_alive=2, end_strength=.4, scene='pat'), **k)
def hit(r, dmg, ang, bk, kg, **k): return dict(radius=r, damage=dmg, angle=ang, base_knockback=bk, knockback_growth=kg, **k)
def raw():
    both = lambda s, e, x, y, r, dmg, ang, bk, kg, **k: [hb(s,e,(q*x,y),r,dmg,ang,bk,kg,away=True,**k) for q in (1,-1)]
    return dict(
        jab=dict(display_name='Butter Slice', total_frames=27, hitboxes=[], projectiles=[shot(spawn_frame=9, offset=(8,6.5), velocity=(2.4,0.), lifetime=36, hit=hit(3.4,6.,361,26.,40.))]),
        forward_tilt=dict(display_name='Upper Crust', total_frames=27, hitboxes=[hb(8,10,(12,6.5),5.2,8.,361,16.,95.), hb(8,10,(4,6),5.,8.,361,16.,95.)]),
        up_tilt=dict(display_name='Flip Side', total_frames=31, hitboxes=[hb(6,12,(0,15),7.4,7.,88,34.,96.), hb(6,12,(0,6),8.4,6.,80,34.,92.)]),
        down_tilt=dict(display_name='Low Carb', total_frames=24, hitboxes=[hb(6,8,(11.5,2.5),4.8,6.,72,40.,52.), hb(6,8,(4,3),4.6,6.,72,40.,52.)]),
        dash_attack=dict(display_name='Breadwinner', total_frames=39, motion_start=1, motion_end=16, motion_velocity=(2.1,0.), hitboxes=[hb(8,15,(9.5,5),5.6,9.,55,56.,68.), hb(8,15,(1,5),5.2,9.,55,56.,68.)]),
        forward_smash=dict(display_name='Texas Toast', total_frames=48, charge_frame=9, hitboxes=[hb(17,19,(13,7),6.4,16.5,361,30.,96.), hb(17,19,(5,8),5.8,14.5,361,30.,94.)]),
        up_smash=dict(display_name='Toast of the Town', total_frames=43, charge_frame=6, hitboxes=[hb(11,15,(0,18),7.2,15.,88,32.,95.), hb(11,13,(0,8),7.6,15.,88,32.,95.)]),
        down_smash=dict(display_name='Crumby Situation', total_frames=47, charge_frame=5, hitboxes=[*both(8,10,9.5,4,6.2,12.5,30,30.,92.), *both(11,18,9.5,4,5.8,10.,30,30.,90.)]),
        neutral_air=dict(display_name='Spread', total_frames=33, landing_lag=5, autocancel_before=4, autocancel_after=28, hitboxes=[], projectiles=[shot(spawn_frame=8, offset=(7,5), velocity=(2.1,-.6), lifetime=36, hit=hit(3.4,6.,361,26.,40.))]),
        forward_air=dict(display_name='Burnt Side Up', total_frames=37, landing_lag=8, autocancel_before=4, autocancel_after=33, hitboxes=[hb(10,14,(9,6),6.4,11.,361,20.,93.), hb(10,14,(1,7),5.6,9.5,361,20.,90.)]),
        back_air=dict(display_name='Well Heeled', total_frames=36, landing_lag=9, autocancel_before=4, autocancel_after=30, hitboxes=[hb(8,11,(-12.5,6),5.6,11.5,361,15.,97.,reverse=True), hb(8,11,(-4,6),5.2,10.,361,15.,95.,reverse=True)]),
        up_air=dict(display_name='Crouton', total_frames=35, landing_lag=8, autocancel_before=4, autocancel_after=28, hitboxes=[hb(6,11,(0,15),7.2,8.5,84,28.,94.)]),
        down_air=dict(display_name='Butter Side Down', total_frames=46, landing_lag=16, autocancel_before=4, motion_start=15, motion_end=32, motion_velocity=(0.,-2.6), hitboxes=[hb(15,17,(0,3),8.,13.,275,20.,78.), hb(18,32,(0,3),7.4,10.,60,36.,76.)]),
        neutral_special=dict(display_name='Buttered Cat Paradox', total_frames=70, landing_lag=10, continues_on_landing=True, motion_start=9, motion_end=42, motion_velocity=(0.,-.45), motion_steer=.75, motion_end_speed=.3, hitboxes=[h for g, s in enumerate((11,17,23,29)) for h in both(s,s+3,6,7,7.4,2.,70,0.,100.,set_knockback=14.,group=g)]+both(37,41,6.5,7,8.8,8.,42,50.,92.,group=4)),
        up_special=dict(display_name='Pop-Up', total_frames=50, landing_lag=20, motion_start=9, motion_end=25, motion_velocity=(.15,3.0), motion_steer=.8, ends_in_helpless=True, ledge_grab_frame=14, reverse_frame=5, hitboxes=[hb(9,16,(0,12),7.4,8.5,82,56.,74.)]),
        grab=dict(display_name='Paws for Breakfast', total_frames=36, hitboxes=[grab(7,8,(10,7),4.8), grab(7,8,(4,7),4.8)]),
        dash_grab=dict(display_name='Bread Basket', total_frames=43, motion_start=1, motion_end=10, motion_velocity=(1.6,0.), hitboxes=[grab(10,12,(9.5,7),4.8), grab(10,12,(3,7),4.6)]),
        pummel=dict(display_name='Making Biscuits', total_frames=6, hitboxes=[pummel(1,1.2,1.8)]),
        forward_throw=dict(display_name='French Toast', total_frames=36, hitboxes=[throw(15,8.,43,60.,62.)]),
        back_throw=dict(display_name='Stale Joke', total_frames=37, hitboxes=[throw(17,9.5,45,58.,66.,reverse=True)]),
        up_throw=dict(display_name='Trampoline', total_frames=36, hitboxes=[throw(13,7.,90,72.,49.)]),
        down_throw=dict(display_name='Jam Session', total_frames=42, hitboxes=[throw(20,7.,76,62.,41.)]))
def P(a=0., b=0., y=0., x=0., h=0., lv=.75, **k):
    """The slab pitched a, rolled b, turned y, moved by (x, h). The cat's head stays level, as cats' heads do."""
    c = lambda v: float(np.clip(-v*lv, -46, 46)); return D(dict(root=(x,h,0), hips=(a,y,b), head=(c(a),0,c(b))), k)
GONE = dict(buttero=(0,-.13,0))
def animate():
    global _r
    if _r: return _r
    M = raw(); r = Rig('toast', LIMBS, BASE, (0,.58,0)); r.mid = 7.; A = lambda n, *a, **k: r.anim(n, *((M[n]['total_frames'],) if n in M else ()), *a, **k)
    out = lambda x, y, z=.12, s=.12: {**H(x,y,z), 'hRc': 0., 'hLc': 0., 'hRs': (s,.02,0), 'hLs': (s,.02,0)}; hold = P(4., x=.05, **out(.70,.66)); AIR = P(3., h=.05)
    toppled = D(P(4., h=-.225, lv=0), spine=(0,0,74), spineo=(0,.21,-.05)); vert = P(80., x=.02, h=.16, lv=.5)
    K = dict(idle_frames=120, idle=P(), walk=(40, lambda t: P(-7+1.5*S(t), 2*S(t+.2), h=.012*C(2*t))), run=(30, lambda t: P(-17+2*S(2*t), 5*S(t), x=.02, h=.05+.020*C(2*t), lv=.9)), brake=P(24., x=-.08, h=.04), squat=P(-4., h=-.18), push=P(18., h=.06), rise=P(14., h=.08), peak=P(2., h=.05), coil=P(-14., h=-.10), air=AIR,
        fall=P(-5., h=.07), helpless=P(-10., 0., h=.02), land0=P(0., h=-.06), land=P(-3., h=-.19), crouch=D(P(0., h=-.215), heado=(-.05,-.13,0), head=(-6,0,0)), shield=vert, roll=[(0,'l',{}), (4,'o',P(-20., h=-.04)), (13,'l',D(P(-14., h=0.), spin=-180., all=(0,.16,0))), (22,'l',D(P(-10., h=.02), spin=-345.)), (30,'s',D(spin=-360.))],
        slip=D(P(0., -58.), root=(-.06,.06,-.30)), air_slip=D(P(-10., -52., h=.05), turn=-30.), hurt1=P(26., 10., x=-.14, h=.02), hurt2=P(-20., -12., x=-.12, h=.03), tumble=P(10., 0., h=0., lv=.4), lie=toppled, rouse=D(P(-6., h=-.20), spine=(0,0,20), spineo=(0,.05,0)), dizzy=P(0., h=-.03, lv=.3),
        hang=D(P(66., x=-.10, h=-.46), **out(.62,1.26,.14,.06)), climb=D(P(24., x=.0, h=.06), **out(.60,.62)), hold=hold, held=P(20., 0., h=.06, lv=.5))
    tip = {'tail3.1': (16,2,0), 'tail2.1': (4,2,.1)}
    W = dict(idle={'root.1': (.030,1,0), 'hips.0': (1.6,1,.2), 'hips.2': (1.8,2,.1), 'head.0': (-1.2,1,.2), 'head.2': (-1.6,2,.1), **tip}, fall={'hips.2': (3,1,0), 'root.1': (.02,1,0), **tip}, helpless={'hips.2': (18,1,0), 'hips.0': (8,1,.25), 'head.2': (-13,1,0), 'head.0': (-6,1,.25)}, crouch={'heado.1': (.006,1,0), **tip}, shield={'root.1': (.008,1,0)}, tumble={'hips.2': (26,1,0), 'hips.0': (14,1,.25)}, dizzy={'hips.0': (9,1,.25), 'hips.2': (10,1,0), 'head.0': (10,1,.05), 'head.2': (14,1,.80), 'root.1': (.02,2,0)}, hang={'hips.2': (3,1,0), **tip}, hold={'root.1': (.012,1,0), **tip}, held={'hips.2': (14,2,0), 'hips.0': (6,2,.2)})
    states(r, K, W, tail=0)
    A('jab', [(0,'l',{}), (6,'o',P(22., x=-.12, h=.03)), (8,'x',P(-16., x=.16, h=.0)), (9,'l',D(P(-18., x=.18), GONE)), (14,'o',D(P(-6., x=.08), GONE)), (22,'s',D(P(1.), GONE)), (27,'b',{}), (31,'l',{})])
    A('forward_tilt', [(0,'l',{}), (5,'o',P(9., x=-.26, h=.02)), (8,'x',P(4., x=.36, h=.05)), (11,'l',P(3., x=.36, h=.05)), (19,'s',P(-2., x=.12)), (29,'s',{})])
    A('up_tilt', [(0,'l',{}), (4,'o',P(0., 24., h=-.10, lv=1.)), (6,'i',P(0., -40., h=.34, lv=0.)), (9,'l',P(0., -170., h=.62, lv=0.)), (12,'l',P(0., -300., h=.46, lv=0.)), (16,'o',D(P(0., -360., h=.24, lv=0.))), (24,'i',P(0., -360., h=-.08, lv=0.)), (31,'s',P(0., -360., lv=0.))])
    A('down_tilt', [(0,'l',{}), (4,'o',P(5., x=-.20, h=-.12)), (6,'x',P(-9., x=.32, h=-.14)), (9,'l',P(-9., x=.33, h=-.14)), (16,'s',P(-3., x=.10, h=-.10)), (24,'s',{})])
    A('dash_attack', [(0,'l',P(-12., h=.04)), (5,'o',P(22., x=-.06, h=.10)), (8,'x',P(-16., x=.16, h=.02)), (15,'l',P(-14., x=.16, h=.01)), (22,'s',P(12., x=.0)), (39,'s',{})])
    rear = P(74., x=-.26, h=.26, lv=.55); slam = P(-13., x=.34, h=-.03)
    A('forward_smash', [(0,'l',{}), (9,'o',rear), (10,'l',P(75., x=-.27, h=.26, lv=.55)), (14,'o',P(86., x=-.28, h=.34, lv=.5)), (17,'I',slam), (18,'l',P(-14., x=.34, h=-.07)), (24,'o',P(-7., x=.32, h=-.02)), (36,'s',P(3., x=.10, h=.02)), (52,'s',{})])
    A('up_smash', [(0,'l',{}), (6,'o',P(0., h=-.225)), (7,'l',P(0., h=-.23)), (10,'i',P(4., h=.30)), (12,'x',P(0., h=.62)), (16,'l',P(0., 0., h=.64)), (26,'i',P(-3., h=-.12)), (34,'o',P(0., h=.05)), (46,'s',{})])
    A('down_smash', [(0,'l',{}), (5,'o',P(-3., 0., 40., h=-.12)), (6,'l',P(-3., 0., 42., h=-.12)), (8,'i',P(-3., 0., -60., h=-.13)), (18,'l',P(-3., 0., -720., h=-.13)), (30,'o',P(0., 0., -1080., h=-.04)), (47,'s',P(0., 0., -1080.))])
    A('neutral_air', [(0,'l',AIR), (5,'o',P(26., x=-.08, h=.10)), (7,'x',P(-26., x=.10, h=.05)), (8,'l',D(P(-28., x=.12, h=.05), GONE)), (14,'o',D(P(-14., x=.05, h=.05), GONE)), (26,'s',D(AIR, GONE)), (31,'b',AIR), (36,'l',AIR)])
    A('forward_air', [(0,'l',AIR), (7,'o',P(42., x=-.12, h=.12)), (10,'i',D(P(20., x=.10, h=.10, lv=0.), spin=-60.)), (14,'l',D(P(10., x=.14, h=.06, lv=0.), spin=-230.)), (22,'o',D(P(3., h=.05, lv=.75), spin=-360.)), (40,'l',D(AIR, spin=-360.))])
    A('back_air', [(0,'l',AIR), (5,'o',P(-14., x=.22, h=.08)), (8,'x',P(8., x=-.42, h=.07)), (12,'l',P(8., x=-.42, h=.07)), (22,'s',AIR), (36,'s',AIR)])
    A('up_air', [(0,'l',AIR), (4,'o',P(-20., h=-.04)), (6,'i',D(P(10., h=.16, lv=0.), spin=50.)), (11,'l',D(P(4., h=.22, lv=0.), spin=290.)), (18,'o',D(AIR, spin=360.)), (35,'l',D(AIR, spin=360.))])
    A('down_air', [(0,'l',AIR), (8,'o',D(P(0., h=.30, lv=0.), roll=0.)), (14,'s',D(P(0., h=.34, lv=0.), roll=180.)), (15,'l',D(P(0., h=-.22, lv=0.), roll=180.)), (32,'l',D(P(0., h=-.22, lv=0.), roll=180.)), (42,'s',D(AIR, roll=360.)), (48,'l',D(AIR, roll=360.))])
    def paradox(f):                                                                        # neither side may land
        if f < 9: w = f/9; return D(P(0., h=.50*w*w, lv=0.), roll=-26*np.sin(np.pi*w*.9), all=(0,.42*w*w,0))
        if f <= 42: v = f-9; return D(P(0., h=.50+.03*S(v/16), lv=0.), roll=-(v*52.+v*v*.35), turn=-v*9., all=(0,.42,0))
        n = 42-9; e = -(n*52.+n*n*.35); w = min((f-42)/9, 1); e1 = -360*np.ceil(-e/360); q = 1-(1-w)**2; d = max(1-(f-51)/19, 0) if f > 51 else 1
        return D(P(9*d*C((f-51)/17), 13*d*S((f-51)/17), h=.50*(1-q)-.02, lv=.2, **{'headp': 0}), roll=e*(1-q)+e1*q, all=(0,.42*(1-q),0), turn=-n*9.*(1-q)-360*q, head=(13*d*S((f-51)/17+.1),0,16*d*C((f-51)/17+.1)))
    A('neutral_special', lambda t: paradox(t*70))
    A('up_special', [(0,'l',{}), (4,'o',P(80., x=-.02, h=.46, lv=.5)), (7,'i',P(88., x=.0, h=.27, lv=.45)), (8,'l',P(88., x=.0, h=.25, lv=.45)), (10,'x',P(88., h=.42, lv=.45)), (22,'l',P(84., h=.20, lv=.45)), (30,'s',P(20., h=.08)), (50,'s',K['helpless'])])
    A('grab', [(0,'l',{}), (4,'o',P(8., x=-.10, **out(.40,.72,.18))), (7,'x',D(P(-4., x=.24), out(.72,.62,.14,.16))), (9,'l',D(P(-4., x=.24), out(.68,.58,.08,.16))), (18,'s',P(0., x=.08, **out(.46,.56))), (36,'s',{})])
    A('dash_grab', [(0,'l',P(-10., h=.03)), (6,'o',P(12., x=-.06, **out(.40,.72,.18))), (10,'x',D(P(-6., x=.22), out(.72,.62,.14,.16))), (13,'l',D(P(-6., x=.22), out(.68,.58,.08,.16))), (26,'s',P(0., x=.06, **out(.44,.56))), (43,'s',{})])
    A('pummel', [(0,'l',hold), (1,'x',D(hold, R(.70,.56,.12), L(.62,.78,.12), root=(.05,-.03,0))), (4,'s',D(hold, R(.62,.78,.12), L(.70,.58,.12))), (6,'s',hold)])
    A('forward_throw', [(0,'l',hold), (8,'o',P(40., x=-.16, h=.08, **out(.52,.66))), (12,'o',P(46., x=-.18, h=.10, **out(.46,.60))), (15,'I',P(-22., x=.22, h=.02)), (21,'l',P(-20., x=.22)), (36,'s',{})])
    A('back_throw', [(0,'l',hold), (9,'o',P(-16., x=.10, h=-.04, **out(.60,.60))), (17,'I',D(P(20., x=.0, h=.12, lv=0.), spin=150.)), (24,'o',D(P(0., h=.05), spin=360.)), (37,'l',D(spin=360.))])
    A('up_throw', [(0,'l',hold), (8,'o',P(0., h=-.225, **out(.52,.60))), (13,'x',P(0., h=.26)), (18,'l',P(0., h=.26)), (27,'i',P(0., h=-.07)), (36,'s',{})])
    A('down_throw', [(0,'l',hold), (10,'o',P(12., h=.42, **out(.56,.62))), (14,'l',P(14., h=.46, **out(.56,.62))), (20,'I',P(0., x=.20, h=-.20)), (28,'l',P(0., x=.20, h=-.20)), (42,'s',{})])
    _r = r; return r
_r = None
moves = lambda: place(raw(), animate())
if __name__ == '__main__': animate().glb('glb/toast/toast.glb')
