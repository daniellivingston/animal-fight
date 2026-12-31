"""The guests: Sammy, Toast, Gnocci (and the mog) and HussHussHuss in a symmetric neutral stance.
Shapes and paint follow the approved concepts (concept_art/guests.py), minus the poses."""
from bodies import *
from bodies_quad import legs, tail, finish, Q
from cats import mixc
from guests import Guest, DOG, HAIR, dog_head, dog_paw, dog_tail, cat_face, slab, tux, moustache, chad, monocle, cup, numeral, weights, PAL_G, WHISK, U
class Pal(Body, Guest):
    """A Body with thin wires (whiskers, chains) and ready-made solids (toast, numerals) that also belong to bones."""
    def __init__(s, pal): super().__init__(pal); s.wb, s.pb = [], []
    def wire(s, *a, **k): super().wire(*a, **k); s.wb.append(s.bone)
    def solid(s, m): super().solid(m); s.pb.append(s.bone)
    def merge(s):
        """Adds the solids to the painted mesh; each stays rigidly on its bone."""
        s.fix = np.full(len(s.V), -1); n = list(s.J)
        for (v, f, nn, c), b in zip(s.parts, s.pb): k = len(s.V); s.V = np.vstack([s.V, v]); s.F = np.vstack([s.F, f+k]); s.Ns = np.vstack([s.Ns, nn]); s.C = np.vstack([s.C, np.clip(c, 0, 1)]); s.fix = np.r_[s.fix, np.full(len(v), n.index(b)+1)]
        return s
    def save(s, path):
        """Only the painted mesh: merge() has added the solids, and bake.py adds the wires. Saved here too, they'd be in the model twice."""
        Body.save(s, path)
    def whiskers(s, k=1.15):
        """A touch thicker than in the pictures, to survive at the size a fighter has on screen."""
        s.wires = [(p, r*k if t else r, c, cl, t, 4 if t else m) for p, r, c, cl, t, m in s.wires]
def split(s, n, frame, bone, test):
    """Hands the shapes added since op n to a bone where test(position in the frame, op) says so."""
    R, t, k = frame
    for o in s.ops[n:]:
        c = o['c'] if 'c' in o else (o['a']+o['b'])/2
        if test((np.array(c)-t) @ R/k, o): o['bone'] = bone

def sammy():
    s = Pal(DOG); s.tag = 'body'; g = np.random.default_rng(2)
    J = dict(hips=(-.40,.58,0), spine=(-.20,.60,0), chest=(.04,.62,0), neck=(.28,.76,0), head=(.36,.90,0), jaw=(.46,.96,0), earR=(.40,1.27,.26), earL=(.40,1.27,-.26))
    s.at('hips').cone((-.42,.58,0),(-.18,.60,0),.225,.232,k=.12); s.at('spine').cone((-.18,.60,0),(.04,.62,0),.232,.240,k=.12); s.at('chest').cone((.04,.62,0),(.26,.64,0),.240,.235,k=.12); s.ell((.34,.56,0),(.17,.22,.215), k=.08, col='white')
    s.at('neck').cone((.26,.72,0),(.38,.92,0),.20,.19,k=.10, col='white')
    s.tag = 'leg'
    for z in (1,-1):
        n = len(s.ops); legs(s, J, z, (.24,.48,.15),(.25,.28,.16),(.28,.13,.16),(.122,.110,.100),(-.42,.52,.15),(-.30,.33,.17),(-.44,.09,.17),(.165,.122,.094,.082), hk=(-.47,.19,.17), k=.05)
        for o in s.ops[n:]: o['col'] = 'white' if o['bone'][:-1] in ('fore','hand') else 'fur'
        for b, x in (('hand',.28),('foot',-.44)): s.at(b+Q(z)); dog_paw(s, x, z*.165)
    s.tag = 'tail'; t = (-.70,.86,0); J.update(tail1=(-.54,.70,0), tail2=(-.64,.80,0)); s.at('tail1').cone((-.54,.68,0),(-.65,.80,0),.08,.08, k=.05, col='ear'); s.at('tail2').cone((-.65,.80,0),t,.08,.09, k=.05, col='ear'); dog_tail(s, t, g)
    s.tag = 'head'; s.at('head'); n = len(s.ops)
    with s.frame((.44,1.04,0),(0,0,2),1.42): s.mark('head'); fr = s.stack[-1]; dog_head(s, .85)
    split(s, n, fr, 'jaw', lambda l, o: o['op'] == 'add' and l[1] < -.095 and l[0] > .09 and (o['col'] != 'white' or l[1] < -.13))
    for z in (1,-1): split(s, n, fr, 'ear'+Q(z), lambda l, o, z=z: o['col'] == 'ear' and l[2]*z > .16)
    finish(s, J, 2, True, 13.4, 1.38, '.50,.56,1.5', .05); s.parent.update(earR='head', earL='head')
    return s.build(.0070).paint(**HAIR).merge()

