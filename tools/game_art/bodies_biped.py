"""Chimpanzee, kangaroo, cassowary, eagle and cobra in a symmetric neutral stance.
Shapes and paint follow the approved concepts; marks sit on both sides, because a fighter turns around."""
from bodies_quad import *
from birds import feather, talon
TOOTH = '#efe2c4'
def kin_of(s, J, parent, height, top, head, sig): s.J, s.parent, s.height, s.top, s.head, s.sig = J, parent, height, top, head, sig

def chimp():
    s = Body(dict(fur='#2b211f', skin='#a87c62', pale='#d8ad8c', dark='#171010', pad='#4d3a35', gum='#5a1c20', tooth=TOOTH, tongue='#c4605c', grey='#8d8078'))
    J = dict(hips=(-.44,.64,0), spine=(-.30,.78,0), chest=(-.06,1.00,0), neck=(.24,1.26,0), head=(.38,1.36,0), jaw=(.44,1.25,0))
    s.at('hips').cone((-.46,.62,0),(-.30,.74,0),.235,.250,k=.12); s.at('spine').cone((-.30,.74,0),(-.08,.95,0),.250,.268,k=.12); s.at('chest').cone((-.08,.95,0),(.12,1.12,0),.268,.265,k=.12); s.ell((.10,1.20,0),(.21,.16,.26), k=.10); s.ell((.20,1.02,0),(.16,.21,.19), k=.06, col='pad')
    s.at('neck').cone((.18,1.24,0),(.38,1.36,0),.185,.150,k=.10)
    def hand(at, sc, z0):
        with s.frame(at, (0,0,-74), sc):
            s.ell((.06,0,0),(.10,.050,.085), k=.03, col='pad')
            for i in range(4): z = (i-1.5)*.044; s.chain([(.13,.01,z,.030),(.20,-.01,z,.031),(.17,-.075,z,.027)], k=.012, col='pad')
            s.chain([(.02,-.01,-z0*.08,.030),(.09,-.03,-z0*.105,.027),(.14,-.06,-z0*.085,.022)], k=.015, col='pad')
    for z in (1,-1):
        legs(s, J, z, (.14,1.20,.30),(.28,.74,.45),(.50,.27,.42),(.140,.112,.078),(-.44,.58,.18),(-.10,.46,.33),(-.42,.12,.34),(.180,.125,.072), k=.06)
        s.at('arm'+Q(z)).ell((.14,1.20,z*.27),(.18,.18,.14), k=.07); s.at('hand'+Q(z)); hand((.51,.23,z*.42),1.12,z); s.at('foot'+Q(z))
        s.chain([(-.46,.065,z*.34,.064),(-.24,.055,z*.36,.062)], k=.03, col='pad'); s.chain([(-.36,.05,z*.29,.036),(-.24,.035,z*.22,.030)], k=.02, col='pad')
        for i in range(4): s.cone((-.24,.05,z*.36+(i-1.5)*.038),(-.12,.035,z*.36+(i-1.5)*.05),.030,.023,k=.012,col='pad')
        s.at('shin'+Q(z)).cone((-.12,.44,z*.35),(-.30,.26,z*.39),.095,.010,k=.03); s.at('thigh'+Q(z)).cone((-.30,.56,z*.30),(-.46,.40,z*.34),.10,.010,k=.03)
        for t in (.1,.45,.8): p = np.array([.28,.74,z*.45])*(1-t)+np.array([.50,.27,z*.42])*t; s.at('fore'+Q(z)).cone(p-[.03,0,0], p+[-.10,-.15,z*.02], .070,.012,k=.07)
        for t in (.3,.75): p = np.array([.14,1.20,z*.33])*(1-t)+np.array([.28,.74,z*.45])*t; s.at('arm'+Q(z)).cone(p-[.03,0,0], p+[-.10,-.18,z*.02], .085,.014,k=.07)
    s.at('head')
    with s.frame((.44,1.40,0),(0,0,-6),1.22):
        s.mark('head'); s.ell((-.02,.04,0),(.185,.185,.170), k=.06); s.ell((.10,.03,0),(.085,.115,.125), k=.04, col='skin'); s.chain([(.145,.085,-.105,.030),(.180,.095,-.045,.036),(.176,.082,0,.030),(.180,.105,.045,.036),(.145,.100,.105,.030)], k=.02, col='skin')
        s.ell((.165,-.075,0),(.118,.088,.128), k=.04, col='pale'); s.at('jaw').ell((.140,-.165,0),(.108,.058,.105), k=.03, col='pale'); s.ell((.02,-.120,0),(.09,.06,.10), k=.05, col='skin'); s.at('head')
        s.ell((.205,-.018,0),(.040,.024,.040), k=.02, col='skin'); s.both(lambda z: s.ell((.240,-.022,z*.018),(.014,.010,.012), k=.006, col='dark', op='cut'))
        arc = [(.120,-.070,.128),(.215,-.112,.092),(.272,-.130,.034),(.272,-.130,-.034),(.215,-.112,-.092),(.120,-.070,-.128)]                                    # a grin from ear to ear
        s.chain([(*p, r) for p, r in zip(arc, (.012,.027,.031,.031,.027,.012))], k=.010, col='gum', op='cut')
        for t in np.linspace(.6,4.4,10): i = int(t); p = np.array(arc[i])*(1-t+i)+np.array(arc[i+1])*(t-i); q = p*np.array([.955,1,.94]); s.at('head').cone(q+[0,.016,0], q+[0,.001,0], .0150,.012, k=.003, col='tooth'); s.at('jaw').cone(q+[-.004,-.019,0], q+[-.004,-.007,0], .0135,.011, k=.003, col='tooth')
        s.at('head'); s.both(lambda z: s.ell((.168,.045,z*.056),(.028,.026,.030), k=.016, col='dark', op='cut')); s.both(lambda z: s.eye((.152,.043,z*.055),.034,(1,-.05,z*.22),'#b8702a', psize=.42))
        s.both(lambda z: s.cone((.182,.070,z*.028),(.160,.080,z*.092),.017,.016, k=.010, col='skin')); s.both(lambda z: s.cone((.180,.014,z*.030),(.158,.014,z*.086),.013,.012, k=.010, col='pale'))
        for z in (1,-1):
            with s.frame((-.01,.035,z*.190),(0,z*42,z*-6)): s.ell((0,0,0),(.026,.105,.080), k=.015, col='skin'); s.ell((.022,.004,0),(.020,.074,.052), k=.012, col='pad', op='cut')
            s.ell((-.02,.105,z*.245),(.06,.034,.026), k=.004, col='pad', op='cut')                                                                                   # the mark: torn ears
            for i in range(4): s.cone((-.02-.02*i,-.05-.03*i,z*.14),(-.08-.03*i,-.19-.03*i,z*.19),.055,.008,k=.025)
        for i in range(5): s.cone((-.03,.17,(i-2)*.05),(-.17,.19-.015*abs(i-2),(i-2)*.065),.055,.010,k=.05)
    g = np.random.default_rng(5)
    for i in range(16):
        x, a = g.uniform(-.55,.18), g.uniform(-1.7,1.7); y = 1.00+.62*(x+.06)*(x < .1)+.02; p = np.array([x-.10, y+.20*np.cos(a), .22*np.sin(a)]); s.at('chest' if x > -.10 else 'spine' if x > -.32 else 'hips').cone(p, p+np.array([-.12,-.13,.08*np.sin(a)])*g.uniform(.9,1.4), .080,.010, k=.08)
    def pat(s, V, N, C):
        x, y, z = V.T; f = np.clip(s.reg['fur'], 0, 1)*(1-np.clip(s.reg['skin']+s.reg['pale']+s.reg['pad'], 0, 1)); n = noise3(V, 4, 2); C = mixc(C, s.pal['grey'], smooth(-.22,-.46,x+.10*n)*smooth(.55,.80,y)*f*.38); return mixc(C, hexc('#5a3f33'), smooth(.4,.95,N[:,1]+.25*n)*f*.35)
    finish(s, J, 0, False, 14.2, 1.70, '.36,1.12,1.7', .058); return s.build(.0078).paint(pattern=pat, dab=.055, clump=.075, clump_h=.026, chisel_size=.14, furry=('fur',))

