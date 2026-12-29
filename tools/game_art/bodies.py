"""The game's fighters, sculpted in a symmetric neutral stance. Every shape belongs to a bone.
x = forward, y = up, z = the animal's right side. Same shapes and paint as the approved concepts."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../concept_art'))
from sculpt import *
import cats

class Body(Sculpt):
    """A Sculpt whose shapes remember the bone they move with."""
    def __init__(s, pal): super().__init__(pal); s.bone = 'hips'
    def _tag(s, n): [o.setdefault('bone', s.bone) for o in s.ops[n:]]
    def ell(s, *a, **k): n = len(s.ops); super().ell(*a, **k); s._tag(n)
    def cone(s, *a, **k): n = len(s.ops); super().cone(*a, **k); s._tag(n)
    def box(s, *a, **k): n = len(s.ops); super().box(*a, **k); s._tag(n)
    def eye(s, *a, **k): super().eye(*a, **k); s.eyes[-1]['bone'] = s.bone
    def at(s, b): s.bone = b; return s

side = lambda n, z: n+('R' if z > 0 else 'L')

def gorilla():
    s = Body(dict(fur='#2c303e', silver='#b9c4cc', mid='#4a546c', skin='#40343a', face='#4b3c40', lip='#6e5052', dark='#15131a', gum='#3d1417', tongue='#a4504e', nail='#1f1b1f', tooth='#efe2c4', scar='#a5786c'))
    s.at('hips').cone((-.62,.78,0),(-.40,.86,0),.33,.39,k=.18); s.at('spine').cone((-.40,.86,0),(-.08,1.04,0),.39,.455,k=.18)
    s.at('chest').chain([(-.08,1.04,0,.455),(.12,1.14,0,.50),(.36,1.24,0,.44)], k=.18)
    s.at('spine').ell((-.18,.80,0),(.44,.34,.42), k=.15); s.ell((-.30,1.10,0),(.50,.26,.40),(0,0,22), k=.12, col='silver')
    s.at('hips').ell((-.62,.86,0),(.26,.26,.34), k=.12, col='silver')
    s.at('chest').ell((.24,1.54,0),(.34,.25,.30),(0,0,-8), k=.14); s.both(lambda z: s.ell((.50,1.13,z*.20),(.20,.24,.24),(0,0,15), k=.07, col='skin'))
    J = dict(hips=(-.56,.80,0), spine=(-.38,.92,0), chest=(-.02,1.08,0), neck=(.46,1.40,0), head=(.70,1.46,0), jaw=(.74,1.385,0))
    for z in (1,-1):
        sh, el, wr = (.36,1.36,z*.50), (.48,.83,z*.76), (.74,.27,z*.66); J[side('arm',z)] = sh; J[side('fore',z)] = el; J[side('hand',z)] = wr
        s.at(side('arm',z)).ell(sh,(.31,.33,.28),(0,0,-10), k=.07); s.chain([(*sh,.21),(*el,.175)], k=.09)
        m = [el[i]*.55+wr[i]*.45 for i in range(3)]; s.at(side('fore',z)).chain([(*el,.185),(*m,.235),(*wr,.145)], k=.07)
        d = np.array(wr)-np.array(el); d /= np.linalg.norm(d)
        for i, (t, o) in enumerate([(.02,-.17),(.22,-.20),(.42,-.17),(-.12,-.15),(.32,-.13)]):
            p = np.array(el)*(1-t)+np.array(wr)*t; q = p+np.array([o*1.45,.0,z*(.03+.05*(i%2))]); s.cone(q*.50+p*.50, q+d*.24+np.array([-.05,-.02,0]), .080,.008, k=.025, col='mid')
        s.at(side('hand',z))
        with s.frame(wr, (0,0,6)):
            s.ell((.03,-.09,0),(.15,.13,.17), k=.06, col='skin')
            for i in range(4):
                zz = (i-1.5)*.083; s.chain([(.08,-.07,zz,.060),(.155,-.165,zz,.062),(.03,-.225,zz,.052)], k=.018, col='skin'); s.ell((.150,-.150,zz),(.046,.040,.040), k=.02, col='lip')
            s.chain([(.02,-.05,-z*.15,.055),(.12,-.14,-z*.17,.05),(.16,-.17,-z*.12,.04)], k=.02, col='skin')
        hp, kn, an = (-.54,.70,z*.29), (-.28,.45,z*.47), (-.60,.16,z*.43); J[side('thigh',z)] = hp; J[side('shin',z)] = kn; J[side('foot',z)] = an
        s.at(side('thigh',z)).ell((-.56,.72,z*.27),(.30,.30,.22),(0,0,-25), k=.10); s.chain([(-.54,.68,z*.30,.25),(*kn,.185)], k=.09)
        s.at(side('shin',z)).chain([(*kn,.18),(*an,.105)], k=.06)
        for t in (0,.5): s.cone((kn[0]*(1-t)+an[0]*t-.10,kn[1]*(1-t)+an[1]*t,kn[2]+z*.03),(kn[0]*(1-t)+an[0]*t-.20,kn[1]*(1-t)+an[1]*t-.16,kn[2]+z*.03),.08,.012,k=.04)
        a = an; s.at(side('foot',z)).chain([(a[0]-.06,.085,a[2],.085),(a[0]+.20,.075,a[2]+z*.03,.085)], k=.06, col='skin')
        for i in range(4): s.cone((a[0]+.20,.07,a[2]+z*.03+(i-1.5)*.055),(a[0]+.32,.045,a[2]+z*.03+(i-1.5)*.062),.042,.036,k=.018,col='skin')
        s.chain([(a[0]+.06,.06,a[2]-z*.08,.05),(a[0]+.19,.045,a[2]-z*.17,.042)], k=.03, col='skin')
    s.at('head')
    with s.frame((.80,1.50,0),(0,0,-6),1.26):
        s.ell((-.02,.04,0),(.20,.20,.175), k=.08); s.ell((-.09,.20,0),(.17,.16,.085),(0,0,14), k=.09)
        s.at('neck').ell((-.13,-.04,0),(.17,.20,.21), k=.10); s.at('head').ell((-.05,-.02,0),(.15,.15,.185), k=.08)
        s.ell((.10,.02,0),(.10,.14,.135), k=.05, col='face')
        s.chain([(.150,.070,-.135,.036),(.198,.085,-.055,.050),(.205,.070,0,.040),(.200,.108,.058,.050),(.150,.098,.135,.036)], k=.03, col='face')
        s.ell((.185,-.075,0),(.125,.070,.128), k=.05, col='face'); s.ell((.235,-.105,0),(.075,.036,.098), k=.02, col='lip')          # muzzle, upper lip
        s.both(lambda z: s.ell((.272,-.020,z*.050),(.050,.042,.052),(0,0,-20), k=.022, col='skin')); s.both(lambda z: s.ell((.318,-.032,z*.048),(.026,.019,.024), k=.012, col='dark', op='cut'))
        s.cone((.19,.03,0),(.255,-.01,0),.036,.034,k=.03,col='skin')
        s.at('jaw').chain([(-.02,-.150,0,.085),(.10,-.215,0,.080),(.195,-.235,0,.062)], k=.05, col='face', flat=((0,1,0),.72)); s.ell((.215,-.212,0),(.070,.032,.088), k=.02, col='lip')      # lower jaw, mouth open
        s.at('head').ell((.165,-.152,0),(.125,.036,.082),(0,0,14), k=.012, col='gum', op='cut'); s.at('jaw').ell((.150,-.182,0),(.085,.020,.046),(0,0,14), k=.010, col='tongue')
        for z in (1,-1):
            s.at('head').cone((.262,-.112,z*.062),(.268,-.176,z*.062),.017,.004,k=.004,col='tooth'); s.at('jaw').cone((.248,-.218,z*.052),(.254,-.166,z*.053),.014,.004,k=.004,col='tooth')
            for i in range(2): s.at('head').ell((.285-.004*i,-.128,z*(.013+.026*i)),(.010,.014,.012),k=.003,col='tooth'); s.at('jaw').ell((.262-.004*i,-.204,z*(.012+.024*i)),(.009,.013,.011),k=.003,col='tooth')
        s.at('head'); s.both(lambda z: s.ell((.190,.020,z*.072),(.030,.028,.034), k=.02, col='dark', op='cut')); s.both(lambda z: s.eye((.168,.022,z*.072),.037,(1,-.12,z*.10),'#e8982c', psize=.34))
        s.both(lambda z: s.cone((.204,.044+.008*(z>0),z*.035),(.176,.058+.012*(z>0),z*.120),.027,.024,k=.010,col='face'))
        s.both(lambda z: s.ell((-.04,.03,z*.185),(.045,.055,.022),(0,z*20,0), k=.02, col='skin'))
        s.at('neck'); s.both(lambda z: [s.cone((-.02-.06*i,-.10-.02*i,z*.18),(-.06-.09*i,-.27+.02*i,z*(.22+.01*i)),.065,.01,k=.04) for i in range(3)])
        s.at('head').cone((.150,.105,-.105),(.205,.00,-.128),.010,.007,k=.008,col='scar'); s.cone((.150,.112,.100),(.205,.012,.128),.010,.007,k=.008,col='scar')
    s.at('neck').cone((.40,1.42,0),(.72,1.46,0),.30,.24,k=.12)
    r = np.random.default_rng(4)
    for i in range(26):
        t = r.uniform(0, 1); z = r.choice([-1, 1]); x = .42-1.05*t; y = 1.62-.62*t+r.uniform(-.03,.03); zz = z*r.uniform(.05,.36); y -= (abs(zz)/.42)**2*.16
        s.at('chest' if x > -.05 else 'spine' if x > -.4 else 'hips').cone((x,y-.03,zz),(x-r.uniform(.22,.34),y-.0-r.uniform(.0,.08),zz*1.2),.085,.008,k=.03,col='silver' if t > .38 else 'fur')
    def pat(s, V, N, C):
        g = smooth(.08,-.32, V[:,0]+.10*noise3(V, 3.2, 5)) * smooth(.62,.98, V[:,1]+.07*noise3(V, 4, 2)) * smooth(.60,.40, np.abs(V[:,2]))
        C = C*(1-g[:,None]*.85)+s.pal['silver']*g[:,None]*.85; d = smooth(.40,.0, V[:,1])*.35; return C*(1-d[:,None])+hexc('#7a5238')*d[:,None]
    s.J = J; s.parent = dict(hips=None, spine='hips', chest='spine', neck='chest', head='neck', jaw='head')
    for q in 'RL': s.parent.update({f'arm{q}':'chest', f'fore{q}':f'arm{q}', f'hand{q}':f'fore{q}', f'thigh{q}':'hips', f'shin{q}':f'thigh{q}', f'foot{q}':f'shin{q}'})
    s.height = 19.5; s.top = 1.95; s.head = '.66,1.22,1.7'; s.sig = .075
    return s.build(.0115).paint(pattern=pat, dab=.085, clump=.105, clump_h=.042, furry=('fur','silver','mid'))

def tiger():
    s = Body(dict(fur='#d9711c', white='#f1e3c8', dark='#17120f', claw='#d8c497', nose='#c2675a', gum='#3d1417', tongue='#c4605c', stripe='#1c1412', scar='#f0c9a8'))
    J = dict(hips=(-.72,.92,0), spine=(-.40,.92,0), chest=(.10,.88,0), neck=(.52,1.00,0), head=(.88,1.00,0), jaw=(.98,.90,0))
    s.tag = 'body'; s.at('hips').cone((-.86,.92,0),(-.45,.90,0),.27,.285,k=.14); s.at('spine').cone((-.45,.90,0),(.02,.84,0),.285,.315,k=.14); s.at('chest').cone((.02,.84,0),(.42,.86,0),.315,.34,k=.14)
    s.at('spine').ell((-.16,.71,0),(.38,.19,.215), k=.12); s.at('chest').ell((.46,.72,0),(.26,.28,.25), k=.12)
    for z in (1,-1): s.at(side('arm',z)).ell((.40,1.10,z*.19),(.21,.24,.13),(0,0,-28), k=.09)
    s.at('neck').cone((.48,.96,0),(.82,.98,0),.28,.215,k=.13); r = np.random.default_rng(3)
    for i in range(12): z = r.uniform(-.16,.16); x = r.uniform(.45,.80); s.at('chest' if x < .6 else 'neck').cone((x,.72,z),(x-.10,.50+r.uniform(-.03,.05),z*1.2),.075,.008, k=.03, col='white')
    for z in (1,-1):
        s.tag = 'leg'; q = side('',z); sh, el, wr, pw = (.44,.92,z*.24), (.34,.53,z*.29), (.50,.23,z*.30), (.56,.10,z*.30)
        J['arm'+q], J['fore'+q], J['hand'+q] = sh, el, wr
        s.at('arm'+q).cone((.46,.86,z*.255),el,.215,.150,k=.07); s.at('fore'+q).cone(el,wr,.150,.112,k=.07); s.at('hand'+q).cone(wr,pw,.112,.095,k=.07); paw(s, pw, 1.28, True)
        hp, kn, hk, ft = (-.78,.88,z*.17), (-.54,.53,z*.25), (-.92,.31,z*.25), (-.85,.10,z*.25); J['thigh'+q], J['shin'+q], J['hock'+q], J['foot'+q] = hp, kn, hk, ft
        s.at('thigh'+q).cone((-.80,.86,z*.19),kn,.24,.155,k=.07); s.ell((-.77,.78,z*.185),(.27,.30,.17),(0,0,-16), k=.10); s.at('shin'+q).cone(kn,hk,.155,.082,k=.07); s.at('hock'+q).cone(hk,ft,.082,.078,k=.05); s.at('foot'+q); paw(s, ft, 1.12, False)
    s.tag = 'tail'; T = [(-1.04,.98,0,.085),(-1.30,.90,0,.078),(-1.55,.90,0,.073),(-1.76,1.02,0,.070),(-1.88,1.24,0,.068),(-1.86,1.46,0,.052)]
    for i, (p, q) in enumerate(zip(T, T[1:])): J[f'tail{i+1}'] = p[:3]; s.at(f'tail{i+1}').cone(p[:3], q[:3], p[3], q[3], k=.05)
    s.at('head'); n = len(s.ops)
    with s.frame((1.02,.98,0),(0,0,-6),1.18): s.mark('head'); cats.cat_head(s, dict(iris='#e9b92e', ruff=5, g=1, ear=.9)); R, t0, k0 = s.stack[-1]
    # lower jaw, tongue and lower canines (by position in the head's space) move with the jaw bone
    for o in s.ops[n:]:
        c = o['c'] if 'c' in o else (o['a']+o['b'])/2; l = (np.array(c)-t0) @ R/k0
        if o['op'] == 'add' and l[1] < -.128 and l[0] > .05 and abs(l[2]) < .045 and not (o['col'] == 'claw' and l[0] > .27): o['bone'] = 'jaw'
    def pat(s, V, N, C):
        W = sum(s.tw.values())+1e-9; w = {k: v/W for k, v in s.tw.items()}; n = noise3(V, 2.2, 7); n2 = noise3(V, 5, 8); x, y, z = V.T; mixc = cats.mixc
        belly = smooth(.66,.50, y+.04*n)*w['body']; inner = smooth(.10,-.25, N[:,2]*np.sign(z))*w['leg']*smooth(.75,.5,y); C = mixc(C, s.pal['white'], np.clip(belly+inner*.8, 0, 1))
        deep = smooth(.8,1.15,y+.06*n)*w['body']; C = mixc(C, hexc('#b84d12'), deep*.7)
        u = x*4.1+.55*n+.30*n2-.35*np.abs(z)+.25*(y-.8); b = np.abs((u % 1)-.5)*2; wid = .30+.24*smooth(.55,1.1,y)+.14*n2; st = smooth(1-wid,1-wid+.10,b)*smooth(-.75,-.35,n+.5*n2)*w['body']*smooth(.50,.66,y)
        u = y*7.5+.5*n+.3*n2; b = np.abs((u % 1)-.5)*2; wid = .36+.18*n2; st = np.maximum(st, smooth(1-wid,1-wid+.12,b)*w['leg']*smooth(.20,.34,y)*smooth(-.6,.3,-N[:,0]+.6*np.abs(N[:,2])))
        d = np.hypot(np.hypot(x+1.06,y-.98),z); st = np.maximum(st, smooth(.50,.62,np.abs(((d*3.6) % 1)-.5)*2)*w['tail']*(x < -1.05)); st = np.maximum(st, smooth(1.30,1.38,y)*w['tail']*(x < -1.5))
        H = s.local('head', V); hx, hy, hz = H.T; hw = w['head']; az = np.abs(hz)
        st = np.maximum(st, hw*smooth(.13,.18,hy)*smooth(.12,-.02,hx-.02)*smooth(.45,.62,np.abs(((hx*9+az*5+.3*n2) % 1)-.5)*2)*smooth(.16,.11,az))
        st = np.maximum(st, hw*smooth(.12,.15,az)*smooth(.10,.02,hx)*smooth(.10,.05,hy)*smooth(.52,.68,np.abs(((hx*7.5-hy*3.5+.35*n2) % 1)-.5)*2))
        es = smooth(.052,.030,np.hypot(hy-.125,(az-.085)*.9))*smooth(.05,.10,hx)*hw; C = mixc(C, s.pal['white'], es)
        st = np.maximum(st, hw*smooth(.062,.050,np.hypot(np.hypot(hx-.150,hy-.045),(az-.095)))*.9); earb = hw*smooth(.21,.25,hy)*smooth(.02,-.02,hx+.05)*smooth(.2,-.2,N[:,0]); st = np.maximum(st, earb*.95)
        # the mark: an old scar straight through the cheek stripes, both sides so it shows whichever way it faces
        sc = smooth(.013,.006,np.abs(hy+.02+(hx-.02)*.9))*smooth(.13,.10,np.abs(hx-.02))*smooth(.11,.13,az)*hw; st = st*(1-smooth(.034,.020,np.abs(hy+.02+(hx-.02)*.9))*smooth(.14,.11,np.abs(hx-.02))*(az > .11)*hw)
        return mixc(mixc(C, s.pal['stripe'], np.clip(st, 0, 1)), s.pal['scar'], sc)
    s.J = J; s.parent = dict(hips=None, spine='hips', chest='spine', neck='chest', head='neck', jaw='head', tail1='hips', tail2='tail1', tail3='tail2', tail4='tail3', tail5='tail4')
    for q in 'RL': s.parent.update({'arm'+q:'chest', 'fore'+q:'arm'+q, 'hand'+q:'fore'+q, 'thigh'+q:'hips', 'shin'+q:'thigh'+q, 'hock'+q:'shin'+q, 'foot'+q:'hock'+q})
    s.height = 14.0; s.top = 1.42; s.head = '.84,.70,1.6'; s.sig = .06
    return s.build(.0098).paint(pattern=pat, dab=.07, clump=.075, clump_h=.018, chisel=.5, furry=('fur','white'))

def paw(s, p, q, claw):
    with s.frame(p, (0,0,0), q):
        s.ell((.05,-.035,0),(.125,.070,.105), k=.05)
        for i in range(4):
            zz = (i-1.5)*.054; e = .012*(1.5-abs(i-1.5)); s.ell((.145+e,-.045,zz),(.060,.050,.036), k=.018)
            if claw: s.cone((.185+e,-.045,zz),(.245+e,-.085,zz),.016,.003, k=.006, col='claw')

if __name__ == '__main__':
    import pickle
    import importlib
    n = sys.argv[1]; s = next(getattr(m, n) for m in map(importlib.import_module, ('bodies','bodies_quad','bodies_biped','bodies_guests')) if hasattr(m, n))(); s.save(f'mesh/{n}.npz')
    ops = [{k: v for k, v in o.items() if k in ('t','c','R','r','a','b','ra','rb','flat','rd','bone','op')} for o in s.ops]
    pickle.dump(dict(ops=ops, J=s.J, parent=s.parent, eyes=s.eyes, height=s.height, top=s.top, head=s.head, sig=s.sig, V=s.V, F=s.F, N=s.Ns, C=s.C, fix=getattr(s, 'fix', None), wires=[(*w, b) for w, b in zip(getattr(s, 'wires', []), getattr(s, 'wb', []))]), open(f'mesh/{n}.pkl', 'wb')); print(n, len(s.V), 'verts', s.V.min(0), s.V.max(0))