def toast():
    s = Pal(dict(fur='#23222b', cheek='#23222b', bridge='#23222b', chin='#23222b', lidc='#2b2a34', white='#26252e', earc='#23222b', dark='#0d0c10', inner='#6b4a4a', nose='#17151a', crust='#a8642c', crumb='#e6b265', butter='#ffd94a', pat='#ffe67e', claw='#888888')); q = (-.12,.40,0)
    J = dict(hips=(0,.32,0), spine=(-.12,.42,0), head=(.18,.84,0), butter=(.44,.45,0), armR=(.10,.60,.13), foreR=(-.10,.52,.17), handR=(.14,.48,.13), armL=(.10,.60,-.13), foreL=(-.10,.52,-.17), handL=(.14,.48,-.13), tail1=(-.52,.52,.16), tail2=(-.30,.48,.38), tail3=(-.02,.47,.42))
    s.at('hips')
    with s.frame((0,.32,0)): slab(s)
    s.at('butter')
    with s.frame((.44,.455,0),(0,16,0)): s.tag = 'butter'; s.box((0,0,0),(.095,.052,.105), k=.012, col='pat', rd=.018)
    s.at('spine')
    with s.frame(q):
        s.tag = 'body'; s.ell((-.06,.250,0),(.46,.270,.330), k=.08); s.ell((-.30,.230,0),(.27,.250,.335), k=.08); s.ell((.26,.255,0),(.20,.235,.240), k=.08); s.both(lambda z: s.ell((.37,.050,z*.095),(.110,.062,.080), k=.03))
        s.tag = 'tail'; T = [(-.46,.12,.16,.075),(-.30,.08,.38,.070),(-.02,.07,.42,.064),(.20,.07,.36,.048)]; [s.at(f'tail{i+1}').cone(a[:3], b[:3], a[3], b[3], k=.03) for i, (a, b) in enumerate(zip(T, T[1:]))]
        s.tag = 'head'; s.at('head')
        with s.frame((.36,.610,0),(0,0,-3),1.24): s.mark('head'); cat_face(s, eye=1.10, iris='#cfd45a', lid=.24, pupil=.46, brows=False)
    for z in (1,-1):                                                                       # two paws folded away inside the loaf, for the rare occasion
        p = Pal(dict(fur='#23222b', pad='#4a3b40')); a, b, c = ([J[n+Q(z)] for n in ('arm','fore','hand')]); p.chain([(*a,.060),(*b,.056),(*c,.052)], k=.03); d = U(np.array(c)-b); p.ell(np.array(c)+d*.055,(.075,.052,.062),(0,0,-10), k=.02); [p.ell(np.array(c)+d*.115+[0,0,(i-1)*.034],(.030,.030,.022), k=.008) for i in range(3)]
        p.build(.0085).paint(dab=.05, dab_n=.3, clump=.05, clump_h=.006, chisel=.2); p.fw = None; s.paws = getattr(s, 'paws', [])+[(p, 'R' if z > 0 else 'L')]
    def pat(s, V, N, C): w = weights(s); n = noise3(V, 5, 4); b = w['butter']; C = mixc(C, hexc('#fff3b0'), smooth(.75,.98,N[:,1]+.25*n)*b*.55); f = w['body']+w['head']+w['tail']; return mixc(C, hexc('#4a4a5e'), smooth(.55,1.0,N[:,1]+.25*n)*f*.42)
    s.whiskers(); s.J = J; s.parent = dict(hips=None, spine='hips', head='spine', butter='hips', tail1='spine', tail2='tail1', tail3='tail2', **{a+q: (b if b == 'spine' else b+q) for q in 'RL' for a, b in (('arm','spine'),('fore','arm'),('hand','fore'))})
    s.height, s.top, s.head, s.sig = 14.0, 1.22, '.12,.78,1.5', .05
    s.build(.0085).paint(pattern=pat, dab=.060, dab_v=.05, dab_n=.40, clump=.060, clump_h=.010, chisel=.32, furry=('fur','cheek','bridge','chin'), tip_v=.2, dab_h=.025).merge()
    for p, q in s.paws:                                                                    # their own skin, so they can leave the loaf
        k = len(s.V); nm = list(J); w = np.stack([p.dist(o, p.V.astype(np.float32)) for o in p.ops[:2]], 1); b = [nm.index('armR' if q == 'R' else 'armL')+1, nm.index('fore'+q)+1]; s.V = np.vstack([s.V, p.V]); s.F = np.vstack([s.F, p.F+k]); s.Ns = np.vstack([s.Ns, p.Ns]); s.C = np.vstack([s.C, p.C]); s.fix = np.r_[s.fix, np.where(w[:,0] < w[:,1], b[0], b[1])]
    return s