def kangaroo():
    s = Body(dict(fur='#b05c33', cream='#ecd2ad', dark='#2a1a16', pad='#4b2c22', claw='#2a1d18', nose='#1c1413', gum='#3d1417', pink='#d99a86', scar='#f3cdb0', tongue='#c4605c'))
    J = dict(hips=(-.24,.82,0), spine=(-.20,1.02,0), chest=(-.06,1.34,0), neck=(.05,1.70,0), head=(.18,2.00,0), jaw=(.27,1.98,0))
    s.at('hips').cone((-.28,.76,0),(-.22,.96,0),.33,.325,k=.14); s.at('spine').cone((-.22,.96,0),(-.10,1.26,0),.325,.30,k=.14); s.ell((.08,1.08,0),(.17,.26,.20), k=.08, col='cream'); s.at('chest').cone((-.10,1.26,0),(.02,1.50,0),.30,.31,k=.14); s.both(lambda z: s.ell((.20,1.46,z*.14),(.17,.18,.165),(0,0,20), k=.05, col='cream'))
    s.at('neck').cone((.04,1.66,0),(.14,1.95,0),.20,.135,k=.09); tail(s, J, [(-.46,.66,0,.25),(-.84,.32,0,.170),(-1.22,.13,0,.112),(-1.56,.075,0,.072),(-1.84,.07,0,.040)], k=.08)
    for z in (1,-1):
        legs(s, J, z, (.05,1.56,.33),(.24,1.20,.47),(.56,1.42,.33),(.152,.128,.092),(-.16,.76,.26),(.12,.50,.31),(-.34,.15,.31),(.25,.150,.072), k=.06); b = Q(z)
        s.at('arm'+b).ell((.05,1.56,z*.31),(.18,.19,.155), k=.07); s.at('fore'+b).ell((.35,1.28,z*.425),(.15,.13,.135),(0,0,36), k=.06); s.at('thigh'+b).ell((-.14,.68,z*.27),(.34,.27,.17),(0,0,-38), k=.09)
        s.at('foot'+b).chain([(-.38,.10,z*.31,.076),(-.10,.066,z*.32,.069),(.20,.056,z*.33,.063)], k=.04, col='pad'); s.cone((.18,.055,z*.33),(.40,.036,z*.33),.056,.027, k=.02, col='pad'); s.cone((.16,.045,z*.42),(.29,.035,z*.43),.033,.019, k=.02, col='pad'); s.cone((.40,.036,z*.33),(.50,.02,z*.33),.024,.004, k=.006, col='claw')
        s.at('hand'+b)
        with s.frame((.56,1.42,z*.33),(0,z*8,36),1.46):
            s.ell((.06,0,0),(.090,.075,.085), k=.03, col='pad')
            for i in range(4): s.chain([(.10,.050,(i-1.5)*.044,.031),(.152,.020,(i-1.5)*.044,.031),(.125,-.040,(i-1.5)*.044,.027)], k=.012, col='pad')
            s.chain([(.03,-.03,z*-.07,.028),(.11,-.055,z*-.055,.024)], k=.015, col='pad')
    s.at('head')
    with s.frame((.24,2.08,0),(0,0,-6),1.10):
        s.mark('head'); s.ell((0,.02,0),(.155,.140,.125), k=.05); s.chain([(.08,.0,0,.105),(.22,-.035,0,.082),(.31,-.050,0,.070)], k=.05); s.at('jaw').chain([(.06,-.075,0,.060),(.20,-.108,0,.050),(.31,-.112,0,.036)], k=.02, col='cream'); s.at('head').ell((.300,-.066,0),(.078,.040,.066), k=.03, col='cream'); s.ell((.372,-.020,0),(.030,.034,.046), k=.014, col='nose'); s.both(lambda z: s.ell((.396,-.024,z*.022),(.012,.010,.012), k=.005, col='gum', op='cut'))
        s.both(lambda z: s.chain([(.385,-.084,0,.009),(.31,-.094,z*.056,.010),(.19,-.076,z*.090,.008)], k=.008, col='gum', op='cut'))
        s.both(lambda z: s.ell((.115,.050,z*.092),(.036,.032,.030), k=.016, col='dark', op='cut')); s.both(lambda z: s.eye((.108,.048,z*.082),.039,(.8,-.04,z*.65),'#8a4a1e', psize=.46)); s.both(lambda z: s.cone((.170,.074,z*.062),(.072,.090,z*.108),.024,.022, k=.010)); s.both(lambda z: s.cone((.160,.020,z*.074),(.080,.012,z*.108),.012,.012, k=.010, col='cream'))
        for z in (1,-1):
            with s.frame((-.06,.12,z*.075),(z*20,z*35,16)):
                s.chain([(0,-.02,0,.042),(0,.14,0,.066),(0,.33,0,.014)], k=.02, flat=((1,0,0),.42)); s.chain([(.034,.05,0,.020),(.036,.15,0,.036),(.028,.27,0,.010)], k=.012, col='pink', op='cut'); s.ell((0,.215,z*.066),(.10,.024,.034),(0,0,0), k=.004, col='pink', op='cut')            # notched ears
    g = np.random.default_rng(6)
    for i in range(16): t = g.uniform(0,1); a = g.uniform(-1.2,1.2); p = np.array([-.40+.26*t, .92+.66*t, .24*np.sin(a)]); s.at('hips' if t < .15 else 'spine' if t < .55 else 'chest').cone(p, p+[-.10,-.18,.05*np.sin(a)], .08,.009, k=.035)
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 3, 2); f = np.clip(s.reg['fur'], 0, 1)*(1-np.clip(s.reg['cream']+s.reg['pad']+s.reg['dark'], 0, 1)); C = mixc(C, hexc('#7d3a20'), smooth(.3,.95,N[:,1]+.4*n)*smooth(.0,-.3,x)*.7*f); C = mixc(C, s.pal['cream'], smooth(-.2,-.8,N[:,1])*smooth(-.4,-.7,x)*.7*f)
        C = mixc(C, s.pal['cream'], smooth(.25,.7,N[:,0]+.2*n)*smooth(.20,.12,np.abs(z))*smooth(.75,.9,y)*smooth(1.80,1.6,y)*smooth(-.35,-.1,x)*f); C = mixc(C, hexc('#5a2d1c'), smooth(-1.1,-1.6,x)*.8*f)
        for o in (0,.075): C = mixc(C, s.pal['scar'], smooth(.018,.008,np.abs((y-1.36)*.75+(x-.10)*.65-.02+o))*smooth(.17,.13,np.hypot(x-.08,y-1.38))*smooth(.16,.22,np.abs(z))*(s.reg['fur'] > .3))
        return C
    finish(s, J, 4, False, 20.5, 2.55, '.16,1.84,1.7', .060); return s.build(.0088).paint(pattern=pat, dab=.065, clump=.070, clump_h=.013, chisel_size=.15, furry=('fur','cream'))

