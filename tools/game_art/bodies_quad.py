"""Four-legged fighters in a symmetric neutral stance: puma, rhino, crocodile, wolverine, grizzly.
Shapes and paint follow the approved concepts; marks sit on both flanks, because a fighter turns around."""
from bodies import *
from beasts import bear_head
from cats import mixc
Q = lambda z: 'R' if z > 0 else 'L'
def seat(s, n, frame, test):
    """Hands shapes added since op n to the jaw bone where test(position in the head's frame, op) says so."""
    R, t, k = frame
    for o in s.ops[n:]:
        c = o['c'] if 'c' in o else (o['a']+o['b'])/2
        if o['op'] == 'add' and test((np.array(c)-t) @ R/k, o): o['bone'] = 'jaw'
def pads(s, p, q, n=5, claw=.12, toe=1.0, col='pad', r=(0,0,0)):
    with s.frame(p, r, q):
        s.ell((.05,-.03,0),(.125,.070,.110), k=.05, col=col)
        for i in range(n):
            o = i-(n-1)/2; zz = o*.20/n*1.15; e = -.012*abs(o); s.ell((.150+e,-.040,zz),(.060*toe,.046,.150/n), k=.016, col=col)
            if claw: s.chain([(.190+e,-.030,zz,.018),(.190+e+claw*.6,-.030-claw*.10,zz,.014),(.190+e+claw,-.030-claw*.35,zz,.003)], k=.005, col='claw')
def legs(s, J, z, sh, el, wr, r, hp, kn, an, q, hk=None, k=.07):
    """Upper and lower limbs with their joints; r and q hold the radii from top to bottom."""
    b = Q(z); m = lambda p: (p[0], p[1], p[2]*z); J['arm'+b], J['fore'+b], J['hand'+b] = m(sh), m(el), m(wr)
    s.at('arm'+b).cone(m(sh), m(el), r[0], r[1], k=k); s.at('fore'+b).cone(m(el), m(wr), r[1], r[2], k=k); J['thigh'+b], J['shin'+b] = m(hp), m(kn); s.at('thigh'+b).cone(m(hp), m(kn), q[0], q[1], k=k)
    if hk: J['hock'+b], J['foot'+b] = m(hk), m(an); s.at('shin'+b).cone(m(kn), m(hk), q[1], q[2], k=k); s.at('hock'+b).cone(m(hk), m(an), q[2], q[3], k=k*.7)
    else: J['foot'+b] = m(an); s.at('shin'+b).cone(m(kn), m(an), q[1], q[2], k=k)
def tail(s, J, T, k=.05, **a):
    for i, (p, q) in enumerate(zip(T, T[1:])): J[f'tail{i+1}'] = p[:3]; s.at(f'tail{i+1}').cone(p[:3], q[:3], p[3], q[3], k=k, **a)
def finish(s, J, tails, hock, height, top, head, sig=.06):
    s.J = J; s.parent = dict(hips=None, spine='hips', chest='spine', neck='chest', head='neck', jaw='head'); [s.parent.update({f'tail{i+1}': f'tail{i}' if i else 'hips'}) for i in range(tails)]
    for q in 'RL': s.parent.update({'arm'+q:'chest', 'fore'+q:'arm'+q, 'hand'+q:'fore'+q, 'thigh'+q:'hips', 'shin'+q:'thigh'+q, **({'hock'+q:'shin'+q, 'foot'+q:'hock'+q} if hock else {'foot'+q:'shin'+q})})
    s.height, s.top, s.head, s.sig = height, top, head, sig
def lip(s, V, C):
    """Keeps the tongue's pink off the outside of the lower jaw."""
    x, y, z = s.local('head', V).T; return mixc(C, s.pal['muzzle']*.92, np.maximum(smooth(-.165,-.185,y+.16*x), smooth(.042,.058,np.abs(z))*smooth(-.13,-.15,y+.10*x))*smooth(-.02,.04,x)*smooth(.10,.08,np.abs(z))*smooth(-.36,-.33,y)*(1-np.clip(s.reg['claw'],0,1)))
rake = lambda u, v, n=3, gap=.055, w=.016, L=.12: [smooth(w, w*.4, np.abs(u+gap*(i-(n-1)/2)))*smooth(L, L*.7, np.abs(v)) for i in range(n)]