def gnocci():
    s = Pal(PAL_G); s.tag = 'body'; J = dict(hips=(-.02,.46,0), spine=(-.01,.60,0), chest=(.01,.78,0), neck=(.04,1.04,0), head=(.07,1.14,0), cup=(.52,.80,.30))
    s.at('hips').cone((-.02,.42,0),(-.01,.58,0),.250,.238,k=.12); s.at('spine').cone((-.01,.58,0),(.01,.74,0),.238,.215,k=.12); s.at('chest').cone((.01,.74,0),(.03,.92,0),.215,.185,k=.12); s.at('spine').ell((.10,.56,0),(.20,.24,.205), k=.08); s.at('chest').ell((.11,.90,0),(.12,.14,.15), k=.07); s.at('neck').cone((.03,.94,0),(.07,1.12,0),.17,.16,k=.08)
    for z in (1,-1):
        q = Q(z); a, b, c = (.05,.92,z*.165),(.11,.70,z*.285),(.34,.70,z*.300); J['arm'+q], J['fore'+q], J['hand'+q] = a, b, c; h, k, f = (-.01,.42,z*.140),(.06,.25,z*.165),(-.01,.085,z*.172); J['thigh'+q], J['shin'+q], J['foot'+q] = h, k, f
        s.tag = 'arm'; s.at('arm'+q).cone(a, b, .095,.080, k=.05); s.at('fore'+q).cone(b, c, .080,.070, k=.05); s.at('hand'+q); s.ell((.40,.710,z*.302),(.085,.072,.080), k=.03, col='white'); [s.ell((.455,.705+.012*(i == 1),z*.302+(i-1)*.045),(.042,.040,.028), k=.012, col='white') for i in range(3)]
        s.tag = 'leg'; s.at('thigh'+q).cone(h, k, .165,.115, k=.07); s.at('shin'+q).cone(k, f, .115,.082, k=.05); s.at('foot'+q).ell((.085,.058,z*.175),(.165,.060,.095), k=.03, col='white'); [s.ell((.215,.048,z*.175+(i-1)*.050),(.044,.042,.032), k=.012, col='white') for i in range(3)]
    s.at('cup')
    with s.frame((.52,.815,.300),(0,-32,0),1.12): cup(s)
    s.parts, s.pb = [], []                                                                 # the crema is painted
    s.tag = 'tail'; T = [(-.20,.34,0,.085),(-.46,.24,0,.078),(-.68,.36,0,.074),(-.72,.62,0,.072),(-.60,.84,0,.070),(-.62,1.04,0,.050)]
    for i, (a, b) in enumerate(zip(T, T[1:])): J[f'tail{i+1}'] = a[:3]; s.at(f'tail{i+1}').cone(a[:3], b[:3], a[3], b[3], k=.05)
    s.tag = 'head'; s.at('head')
    with s.frame((.09,1.265,0),(0,0,4),1.38): s.mark('head'); cat_face(s, eye=1.04, iris='#d0ad3a', lid=.42, ear=1.22, pupil=.44); moustache(s); s.whiskers(); E = s._w(monocle(s))
    b = np.array((.175,.84,.10)); s.bone = ('head','chest'); s.wire([E*(1-t)+b*t+np.array([.05*np.sin(np.pi*t),-.10*np.sin(np.pi*t),.06*np.sin(np.pi*t)]) for t in np.linspace(0,1,16)],.010,'#e8b93e', sides=4); s.bone = 'head'
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 2.6, 7); n2 = noise3(V, 7, 8); x, y, z = V.T; W_, K_ = s.pal['white'], s.pal['fur']; C = tux(s, V, C, w, n, n2)
        bib = smooth(-.02,.06,x-.02-.04*n2-.10*smooth(.45,.25,y))*smooth(.175,.135,np.abs(z)+.03*n)*w['body']; C = mixc(C, W_, bib); C = mixc(C, W_, smooth(.20,.13,y+.03*n2)*w['leg'])
        cf = smooth(.24,.28,x)*w['arm']; C = mixc(C, W_, cf*.95); C = mixc(C, W_, smooth(.96,1.0,y+.03*n2)*w['tail']); k = np.clip(1-C.mean(1)*3.2, 0, 1)*(1-w['cup']); C = mixc(C, hexc('#55546a'), smooth(.55,1.0,N[:,1]+.25*n)*k*.40)
        r = np.hypot(x-.52, z-.30)/1.12; d = np.clip(s.reg['coffee'], 0, 1)*w['cup']; return mixc(C, hexc('#9a6230'), smooth(.055,.075,r)*d*.8)
    finish(s, J, 5, False, 15.4, 1.53, '-.02,1.06,1.5', .048); s.parent['cup'] = 'handR'; s.J.pop('jaw', 0); s.parent.pop('jaw')
    return s.build(.0085).paint(pattern=pat, dab=.060, dab_v=.045, dab_n=.40, contrast=.80, clump=.060, clump_h=.010, chisel=.32, tip_v=.14, dab_h=.02, furry=('fur','white','cheek','bridge','chin')).merge()