def cassowary():
    s = Body(dict(fur='#1d1b22', sheen='#3a3a52', blue='#2f7fc4', violet='#5a3f9c', red='#d23a2a', casque='#9a7a4e', beak='#2f2b2c', leg='#8d8268', claw='#d6c69a', dark='#0f0d10', gum='#5a1f22', tongue='#c4605c'))
    J = dict(hips=(-.30,1.08,0), chest=(-.02,1.18,0), neck=(.14,1.34,0), neck2=(.33,1.58,0), head=(.38,1.90,0), jaw=(.44,1.90,0)); P = dict(hips=None, chest='hips', neck='chest', neck2='neck', head='neck2', jaw='head')
    s.at('hips').ell((-.34,1.08,0),(.42,.35,.33),(0,0,12), k=.12); s.ell((-.62,.98,0),(.24,.22,.22), k=.12); s.at('chest').ell((-.02,1.18,0),(.30,.29,.27), k=.12)
    s.at('neck').cone((.12,1.34,0),(.32,1.54,0),.165,.108,k=.06,col='blue'); s.at('neck2').chain([(.32,1.54,0,.108),(.34,1.72,0,.084),(.38,1.92,0,.080)], k=.06, col='blue')
    s.at('neck2').cone((.24,1.56,0),(.25,1.78,0),.06,.045, k=.04, col='red'); s.at('neck'); s.both(lambda z: s.chain([(.42,1.58,z*.045,.030),(.47,1.45,z*.060,.036),(.47,1.31,z*.062,.044)], k=.02, col='red'))
    g = np.random.default_rng(8)
    for i in range(95):
        a = g.uniform(-2.2,2.2); x = g.uniform(-.85,.18); r = .92 if x > -.6 else .75; p = np.array([x, 1.10+.25*(x+.28)+.30*r*np.cos(a), .30*r*np.sin(a)]); d = np.array([-.62,-.75,.22*np.sin(a)]); d /= np.linalg.norm(d); L = g.uniform(.26,.42); s.at('chest' if x > -.12 else 'hips').chain([(*p,.055),(*(p+d*L*.55+[0,.02,0]),.036),(*(p+d*L),.006)], k=.018, col='sheen' if i % 4 == 0 else 'fur')
    for z in (1,-1):
        b = Q(z); hp, kn, hk, ft = (-.26,.92,z*.17), (.02,.70,z*.20), (-.24,.37,z*.20), (-.12,.075,z*.20); J['thigh'+b], J['shin'+b], J['hock'+b], J['foot'+b] = hp, kn, hk, ft; P.update({'thigh'+b:'hips','shin'+b:'thigh'+b,'hock'+b:'shin'+b,'foot'+b:'hock'+b})
        s.at('thigh'+b).cone(hp, kn, .20,.120,k=.08); s.at('shin'+b).cone(kn, hk, .120,.058,k=.05); s.at('hock'+b).cone(hk, ft, .056,.053,k=.03,col='leg'); s.at('foot'+b)
        with s.frame((-.11,.060,z*.20),(0,0,0),1.42):
            for q, L in ((0,.25),(.085,.19),(-.075,.18)):
                q *= z; s.chain([(0,0,q*.3,.044),(L*.55,.012,q,.036),(L,-.012,q*1.35,.027)], k=.014, col='leg'); s.cone((L,-.008,q*1.35),(L+(.20 if q*z < 0 else .085),-.022,q*1.5),.023,.003, k=.005, col='claw')
    s.at('head')
    with s.frame((.44,1.99,0),(0,0,-6),1.30):
        s.mark('head'); s.ell((0,0,0),(.125,.090,.085), k=.04, col='blue'); s.chain([(.08,.0,0,.055),(.20,-.018,0,.038),(.315,-.052,0,.012)], k=.03, col='beak'); s.at('jaw').cone((.05,-.052,0),(.255,-.082,0),.036,.013, k=.012, col='beak'); s.at('head'); s.both(lambda z: s.chain([(.31,-.066,0,.006),(.18,-.052,z*.036,.009),(.07,-.040,z*.062,.007)], k=.006, col='gum', op='cut'))
        s.chain([(.055,.055,0,.075),(-.010,.165,0,.095),(-.070,.225,0,.055)], k=.03, col='casque', flat=((0,0,1),.42)); s.ell((.060,.235,0),(.055,.036,.08),(0,0,-40), k=.006, col='dark', op='cut')                      # the mark: chipped casque
        s.both(lambda z: s.ell((.058,.020,z*.064),(.030,.026,.024), k=.012, col='dark', op='cut')); s.both(lambda z: s.eye((.054,.018,z*.058),.034,(.8,-.04,z*.65),'#e06a1c', psize=.42)); s.both(lambda z: s.cone((.115,.038,z*.040),(.010,.054,z*.076),.014,.016, k=.008, col='blue'))
    def pat(s, V, N, C):
        y = V[:,1]; n = noise3(V, 5, 2); b = np.clip(s.reg['blue'], 0, 1)*(1-np.clip(s.reg['beak']+s.reg['casque']+s.reg['red']*.7, 0, 1)); C = mixc(C, s.pal['violet'], b*smooth(1.72,1.45,y+.1*n)*.9); return mixc(C, hexc('#7fc4e0'), b*smooth(1.9,2.0,y+.05*n)*.5)
    kin_of(s, J, P, 19.0, 2.24, '.20,1.40,1.6', .050); return s.build(.0085).paint(pattern=pat, dab=.05, clump=.06, clump_h=.012, chisel=.35, chisel_size=.12, furry=('fur','sheen'))