def puma():
    s = Body(dict(fur='#c08a52', white='#f0e0c6', dark='#1c1512', claw='#d8c497', nose='#b5695c', gum='#3d1417', tongue='#c4605c', tip='#2a1c15'))
    J = dict(hips=(-.62,.84,0), spine=(-.34,.86,0), chest=(.06,.80,0), neck=(.42,.86,0), head=(.74,.92,0), jaw=(.84,.85,0)); s.tag = 'body'
    s.at('hips').cone((-.74,.86,0),(-.38,.87,0),.215,.195,k=.12); s.at('spine').cone((-.38,.87,0),(.02,.80,0),.195,.215,k=.12); s.at('chest').cone((.02,.80,0),(.36,.78,0),.215,.24,k=.12); s.ell((.38,.66,0),(.20,.20,.18), k=.10)
    s.at('neck').cone((.42,.86,0),(.72,.90,0),.195,.145,k=.11)
    for z in (1,-1):
        s.tag = 'body'; s.at('arm'+Q(z)).ell((.34,.98,z*.155),(.16,.19,.095),(0,0,-28), k=.08); s.tag = 'leg'
        legs(s, J, z, (.37,.82,.19),(.27,.49,.225),(.42,.215,.23),(.165,.112,.082),(-.68,.82,.15),(-.42,.50,.205),(-.74,.09,.205),(.21,.140,.074,.068), hk=(-.81,.29,.205))
        s.at('thigh'+Q(z)).ell((-.65,.75,z*.15),(.25,.28,.145),(0,0,-22), k=.09); s.at('hand'+Q(z)).cone((.42,.215,z*.23),(.47,.09,z*.23),.082,.074,k=.06); paw(s,(.47,.09,z*.23),1.05,True); s.at('foot'+Q(z)); paw(s,(-.74,.09,z*.205),.97,False)
    s.tag = 'tail'; tail(s, J, [(-.90,.92,0,.068),(-1.16,.82,0,.063),(-1.42,.76,0,.064),(-1.68,.82,0,.069),(-1.88,.98,0,.072),(-1.96,1.20,0,.058)]); s.at('head'); n = len(s.ops)
    with s.frame((.90,.935,0),(0,0,-5),.96): s.mark('head'); cats.cat_head(s, dict(iris='#9fbf4a', ruff=0, g=.7, ear=1.05)); fr = s.stack[-1]
    seat(s, n, fr, lambda l, o: l[1] < -.128 and l[0] > .05 and abs(l[2]) < .045 and not (o['col'] == 'claw' and l[0] > .27))
    def pat(s, V, N, C):
        W = sum(s.tw.values())+1e-9; w = {k: v/W for k, v in s.tw.items()}; n = noise3(V, 2.2, 7); n2 = noise3(V, 5, 8); x, y, z = V.T; az = np.abs(z)
        C = mixc(C, s.pal['white'], np.clip(smooth(.1,-.6, N[:,1]+.2*n)*w['body'], 0, 1)*.9); C = mixc(C, hexc('#8a5a30'), smooth(.35,.95,N[:,1]+.2*n)*w['body']*.6); C = mixc(C, s.pal['tip'], smooth(1.04,1.10,y+.03*n2)*w['tail']*(x < -1.6))
        for m in rake((x-.33)*.55+(y-.82), x-.33): C = mixc(C, hexc('#f0cfae'), m*smooth(.05,.1,az)*(w['body']+w['leg']))
        H = s.local('head', V); hx, hy, hz = H.T; az = np.abs(hz); hw = w['head']; m = smooth(.05,.03,np.abs(np.hypot(hx-.235,hy+.03)-.125))*smooth(.03,.055,az)*smooth(-.10,-.05,hy)*smooth(.02,-.01,hy); C = mixc(C, s.pal['tip'], m*hw*.9)
        C = mixc(C, s.pal['tip'], hw*smooth(.058,.046,np.hypot(np.hypot(hx-.150,hy-.045),(az-.095)))*.85); return mixc(C, s.pal['tip'], hw*smooth(.20,.25,hy)*smooth(.2,-.2,N[:,0])*.8)
    finish(s, J, 5, True, 12.4, 1.20, '.74,.70,1.6', .055); return s.build(.0085).paint(pattern=pat, dab=.06, clump=.06, clump_h=.010, chisel=.55, furry=('fur','white'))