def mog(chin=False):
    """Gnocci after the zoom, flexing both arms. chin: one paw frames his chin instead, thumb on one side and a finger along the jaw."""
    s = Pal(dict(PAL_G, shade='#8d8a94')); b = s.both; J = dict(hips=(-.02,.46,0), chest=(-.01,.76,0), neck=(-.02,1.26,0), head=(.0,1.46,0), tail1=(-.16,.40,0), tail2=(-.40,.30,-.50))
    s.tag = 'body'; s.at('hips').chain([(-.02,.46,0,.175),(-.01,.66,0,.170)], k=.10); s.at('chest').cone((-.01,.66,0),(-.02,.96,0),.170,.215, k=.10); s.ell((-.03,1.00,0),(.200,.260,.315), k=.08); b(lambda z: s.ell((-.04,.90,z*.265),(.120,.250,.105),(z*14,0,0), k=.05))
    b(lambda z: s.ell((.150,1.080,z*.150),(.095,.108,.165),(z*-8,0,0), k=.012, col='white')); b(lambda z: [s.ell((.148-.006*i,.880-.105*i,z*.056),(.046,.049,.053), k=.008, col='white') for i in range(4)]); b(lambda z: s.ell((.06,.72,z*.150),(.08,.16,.05),(z*8,0,0), k=.03))
    b(lambda z: s.cone((-.02,1.30,z*.06),(-.03,1.215,z*.300),.120,.085, k=.05)); s.at('neck').cone((-.02,1.18,0),(.02,1.44,0),.215,.195, k=.05)
    for z in (1,-1):
        q = Q(z)
        if chin: s.tag = 'arm'; (chin_arm if z > 0 else low_arm)(s, J)
        else:
            J['arm'+q], J['fore'+q] = (-.02,1.19,z*.36), (.03,1.21,z*.82); s.tag = 'arm'; s.at('arm'+q); s.ell((-.01,1.195,z*.450),(.175,.165,.170), k=.022); s.cone((.0,1.17,z*.48),(.03,1.20,z*.80),.105,.095, k=.025); s.ell((.055,1.325,z*.665),(.108,.120,.140),(z*8,0,0), k=.014); s.ell((-.01,1.085,z*.65),(.090,.095,.150), k=.022)
            s.at('fore'+q).chain([(.03,1.21,z*.820,.100),(.06,1.38,z*.815,.120),(.09,1.62,z*.720,.066)], k=.020); s.ell((.11,1.705,z*.700),(.092,.088,.095), k=.025, col='white'); [s.ell((.175,1.685+.012*i,z*.700+(i-1.5)*.043),(.042,.048,.026), k=.010, col='white') for i in range(4)]
        s.tag = 'leg'; s.at('hips').chain([(-.01,.46,z*.13,.165),(.05,.27,z*.215,.125),(.0,.08,z*.235,.080)], k=.05); s.ell((.09,.38,z*.17),(.09,.15,.10),(0,0,10), k=.03); s.ell((.09,.058,z*.245),(.165,.060,.100), k=.03, col='white'); [s.ell((.225,.048,z*.245+(i-1)*.052),(.044,.042,.032), k=.012, col='white') for i in range(3)]
    s.tag = 'tail'; s.at('tail1').chain([(-.16,.40,0,.080),(-.34,.26,-.20,.074),(-.40,.30,-.50,.070)], k=.05); s.at('tail2').chain([(-.40,.30,-.50,.070),(-.38,.52,-.70,.068),(-.36,.76,-.66,.066),(-.36,.94,-.74,.046)], k=.05); s.tag = 'head'; s.at('head')
    with s.frame((.055,1.665,0),(0,0,4),1.36): s.mark('head'); chad(s, chin); s.whiskers(); E = s._w(monocle(s, 1, .084)+np.array([-.004,0,-.008]))
    s.bone = ('head','chest'); s.wire([E*(1-t)+np.array((.23,1.16,.05))*t+np.array([.06*np.sin(np.pi*t),-.12*np.sin(np.pi*t),.04*np.sin(np.pi*t)]) for t in np.linspace(0,1,16)],.010,'#e8b93e', sides=4); s.bone = 'head'
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 2.6, 7); n2 = noise3(V, 7, 8); x, y, z = V.T; W_ = s.pal['white']; C = tux(s, V, C, w, n, n2); C = mixc(C, W_, smooth(.0,.06,x-.02)*smooth(.250,.215,np.abs(z)+.02*n2+.35*np.clip(.98-y,0,.3))*smooth(1.30,1.22,y)*w['body'])
        C = mixc(C, W_, smooth(.20,.13,y+.03*n2)*w['leg']); C = mixc(C, hexc('#a07878'), np.clip(s.reg['pad'], 0, 1)*w['head']) if chin else mixc(C, W_, smooth(1.48,1.54,y+.03*n2)*w['arm']); k = np.clip(1-C.mean(1)*3.2, 0, 1); return mixc(C, hexc('#66657c'), smooth(.35,1.0,N[:,1]+.25*n)*k*.55)
    s.J = J; s.parent = dict(hips=None, chest='hips', neck='chest', head='neck', armR='chest', armL='chest', foreR='armR', foreL='armL', tail1='hips', tail2='tail1'); s.height, s.top, s.head, s.sig = 19.5, 1.94, '-.10,1.44,1.7', .04
    return s.build(.0092).paint(pattern=pat, dab=.060, dab_v=.045, dab_n=.35, contrast=1.05, clump=.050, clump_h=.004, chisel=.55, tip_v=.08, dab_h=.02, furry=('fur','white','cheek','bridge','chin')).merge()