def eagle():
    s = Body(dict(fur='#5b3a22', gold='#d8973c', prim='#33231a', sec='#6b4a2e', cov='#9a6a38', pale='#e2cfa8', leg='#e0aa34', beak='#3a3a40', cere='#e6b13a', claw='#1d1a1c', dark='#17110d', gum='#5a1f22', tongue='#c4605c'))
    J = dict(hips=(-.22,1.12,0), chest=(-.02,1.28,0), neck=(.18,1.50,0), head=(.30,1.72,0), jaw=(.38,1.73,0), tail1=(-.44,1.02,0)); P = dict(hips=None, chest='hips', neck='chest', head='neck', jaw='head', tail1='hips')
    s.at('hips').cone((-.40,1.06,0),(-.12,1.18,0),.150,.225,k=.12); s.at('chest').cone((-.12,1.18,0),(.12,1.38,0),.225,.225,k=.12); s.at('neck').cone((.16,1.46,0),(.30,1.70,0),.180,.125,k=.08,col='gold')
    # wings lie flat to the side, one bone per fan of feathers: the rig folds them (rig.py, wings)
    up = np.array([0,1.,0])
    for z in (1,-1):
        b = Q(z); S, E, W, T = (np.array(v)*[1,1,z] for v in ((.10,1.44,.15),(-.10,1.44,.46),(.12,1.44,.80),(.14,1.44,1.00))); J['arm'+b], J['fore'+b], J['hand'+b] = tuple(S), tuple(E), tuple(W); P.update({'arm'+b:'chest','fore'+b:'arm'+b,'hand'+b:'fore'+b,'tert'+b:'arm'+b,'sec'+b:'fore'+b,'pra'+b:'hand'+b,'prb'+b:'hand'+b,'prc'+b:'hand'+b})
        J['tert'+b] = tuple((S+E)/2); J['sec'+b] = tuple((E+W)/2); J['pra'+b] = tuple(W+[-.03,0,z*.03]); J['prb'+b] = tuple(W+[0,0,z*.10]); J['prc'+b] = tuple(T)
        s.at('arm'+b).cone(S,E,.120,.085,k=.05,col='cov'); s.at('fore'+b).cone(E,W,.085,.060,k=.04,col='cov'); s.at('hand'+b).cone(W,T,.058,.036,k=.03,col='cov')
        for i in range(5): t = (i+.4)/5; s.at('tert'+b); feather(s, S*(1-t)+E*t+[-.04,0,0], (-1,0,z*.02), .50+.06*t, .074, up, 'sec')
        for i in range(6): t = (i+.5)/6; s.at('sec'+b); feather(s, E*(1-t)+W*t+[-.03,0,0], (-1,0,z*(.02+.08*t)), .60+.08*t, .072, up, 'sec' if i % 2 else 'prim')
        for i in range(9):
            if i == 4: continue                                                                                                                                                                   # the mark: a missing flight feather
            t = i/8; an = np.radians(84-66*t); s.at(('pra','prb','prc')[i//3]+b); feather(s, W*(1-t)+T*t+[-.01,0,0], (-np.sin(an),0,z*np.cos(an)), .74+.20*np.sin(t*2.5), .066, up, 'prim')
        for row, (L, c, dy) in enumerate(((.33,'fur',.022),(.20,'cov',.040))):
            for i in range(4): t = (i+.5)/4; [(s.at('tert'+b), feather(s, S*(1-t)+E*t+[-.02,e*dy,0], (-1,0,z*.02), L, .066, up, c, thin=.26)) for e in (1,-1)]
            for i in range(5): t = (i+.5)/5; [(s.at('sec'+b), feather(s, E*(1-t)+W*t+[-.02,e*dy,0], (-1,0,z*.06), L, .064, up, c, thin=.26)) for e in (1,-1)]
            for i in range(3): t = i/2; an = np.radians(74-46*t); [(s.at(('pra','prb','prc')[i]+b), feather(s, W*(1-t)+T*t+[0,e*dy*.8,0], (-np.sin(an),0,z*np.cos(an)), L*.95, .058, up, c, thin=.26)) for e in (1,-1)]
        hp, kn, hk, ft = (-.10,1.08,z*.12), (.08,.82,z*.17), (-.10,.50,z*.17), (.00,.17,z*.17); J['thigh'+b], J['shin'+b], J['hock'+b], J['foot'+b] = hp, kn, hk, ft; P.update({'thigh'+b:'hips','shin'+b:'thigh'+b,'hock'+b:'shin'+b,'foot'+b:'hock'+b})
        s.at('thigh'+b).cone(hp,kn,.160,.120,k=.08); s.at('shin'+b).cone(kn,hk,.115,.062,k=.06); s.at('hock'+b).cone(hk,ft,.060,.048,k=.04,col='pale'); s.at('foot'+b); talon(s, (.01,.165,z*.17), (0,0,0), 1.45)
        for t in (0,.3,.6,.9): p = np.array([.0,1.0,z*.17])*(1-t)+np.array(hk)*t; s.at(('thigh' if t < .4 else 'shin')+b).cone(p, p+[-.12,-.20,z*.02], .075,.008, k=.03, col='fur')
    s.at('tail1')
    for i in range(9): z = (i-4)/4; feather(s, (-.42,1.03,z*.06), (-1,-.42,z*.42), .56-.05*abs(z), .070, (.35,-1,0), 'prim' if i % 2 else 'sec')
    s.at('head')
    with s.frame((.36,1.80,0),(0,0,-8),1.30):
        s.mark('head'); s.ell((0,.01,0),(.140,.112,.108), k=.04, col='gold'); s.ell((.115,-.010,0),(.060,.052,.050), k=.02, col='cere')
        s.chain([(.14,.004,0,.050),(.215,-.008,0,.044),(.262,-.050,0,.030),(.262,-.115,0,.005)], k=.016, col='beak', flat=((0,0,1),.8)); s.at('jaw').cone((.06,-.064,0),(.195,-.074,0),.036,.020, k=.012, col='beak'); s.at('head'); s.both(lambda z: s.chain([(.225,-.055,z*.034,.008),(.12,-.050,z*.056,.009),(.05,-.035,z*.085,.006)], k=.006, col='gum', op='cut'))
        s.both(lambda z: s.ell((.072,.026,z*.080),(.032,.028,.026), k=.014, col='dark', op='cut')); s.both(lambda z: s.eye((.066,.024,z*.072),.034,(.85,-.06,z*.6),'#f0a21e', psize=.40)); s.both(lambda z: s.cone((.140,.040,z*.046),(.030,.070,z*.092),.017,.020, k=.008, col='fur'))
        for i in range(5):
            for z in (-1,0,1): s.at('head' if i < 2 else 'neck').cone((-.06-.02*i,.05-.05*i,z*.06),(-.20-.01*i,.02-.07*i,z*.10),.05,.008, k=.02, col='gold')
    g = np.random.default_rng(3)
    for i in range(26): a = g.uniform(-1.7,1.7); x = g.uniform(-.34,.18); y = 1.20+.55*(x+.1); s.at('chest' if x > -.12 else 'hips').cone((x+.13*np.cos(a)*.5,y+.02,.17*np.sin(a)),(x-.14,y-.14,.21*np.sin(a)),.065,.008, k=.02, col='fur' if i % 3 else 'cov')
    def pat(s, V, N, C): n = noise3(V, 6, 2); f = np.clip(s.reg['prim']+s.reg['sec'], 0, 1); return C*(1+.20*f*np.sign(np.sin((V[:,0]*1.2-np.abs(V[:,2])*.6)*36+3*n))*smooth(-.2,.4,n))[:, None]
    kin_of(s, J, P, 15.0, 1.94, '.20,1.52,1.6', .038); return s.build(.0085, margin=.12).paint(pattern=pat, dab=.05, blend=.014, clump=.055, clump_h=.010, chisel=.3, chisel_size=.12, furry=('fur','gold','cov','pale'))

def cobra():
    s = Body(dict(fur='#4a4526', belly='#e3c877', band='#e8d38c', dark='#14120c', gum='#7a2a34', tooth='#efe6cc', tongue='#1a1416', scar='#c98e78'))
    G = [(-.30-.27*i, .155-.013*i, 0) for i in range(10)]; r = lambda i: .160*(1-(i/9)**2.2)+.014
    J = dict(hips=(-.06,.15,0), spine=(.10,.36,0), chest=(.06,.70,0), neck=(-.04,1.00,0), neck2=(-.02,1.26,0), head=(.12,1.60,0), jaw=(.17,1.60,0)); P = dict(hips=None, spine='hips', chest='spine', neck='chest', neck2='neck', head='neck2', jaw='head')
    s.at('hips').chain([(*G[0],r(0)),(-.06,.165,0,.170),(.07,.26,0,.170)], k=.05); s.at('spine').chain([(.07,.26,0,.170),(.11,.42,0,.166),(.06,.70,0,.160)], k=.06); s.at('chest').cone((.06,.70,0),(-.04,1.00,0),.160,.150,k=.06); s.at('neck').cone((-.04,1.00,0),(-.02,1.26,0),.150,.135,k=.06); s.at('neck2').cone((-.02,1.26,0),(.10,1.56,0),.135,.118,k=.06)
    for i in range(9): J[f'tail{i+1}'] = G[i]; P[f'tail{i+1}'] = f'tail{i}' if i else 'hips'; s.at(f'tail{i+1}').cone(G[i], G[i+1], r(i), r(i+1), k=.03)
    with s.frame((-.02,1.28,0),(0,0,-20)):                                                                                              # the hood
        s.at('neck2').ell((.02,.06,0),(.085,.37,.41), k=.08); s.both(lambda z: s.cone((.030,-.05,z*.16),(.030,.28,z*.26),.05,.070, k=.05)); s.at('neck').ell((.00,-.18,0),(.085,.33,.30), k=.08); s.at('neck2').mark('hood'); s.ell((.110,.06,0),(.034,.34,.115), k=.05, col='belly'); s.at('neck').ell((.105,-.26,0),(.034,.22,.095), k=.05, col='belly')
    s.at('chest').ell((.115,.84,0),(.034,.22,.085),(0,0,16), k=.05, col='belly'); s.at('spine').ell((.215,.52,0),(.034,.24,.080),(0,0,2), k=.05, col='belly'); s.at('head')
    with s.frame((.20,1.66,0),(0,0,-6),1.36):
        s.mark('head'); s.ell((-.03,.02,0),(.170,.085,.125), k=.05); s.ell((.10,.018,0),(.115,.062,.088), k=.04); s.ell((-.06,-.01,0),(.14,.09,.145), k=.05)
        s.at('jaw').cone((-.04,-.075,0),(.150,-.120,0),.060,.044, k=.02, col='belly', flat=((0,1,0),.65)); s.at('head').ell((.110,-.052,0),(.130,.034,.074),(0,0,-14), k=.010, col='gum', op='cut')
        s.both(lambda z: s.chain([(.165,-.010,z*.042,.015),(.178,-.060,z*.044,.011),(.165,-.112,z*.044,.002)], k=.004, col='tooth')); s.at('jaw').chain([(.08,-.075,0,.012),(.24,-.075,.0,.011),(.34,-.050,0,.009)], k=.006, col='tongue'); s.both(lambda z: s.cone((.34,-.050,0),(.43,-.030,z*.042),.009,.004, k=.004, col='tongue'))
        s.at('head'); s.both(lambda z: s.ell((.200,.030,z*.040),(.012,.010,.010), k=.006, col='dark', op='cut')); s.both(lambda z: s.eye((.085,.042,z*.076),.036,(.8,.0,z*.7),'#e2b22c', psize=.40)); s.both(lambda z: s.cone((.150,.058,z*.056),(.030,.074,z*.100),.018,.020, k=.010))
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 4, 2); W = np.clip(s.reg['fur'], 0, 1)*(1-np.clip(s.reg['gum']+s.reg['tooth']+s.reg['tongue'], 0, 1)); low = smooth(.05,-.10,x)*smooth(.34,.28,y); C = mixc(C, s.pal['belly'], smooth(-.35,-.8,N[:,1])*low*.7)
        u = (-x*3.6+.10*n) % 1; gap = 1-smooth(.16,.12,np.abs(x+1.12))*smooth(.02,-.02,np.abs(z)-.07); C = mixc(C, s.pal['band'], smooth(.72,.82,np.abs(u-.5)*2)*low*W*gap*.95)                             # the mark: one band broken on top
        u = ((y+.30*x)*4.6+.10*n) % 1; C = mixc(C, s.pal['band'], smooth(.76,.86,np.abs(u-.5)*2)*smooth(.26,.36,y)*smooth(1.02,.92,y)*W*.95)
        H = s.local('hood', V); back = smooth(.05,-.05,H[:,0]); front = 1-back; up = smooth(.92,1.05,y)*smooth(1.66,1.56,y); C = mixc(C, hexc('#8c7a35'), front*W*up*.75)
        for j, yy in enumerate((.20,-.02,-.24)): C = mixc(C, s.pal['dark'], smooth(.050,.030,np.abs(H[:,1]-yy-.45*np.abs(H[:,2])*(1 if j else .6)))*smooth(.09,.13,np.abs(H[:,2]))*front*up*W*.85)
        C = mixc(C, s.pal['band'], back*up*W*smooth(.040,.024,np.abs(np.hypot(H[:,1]-.10,(np.abs(H[:,2])-.13)*.9)-.075))*.95); return mixc(C, s.pal['dark'], np.clip(s.reg['belly'], 0, 1)*smooth(.75,.85,np.abs(((y*13) % 1)-.5)*2)*.35*(y > .3))
    kin_of(s, J, P, 15.5, 1.80, '-.05,1.42,1.6', .050); return s.build(.0085).paint(pattern=pat, dab=.05, chisel=.4, chisel_size=.12, clump=.050, clump_h=.013, stretch=1.5, furry=('fur',))