def rhino():
    s = Body(dict(fur='#7d7a78', horn='#cbb893', hornd='#6a5847', dark='#1d1918', mud='#8a5a38', nail='#c9bda2', crease='#4b4647', bird='#7a5a3a', beak='#e8502c'))
    J = dict(hips=(-.50,1.02,0), spine=(-.18,1.0,0), chest=(.14,1.02,0), neck=(.46,1.10,0), head=(.82,1.02,0), jaw=(.92,.88,0))
    s.at('hips').cone((-.62,1.02,0),(-.18,.97,0),.47,.54,k=.20); s.at('spine').ell((-.16,.94,0),(.40,.52,.54), k=.18); s.at('chest').cone((-.06,.98,0),(.34,1.02,0),.54,.50,k=.20); s.ell((.26,1.36,0),(.34,.25,.27), k=.16); s.at('hips').ell((-.58,1.26,0),(.30,.21,.31), k=.14); s.at('neck').cone((.44,1.10,0),(.80,1.00,0),.42,.31,k=.14)
    for z in (1,-1):
        legs(s, J, z, (.36,.92,.32),(.31,.52,.38),(.39,.23,.385),(.27,.20,.160),(-.56,.84,.32),(-.38,.54,.375),(-.62,.12,.375),(.27,.185,.150,.155), hk=(-.68,.31,.375), k=.10); s.at('thigh'+Q(z)).ell((-.58,.92,z*.27),(.31,.40,.24), k=.12)
        s.at('hand'+Q(z)).cone((.39,.23,z*.385),(.41,.13,z*.385),.160,.168,k=.08)
        for b, x in (('hand',.41),('foot',-.62)):
            s.at(b+Q(z)); s.ell((x+.01,.075,z*.382),(.165,.075,.165), k=.05)
            for i in range(3): s.ell((x+.11-.03*abs(i-1),.075,z*.382+(i-1)*.105),(.080,.075,.058), k=.02, col='nail')
    tail(s, J, [(-1.02,1.24,0,.058),(-1.14,1.04,0,.040),(-1.18,.84,0,.036),(-1.20,.66,0,.034)], k=.03); s.at('tail3').cone((-1.18,.82,0),(-1.22,.60,0),.056,.012, k=.02, col='dark')
    for pts in ([(.16,1.62,.10),(.10,1.38,.48),(.08,1.03,.58),(.14,.68,.50)],[(-.34,1.48,.16),(-.32,1.22,.52),(-.30,.93,.58),(-.32,.66,.52)]): s.both(lambda z: s.chain([(a,b,c*z,.010) for a,b,c in pts], k=.050, col='crease', op='cut'))
    s.at('head'); n = len(s.ops)
    with s.frame((.98,.96,0),(0,0,-18),1.16):
        s.ell((-.04,.08,0),(.24,.20,.21), k=.10); s.ell((-.04,-.08,0),(.24,.16,.20), k=.08); s.chain([(.06,.03,0,.200),(.28,-.03,0,.150),(.46,-.04,0,.140)], k=.08); s.ell((.52,.02,0),(.12,.10,.14), k=.05); s.cone((.55,-.07,0),(.60,-.125,0),.060,.026, k=.04)
        s.at('jaw').cone((.14,-.17,0),(.47,-.185,0),.080,.058, k=.018); s.at('head')
        for z in (1,-1): s.chain([(.62,-.135,z*.03,.010),(.46,-.118,z*.13,.012),(.30,-.10,z*.17,.008)], k=.014, col='dark', op='cut'); s.ell((.575,.010,z*.090),(.032,.024,.024), k=.014, col='dark', op='cut')
        s.cone((.50,.08,0),(.52,.12,0),.115,.100,k=.03,col='hornd'); s.chain([(.51,.12,0,.098),(.585,.32,0,.066),(.600,.54,.0,.036),(.575,.72,0,.007)], k=.03, col='horn'); s.chain([(.25,.12,0,.090),(.285,.25,0,.066)], k=.03, col='horn'); s.ell((.30,.335,.02),(.09,.05,.09),(20,0,25), k=.006, col='hornd', op='cut')
        for z in (1,-1):
            s.ell((.170,.075,z*.158),(.034,.032,.034), k=.02, col='dark', op='cut'); s.eye((.160,.073,z*.146),.036,(.8,-.05,z*.75),'#a5622a', psize=.38); s.cone((.215,.098,z*.130),(.115,.112,z*.170),.028,.026, k=.014); s.cone((.215,.035,z*.140),(.120,.030,z*.170),.018,.017, k=.014)
            with s.frame((-.16,.22,z*.14),(z*28,z*30,14)): s.chain([(0,-.04,0,.045),(0,.08,0,.072),(.01,.20,0,.022)], k=.03, flat=((1,0,0),.6)); s.ell((.045,.09,0),(.028,.075,.040), k=.012, col='crease', op='cut')
    s.at('spine')
    with s.frame((-.24,1.50,.0),(0,0,0),1.05):
        s.ell((0,.075,0),(.085,.055,.052),(0,0,24), k=.03, col='bird'); s.ell((.065,.135,0),(.044,.042,.040), k=.02, col='bird'); s.cone((.10,.132,0),(.150,.122,0),.018,.005, k=.006, col='beak'); s.cone((-.06,.05,0),(-.17,.03,0),.030,.014, k=.02, col='bird'); [s.eye((.078,.146,z*.026),.012,(.5,0,z),'#f2c12e') for z in (1,-1)]
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 2.5, 2); n2 = noise3(V, 8, 3); body = np.clip(s.reg['fur'], 0, 1)*(1-np.clip(s.reg['bird']+s.reg['horn'], 0, 1)); C = mixc(C, s.pal['mud'], smooth(.75,.35,y+.25*n)*.80*body); C = mixc(C, hexc('#a8a29b'), smooth(.45,1,N[:,1]+.4*n)*.45*body); return C*(1+.10*n2*body)[:, None]
    finish(s, J, 3, True, 17.6, 1.66, '.86,.80,1.45', .085); return s.build(.0115).paint(pattern=pat, dab=.095, chisel=.95, chisel_size=.21, dab_n=.8, furry=())