def chin_arm(s, J):
    """His right one: elbow down in front of the ribs, the paw up at the chin."""
    J['armR'], J['foreR'] = (-.02,1.19,.36), (.27,.83,.62); a, b, c = J['armR'], np.array(J['foreR']), np.array((.47,1.17,.17)); s.at('armR')
    s.ell((-.01,1.195,.450),(.175,.165,.170), k=.022); s.cone((.01,1.15,.47), b, .115,.095, k=.025); s.ell((.185,1.035,.545),(.120,.150,.115),(0,0,38), k=.014); s.ell((.07,.93,.60),(.085,.140,.085),(0,0,38), k=.022)
    s.at('foreR').chain([(*b,.098),(*(b*.68+c*.32),.122),(*c,.068)], k=.020); s.ring(b*.13+c*.87, c-b, .083,.014,'#cfd3dc')
    h = c+[.015,.065,-.035]; s.ell(h,(.082,.080,.098), k=.022, col='white')
    [s.chain([(h[0]+.045,h[1]+.028-.052*i,h[2]-.045,.034),(h[0]+.060,h[1]+.022-.052*i,h[2]-.115,.033),(h[0]+.018,h[1]+.012-.052*i,h[2]-.140,.028)], k=.007, col='white') for i in range(3)]
    s.chain([(h[0]+.01,h[1]+.045,h[2]+.045,.040),(h[0]+.005,h[1]+.125,h[2]+.075,.035),(h[0]-.030,h[1]+.200,h[2]+.080,.028)], k=.010, col='white')
    s.chain([(h[0]+.03,h[1]+.055,h[2]-.045,.036),(h[0]+.020,h[1]+.125,h[2]-.145,.033),(h[0]-.035,h[1]+.215,h[2]-.235,.026)], k=.008, col='white')
def low_arm(s, J):
    """His left one: held away from the body, because it no longer fits beside it."""
    J['armL'], J['foreL'] = (-.02,1.19,-.36), (.02,.80,-.70); a, b, c = J['armL'], J['foreL'], (.19,.46,-.66); s.at('armL')
    s.ell((-.01,1.195,-.450),(.175,.165,.170), k=.022); s.cone((.0,1.15,-.48), b, .115,.095, k=.025); s.ell((.075,.99,-.585),(.110,.155,.115),(-28,0,0), k=.014); s.ell((-.07,.96,-.63),(.080,.150,.090),(-28,0,0), k=.022)
    s.at('foreL').chain([(*b,.098),(.08,.70,-.70,.120),(*c,.066)], k=.020); s.ell((.21,.385,-.655),(.092,.095,.085), k=.025, col='white'); [s.ell((.275,.375,-.655+(i-1.5)*.041),(.040,.050,.025), k=.010, col='white') for i in range(4)]
def driveby(): return mog(True)

def joey():
    """Junior: what looks out of the kangaroo's pouch. Legs folded, since they stay in there."""
    s = Pal(dict(fur='#c9733f', cream='#f4dcb8', dark='#2a1a16', pad='#4b2c22', nose='#1c1413', gum='#3d1417', pink='#e2a596', tongue='#c4605c')); b = s.both
    J = dict(hips=(-.02,.26,0), chest=(.0,.52,0), neck=(.03,.76,0), head=(.06,.90,0))
    s.tag = 'body'; s.at('hips').ell((-.02,.24,0),(.23,.25,.21), k=.10); s.at('chest').cone((-.02,.36,0),(.02,.64,0),.200,.170, k=.10); s.ell((.11,.50,0),(.10,.22,.12), k=.05, col='cream'); s.at('neck').cone((.02,.66,0),(.05,.86,0),.135,.115, k=.07)
    for z in (1,-1):
        q = Q(z); J['arm'+q], J['fore'+q] = (.05,.66,z*.17), (.20,.56,z*.25); s.tag = 'arm'; s.at('arm'+q).cone((.05,.66,z*.17),(.20,.56,z*.25),.075,.060, k=.05); s.at('fore'+q).cone((.20,.56,z*.25),(.42,.74,z*.23),.062,.056, k=.04); s.ell((.465,.785,z*.225),(.108,.102,.100), k=.025, col='pad')
        [s.ell((.535,.825,z*.225+(i-1)*.060),(.046,.056,.034), k=.010, col='pad') for i in range(3)]
    s.tag = 'head'; s.at('head')
    with s.frame((.08,1.04,0),(0,0,-4),1.22):
        s.mark('head'); s.ell((0,.03,0),(.170,.160,.150), k=.05); s.chain([(.08,.0,0,.110),(.20,-.035,0,.082),(.265,-.045,0,.066)], k=.05); s.chain([(.06,-.080,0,.060),(.17,-.108,0,.048),(.25,-.108,0,.034)], k=.02, col='cream'); s.ell((.255,-.060,0),(.070,.038,.062), k=.03, col='cream'); s.ell((.318,-.020,0),(.030,.034,.046), k=.014, col='nose')
        b(lambda z: s.chain([(.330,-.080,0,.009),(.27,-.092,z*.050,.010),(.17,-.070,z*.086,.008)], k=.008, col='gum', op='cut'))
        b(lambda z: s.ell((.110,.052,z*.108),(.046,.044,.038), k=.016, col='dark', op='cut')); b(lambda z: s.eye((.098,.050,z*.094),.052,(.8,-.02,z*.65),'#6b3a18', psize=.62)); b(lambda z: s.cone((.168,.098,z*.060),(.076,.112,z*.124),.022,.020, k=.010))
        for z in (1,-1):
            with s.frame((-.06,.13,z*.085),(z*30,z*35,10)): s.chain([(0,-.02,0,.046),(0,.16,0,.080),(0,.38,0,.016)], k=.02, flat=((1,0,0),.42)); s.chain([(.036,.06,0,.024),(.040,.17,0,.046),(.030,.31,0,.012)], k=.012, col='pink', op='cut')
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 3, 2); f = np.clip(s.reg['fur'], 0, 1)*(1-np.clip(s.reg['cream']+s.reg['pad']+s.reg['dark'], 0, 1)); C = mixc(C, hexc('#8d4526'), smooth(.3,.95,N[:,1]+.4*n)*smooth(.02,-.2,x)*.6*f)
        return mixc(C, s.pal['cream'], smooth(.25,.7,N[:,0]+.2*n)*smooth(.13,.08,np.abs(z))*smooth(.86,.70,y)*f)
    s.J = J; s.parent = dict(hips=None, chest='hips', neck='chest', head='neck', armR='chest', armL='chest', foreR='armR', foreL='armL'); s.height, s.top, s.head, s.sig = 9.0, 1.40, '.05,1.0,1.4', .04
    return s.build(.0072).paint(pattern=pat, dab=.055, dab_v=.045, dab_n=.35, contrast=.85, clump=.050, clump_h=.008, chisel=.25, tip_v=.12, dab_h=.016, furry=('fur','cream')).merge()