def croc():
    s = Body(dict(fur='#666043', belly='#d8c38c', dark='#1b1a12', scute='#46432c', claw='#c9b182', gum='#8c3a3a', tongue='#d98a7a', tooth='#efe2c4', pad='#565236'))
    J = dict(hips=(-.58,.52,0), spine=(-.26,.53,0), chest=(.06,.54,0), neck=(.34,.58,0), head=(.50,.60,0), jaw=(.52,.565,0)); fl = dict(k=.12, flat=((0,1,0),.90))
    s.at('hips').cone((-.72,.50,0),(-.36,.52,0),.225,.285,**fl); s.at('spine').cone((-.36,.52,0),(-.06,.53,0),.285,.300,**fl); s.at('chest').cone((-.06,.53,0),(.28,.56,0),.300,.245,**fl); s.at('neck').cone((.28,.56,0),(.50,.60,0),.235,.190,**fl); s.at('spine').ell((-.22,.38,0),(.50,.14,.24), k=.08, col='belly')
    T = [(-.74,.50,0,.215),(-1.00,.42,0,.175),(-1.26,.38,0,.140),(-1.50,.42,0,.105),(-1.70,.55,0,.066),(-1.82,.74,0,.014)]; tail(s, J, T, k=.07, flat=((0,0,1),.8))
    for z in (1,-1):
        legs(s, J, z, (.18,.46,.20),(.10,.34,.42),(.20,.10,.44),(.125,.095,.070),(-.60,.46,.20),(-.42,.36,.43),(-.62,.10,.44),(.145,.112,.075), k=.06)
        s.at('hand'+Q(z)); pads(s,(.20,.10,z*.44),1.10,4,.10,col='pad',r=(0,-z*14,0)); s.at('foot'+Q(z)); pads(s,(-.62,.10,z*.44),1.16,4,.10,col='pad',r=(0,-z*14,0))
    with s.frame((.52,.61,0),(0,0,2),1.10):
        s.at('head').ell((-.04,.0,0),(.22,.14,.20), k=.08)
        with s.frame((0,.035,0),(0,0,7)):
            s.chain([(.04,.05,0,.170),(.30,.03,0,.118),(.58,.03,0,.090),(.74,.045,0,.098)], k=.06, flat=((0,1,0),.62))
            for z in (1,-1): s.ell((.775,.095,z*.036),(.036,.028,.030), k=.02); s.ell((.795,.112,z*.036),(.014,.014,.012), k=.006, col='dark', op='cut'); s.ell((.06,.150,z*.105),(.085,.062,.056), k=.03); s.eye((.092,.156,z*.132),.046,(.75,.0,z*.75),'#d8b832', pupil='slit'); s.cone((.150,.196,z*.100),(.02,.212,z*.140),.020,.024, k=.010)
            s.ell((.40,-.045,0),(.38,.030,.080), k=.012, col='gum', op='cut')
            for i in range(9):
                if i == 5: continue                                                                      # the mark: a gap where a tooth was knocked out
                s.both(lambda z: s.cone((.14+.074*i,-.005,z*(.112-.030*np.sin(i*.55)-.004*i)),(.145+.074*i,-.075-.030*(i%3==1),z*(.118-.030*np.sin(i*.55)-.004*i)),.020,.004, k=.005, col='tooth'))
        s.at('jaw')
        with s.frame((0,-.05,0),(0,0,-11)):
            s.chain([(-.02,-.02,0,.145),(.30,-.02,0,.100),(.56,-.01,0,.074),(.70,.0,0,.070)], k=.05, col='belly', flat=((0,1,0),.60)); s.ell((.36,.045,0),(.34,.030,.070), k=.012, col='gum', op='cut'); s.ell((.30,.018,0),(.26,.026,.050), k=.01, col='tongue')
            for i in range(8): s.both(lambda z: s.cone((.18+.072*i,.022,z*(.092-.022*np.sin(i*.6)-.003*i)),(.18+.072*i,.075+.026*(i%3==2),z*(.098-.022*np.sin(i*.6)-.003*i)),.018,.004, k=.005, col='tooth'))
    for i in range(10):
        x = .30-.115*i; y = .795-.016*abs(i-4)*.6-.012*max(0,i-7)*1.6; s.at('chest' if x > .0 else 'spine' if x > -.36 else 'hips')
        for z, q in ((.062,1),(-.062,1),(.165,.8),(-.165,.8)): s.cone((x,y-.045-(abs(z) > .1)*.05,z),(x-.06,y+.045*q-(abs(z) > .1)*.05,z*1.08),.048,.008, k=.014, col='scute')
    for j, (a, b) in enumerate(zip(T, T[1:])):
        s.at(f'tail{j+1}')
        for t in (.1,.45,.8): p = np.array(a)*(1-t)+np.array(b)*t; d = np.array(b[:3])-np.array(a[:3]); d /= np.linalg.norm(d); up = np.array([d[1],-d[0],0]); s.cone(p[:3]+up*p[3]*.8, p[:3]+up*(p[3]+.10)+d*.05, .045*min(1,p[3]/.1+.25), .006, k=.014, col='scute')
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 3, 2); f = np.clip(s.reg['fur']+s.reg['scute'], 0, 1)*(1-np.clip(s.reg['tooth']+s.reg['gum']+s.reg['tongue'], 0, 1)); C = mixc(C, hexc('#33301e'), smooth(.45,.7,np.abs(((x*3.1+.5*n) % 1)-.5)*2)*.65*f*smooth(-.4,.3,N[:,1])); C = mixc(C, hexc('#9a9358'), smooth(.3,.9,N[:,1]+.5*n)*.4*f); return mixc(C, s.pal['belly'], smooth(-.1,-.7,N[:,1])*.8*f)
    finish(s, J, 5, False, 10.6, .92, '.52,.46,1.5', .05); return s.build(.0095).paint(pattern=pat, dab=.06, chisel=.8, chisel_size=.12, clump=.055, clump_h=.014, dab_n=.7, stretch=1.6, furry=('fur',))