def huss():
    s = Pal(dict(fur='#f6efe6', pink='#eda3a0', ear='#f0a9a4', dark='#1c1416', nose='#e58a8a', mouth='#b5545c', digit='#ffffff', claw='#f3d6d0', shade='#e7d6c8'))
    J = dict(hips=(-.02,.34,0), spine=(-.01,.52,0), chest=(.01,.74,0), head=(.04,.95,0), six=(.46,.86,.46), seven=(.46,.86,-.46)); s.tag = 'body'
    s.at('hips').ell((-.02,.42,0),(.39,.40,.40), k=.10); s.at('spine').ell((-.01,.56,0),(.385,.36,.39), k=.10); s.at('chest').ell((.02,.80,0),(.330,.33,.33), k=.14)
    s.tag = 'head'; s.at('head'); s.mark('head'); s.ell((.05,1.03,0),(.315,.270,.310), k=.12); s.ell((.27,.955,0),(.170,.140,.165), k=.10); s.both(lambda z: s.ell((.375,.905,z*.050),(.075,.065,.068), k=.03)); s.ell((.300,.830,0),(.090,.050,.080), k=.03)
    s.ell((.438,.985,0),(.040,.034,.052), k=.016, col='nose'); s.both(lambda z: s.ell((.474,.980,z*.022),(.012,.010,.010), k=.005, col='mouth', op='cut')); s.cone((.452,.950,0),(.425,.880,0),.010,.010, k=.008, col='mouth', op='cut'); s.both(lambda z: s.cone((.425,.878,0),(.375,.855,z*.075),.012,.010, k=.008, col='mouth', op='cut'))
    s.both(lambda z: s.ell((.272,1.085,z*.190),(.050,.056,.050), k=.02, col='dark', op='cut')); s.both(lambda z: s.eye((.258,1.085,z*.180),.056,(1,.10,z*.85),'#3a1c1c',psize=.68)); g = np.random.default_rng(4)
    for z in (1,-1):
        with s.frame((-.06,1.235,z*.235),(z*38,z*34,8)): s.cone((0,-.03,0),(0,.075,0),.085,.105, k=.03, col='ear', flat=((1,0,0),.36)); s.ell((.052,.070,0),(.034,.080,.078), k=.012, col='pink', op='cut')
        for i in range(4): a = -.3+.2*i; s.wire([(.385,.935-.012*i,z*.10),(.40,.94+a*.05,z*.24),(.37,.92+a*.18,z*.36)],.0032,'#ffffff',taper=True,sides=4)
    s.whiskers(2.0)
    for z in (1,-1):
        q = Q(z); a, b, c = (.16,.80,z*.25),(.24,.64,z*.42),(.40,.78,z*.44); J['arm'+q], J['fore'+q], J['hand'+q] = a, b, c; h, k, f = (.02,.30,z*.19),(.13,.18,z*.205),(.07,.06,z*.20); J['thigh'+q], J['shin'+q], J['foot'+q] = h, k, f
        s.tag = 'arm'; s.at('arm'+q).cone(a, b, .115,.088, k=.06); s.at('fore'+q).cone(b, c, .088,.062, k=.05); s.at('hand'+q); s.ell((.430,.795,z*.44),(.070,.045,.066), k=.02, col='pink'); [s.cone((.445,.80,z*.44+(i-1.5)*.036),(.490,.845,z*.44+(i-1.5)*.046),.021,.017, k=.008, col='pink') for i in range(4)]
        s.tag = 'leg'; s.at('thigh'+q).cone(h, k, .115,.085, k=.06); s.at('shin'+q).cone(k, f, .085,.055, k=.04); s.at('foot'+q).ell((.16,.050,z*.20),(.165,.050,.080), k=.03, col='pink'); [s.ell((.305,.042,z*.20+(i-1.5)*.040),(.050,.032,.022), k=.01, col='pink') for i in range(4)]
        s.at('six' if z > 0 else 'seven')
        with s.frame((.46,.855,z*.46),(0,0,0),1.12): s.solid(numeral('6' if z > 0 else '7'))
    s.tag = 'tail'; T = [(-.32,.16,0,.068),(-.58,.10,0,.056),(-.84,.09,0,.046),(-1.08,.15,0,.038),(-1.26,.30,0,.030),(-1.34,.50,0,.022)]
    for i, (a, b) in enumerate(zip(T, T[1:])): J[f'tail{i+1}'] = a[:3]; s.at(f'tail{i+1}').cone(a[:3], b[:3], a[3], b[3], k=.03, col='pink')
    def pat(s, V, N, C):
        w = weights(s); n = noise3(V, 3, 7); C = mixc(C, s.pal['shade'], smooth(.05,.35,n)*w['body']*.6); H = s.local('head', V); hx, hy, hz = H.T; C = mixc(C, hexc('#f3b9b2'), smooth(.36,.44,hx)*smooth(1.03,.97,hy)*smooth(.10,.04,np.abs(hz))*w['head']*.75)
        return mixc(C, hexc('#d98482'), smooth(.3,.7,np.abs(((V[:,0]*16) % 1)-.5)*2)*w['tail']*.35)
    finish(s, J, 5, False, 11.8, 1.30, '.10,.86,1.6', .05); s.parent.pop('neck'); s.parent.pop('jaw'); s.parent.update(head='chest', six='handR', seven='handL')
    return s.build(.0085).paint(pattern=pat, dab=.060, dab_v=.04, dab_n=.38, contrast=.75, clump=.070, clump_h=.007, chisel=.28, tip_v=.12, dab_h=.018, furry=('fur',)).merge()