def wolverine():
    s = Body(dict(fur='#4a2e20', pale='#d9a766', muzzle='#6b4a38', dark='#120d0c', pad='#22150f', claw='#cdb585', gum='#4a151a', tongue='#cf6460'))
    J = dict(hips=(-.44,.54,0), spine=(-.20,.59,0), chest=(.10,.57,0), neck=(.38,.58,0), head=(.60,.63,0), jaw=(.68,.55,0))
    s.at('hips').cone((-.52,.53,0),(-.24,.59,0),.245,.25,k=.12); s.at('spine').cone((-.24,.59,0),(.02,.58,0),.25,.25,k=.12); s.at('chest').cone((.02,.58,0),(.36,.53,0),.25,.235,k=.12); s.at('neck').cone((.36,.56,0),(.60,.61,0),.205,.17,k=.09)
    for z in (1,-1):
        legs(s, J, z, (.32,.50,.20),(.24,.29,.265),(.33,.105,.27),(.16,.118,.086),(-.48,.46,.18),(-.27,.30,.25),(-.50,.095,.25),(.175,.118,.078), k=.06); s.at('thigh'+Q(z)).ell((-.48,.46,z*.18),(.22,.23,.13), k=.08)
        s.at('hand'+Q(z)); pads(s,(.33,.10,z*.27),1.34,5,.17,r=(0,-z*8,0)); s.at('foot'+Q(z)); pads(s,(-.50,.09,z*.25),1.16,5,.12)
    tail(s, J, [(-.70,.62,0,.09),(-.92,.70,0,.14),(-1.14,.79,0,.13),(-1.34,.92,0,.03)], k=.06); s.at('head'); n = len(s.ops)
    with s.frame((.72,.655,0),(0,0,-1),1.0): s.mark('head'); bear_head(s, .75, .82, iris='#f0b83c', long=.88, eye=.036, brow=.8); fr = s.stack[-1]
    seat(s, n, fr, lambda l, o: l[1] < -.145 and l[0] > .05 and abs(l[2]) < .05 and o['col'] in ('muzzle','tongue','claw')); g = np.random.default_rng(5)
    for i in range(44):
        x, a = g.uniform(-.72,.42), g.uniform(-1.7,1.7); d = np.array([-1,-.15-.35*abs(np.sin(a)),.45*np.sin(a)]); d /= np.linalg.norm(d); p = np.array([x,.565+.20*np.cos(a),.20*np.sin(a)]); s.at('chest' if x > .06 else 'spine' if x > -.22 else 'hips').cone(p, p+d*.20*g.uniform(.75,1.25), .07,.008,k=.03)
    for i in range(18):
        x, a = g.uniform(-1.22,-.74), g.uniform(0,6.3); d = np.array([-1,.1+.5*np.cos(a),.6*np.sin(a)]); d /= np.linalg.norm(d); p = np.array([x,.70-(x+.92)*.40+.07*np.cos(a),.07*np.sin(a)]); s.at('tail1' if x > -.92 else 'tail2' if x > -1.14 else 'tail3').cone(p, p+d*.22*g.uniform(.75,1.25), .06,.008,k=.03)
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 4, 2); ok = 1-np.clip(s.reg['claw']+s.reg['gum']+s.reg['dark']+s.reg['tongue'], 0, 1); yc = .60+.05*n+.22*smooth(-.74,-1.24,x); C = mixc(C, s.pal['pale'], smooth(.115,.055,np.abs(y-yc))*smooth(.34,.10,x)*smooth(.05,.12,np.abs(z)+.2*(x < -.75))*ok*.95)
        H = s.local('head', V); C = mixc(C, s.pal['pale'], smooth(.05,.02,np.abs(H[:,1]-.155-.02*n))*smooth(.02,.10,H[:,0]+.06)*smooth(.03,.06,np.abs(H[:,2]))*ok*.85); C = lip(s, V, C); return mixc(C, s.pal['pale'], smooth(.11,.05,np.hypot(x-.40,y-.36))*.8*ok*(np.abs(z) < .16))
    finish(s, J, 3, False, 10.6, .92, '.62,.50,1.6', .05); return s.build(.0075).paint(pattern=pat, dab=.06, clump=.085, clump_h=.036, furry=('fur','muzzle'))

def grizzly():
    s = Body(dict(fur='#6e4326', tip='#c39a66', muzzle='#a97b50', dark='#1a1311', pad='#4a2d1c', claw='#c9b182', gum='#3d1417', tongue='#c4605c', scar='#dba98a'))
    J = dict(hips=(-.58,.92,0), spine=(-.28,.94,0), chest=(.10,.98,0), neck=(.48,1.12,0), head=(.82,1.12,0), jaw=(.92,1.02,0))
    s.at('hips').cone((-.70,.90,0),(-.32,.91,0),.39,.41,k=.16); s.at('spine').cone((-.32,.91,0),(.04,.93,0),.41,.44,k=.16); s.at('chest').cone((.04,.93,0),(.40,.98,0),.44,.40,k=.16); s.ell((.20,1.33,0),(.32,.24,.28),(0,0,-6), k=.14); s.at('spine').ell((-.18,.68,0),(.44,.24,.32), k=.12); s.at('neck').cone((.46,1.12,0),(.82,1.10,0),.33,.25,k=.12)
    for z in (1,-1):
        legs(s, J, z, (.40,.98,.33),(.30,.56,.385),(.42,.17,.39),(.25,.195,.145),(-.62,.82,.26),(-.34,.50,.35),(-.62,.13,.35),(.27,.195,.135), k=.09); s.at('arm'+Q(z)).ell((.36,1.06,z*.30),(.24,.30,.20), k=.10); s.at('thigh'+Q(z)).ell((-.62,.76,z*.26),(.30,.33,.21),(0,0,-14), k=.10)
        s.at('hand'+Q(z)); pads(s,(.42,.12,z*.39),1.56,5,.15,r=(0,-z*6,0)); s.at('foot'+Q(z)); pads(s,(-.62,.11,z*.35),1.50,5,.09,r=(0,-z*8,0))
        for b, e, w in (('arm',(.40,.92),(.30,.56)),('fore',(.30,.56),(.42,.2))):
            for t in (.2,.6): p = np.array([e[0]*(1-t)+w[0]*t-.10, e[1]*(1-t)+w[1]*t, z*.40]); s.at(b+Q(z)).cone(p, p+[-.12,-.22,z*.03], .085,.010, k=.03)
    tail(s, J, [(-1.04,1.00,0,.10),(-1.16,.94,0,.07)], k=.05); s.at('head'); n = len(s.ops)
    with s.frame((.97,1.12,0),(0,0,-3),1.28): s.mark('head'); bear_head(s, 1); fr = s.stack[-1]
    seat(s, n, fr, lambda l, o: l[1] < -.15 and l[0] > .05 and abs(l[2]) < .05 and o['col'] in ('muzzle','tongue','claw')); g = np.random.default_rng(2)
    for i in range(46):
        x, a = g.uniform(-.95,.50), g.uniform(-2.1,2.1); d = np.array([-.8,-.55-.3*abs(np.sin(a)),.4*np.sin(a)]); d /= np.linalg.norm(d); p = np.array([x,.94+.36*np.cos(a),.38*np.sin(a)]); s.at('chest' if x > .08 else 'spine' if x > -.30 else 'hips').cone(p, p+d*.25*g.uniform(.75,1.25), .10,.008,k=.03)
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 3, 2); fw = 1-np.clip((s.reg['dark']+s.reg['claw']+s.reg['gum']+s.reg['pad']+s.reg['tongue']), 0, 1); C = mixc(C, s.pal['tip'], smooth(.15,.95,N[:,1]+.35*n)*smooth(.85,1.3,y)*.65*fw); C = lip(s, V, mixc(C, hexc('#4a2a18'), smooth(.6,.15,y)*.6*fw))
        for m in rake((x-.40)*.9+(y-1.02)*.35, y-1.02, gap=.085, w=.022, L=.24): C = mixc(C, s.pal['scar'], m*smooth(.10,.2,np.abs(z))*fw)      # the mark: claw scars raked down both shoulders
        return C
    finish(s, J, 1, False, 17.4, 1.60, '.84,.92,1.55', .08); return s.build(.0105).paint(pattern=pat, dab=.085, clump=.12, clump_h=.040, furry=('fur','tip'))
