from sculpt import *
from cats import mixc
def feather(s, a, d, L, w, n, col, k=.012, thin=.22):
    a, d, n = (np.array(v, float) for v in (a, d, n)); d /= np.linalg.norm(d); n -= (n@d)*d; n /= np.linalg.norm(n); b = a+d*L
    s.cone(a, a+d*L*.62, w*.72, w, k=k, col=col, flat=(n, thin)); s.cone(a+d*L*.55, b, w*1.0, w*.50, k=k, col=col, flat=(n, thin))
def talon(s, at, r, sc, spread=1.0, col='leg'):
    with s.frame(at, r, sc):
        s.ell((0,0,0),(.055,.050,.055), k=.02, col=col)
        for z, x in ((0,1),(.075*spread,.86),(-.075*spread,.86)):
            s.chain([(.02,0,z*.4,.036),(.13*x,.035,z*1.1,.032),(.21*x,.0,z*1.5,.028)], k=.014, col=col); s.chain([(.21*x,.005,z*1.5,.027),(.285*x,-.030,z*1.6,.018),(.300*x,-.115,z*1.6,.003)], k=.006, col='claw')
        s.chain([(-.02,-.01,0,.036),(-.11,.0,0,.030)], k=.014, col=col); s.chain([(-.11,.0,0,.028),(-.175,-.040,0,.018),(-.165,-.130,0,.003)], k=.006, col='claw')
def eagle(h=.0085):
    s = Sculpt(dict(fur='#5b3a22', gold='#d8973c', prim='#33231a', sec='#6b4a2e', cov='#9a6a38', pale='#e2cfa8', leg='#e0aa34', beak='#3a3a40', cere='#e6b13a', claw='#1d1a1c', dark='#17110d', gum='#5a1f22'))
    s.chain([(-.44,1.10,0,.13),(-.14,1.20,0,.235),(.12,1.40,0,.225)], k=.12); s.chain([(.16,1.48,0,.18),(.30,1.70,.01,.125)], k=.08, col='gold')
    # wings: raised and swept, each feather a flat stroke
    for z in (1,-1):
        S, E, W = np.array([.06,1.52,.15*z]), np.array([-.20,1.86,.50*z]), np.array([.14,2.18,.74*z])
        s.chain([(*S,.125),(*E,.090),(*W,.060)], k=.06, col='cov'); n = np.cross(W-E, np.array([-1,-.25,.1*z])); n = n/np.linalg.norm(n)*z
        for i in range(7): t = i/6; a = S*(1-t)+E*t+np.array([-.03,-.02,0]); feather(s, a, (-1,-.30+.22*t,.16*z), .62+.10*t, .072, n, 'sec')
        for i in range(7): t = i/6; a = E*(1-t)+W*t; feather(s, a, (-1,-.05+.42*t,.22*z), .74+.10*t, .072, n, 'sec' if i % 2 else 'prim')
        for i in range(8): t = i/7; an = np.radians(150-88*t); a = W+np.array([.02*t,.02,0]); feather(s, a, (np.cos(an),np.sin(an)*1.0,.42*z), .84+.16*np.sin(t*2.6), .070, n, 'prim')
        for row, (L, c) in enumerate(((.36,'fur'),(.22,'cov'))):
            for i in range(12): t = i/11; a = (S*(1-2*t)+E*2*t if t < .5 else E*(2-2*t)+W*(2*t-1))+n*.022*(row+1); a2 = a-n*.044*(row+1); dr = (-1,-.25+.85*t,.2*z); feather(s, a, dr, L, .062, n, c, thin=.3); feather(s, a2, dr, L, .062, n, c, thin=.3)
    for i in range(9): z = (i-4)/4; feather(s, (-.44,1.10,z*.06), (-1,-.42,z*.55), .60-.05*abs(z), .068, (.35,-1,0), 'prim' if i % 2 else 'sec')
    for z, f, an in ((1,(.62,.86,.22),(0,-6,22)),(-1,(.74,1.06,-.20),(0,6,34))):
        kn = (.24,.94+.12*(z<0),z*.17); s.chain([(.0,1.16,z*.12,.155),(*kn,.105)], k=.07); s.chain([(*kn,.085),(*f,.050)], k=.05, col='pale'); talon(s, f, an, 1.45)
        for t in (0,.3,.6): p = np.array([.02,1.10,z*.17])*(1-t)+np.array(kn)*t; s.cone(p, p+[-.10,-.22,z*.02], .07,.008, k=.03, col='fur')
    with s.frame((.36,1.80,.02),(0,-22,-6),1.30):
        s.ell((0,.01,0),(.140,.112,.108), k=.04, col='gold'); s.ell((.115,-.010,0),(.060,.052,.050), k=.02, col='cere')
        s.chain([(.14,.004,0,.050),(.215,-.008,0,.044),(.262,-.050,0,.030),(.262,-.115,0,.005)], k=.016, col='beak', flat=((0,0,1),.8)); s.cone((.08,-.062,0),(.195,-.070,0),.034,.018, k=.012, col='beak'); s.chain([(.225,-.052,.05,.006),(.12,-.048,.058,.007),(.05,-.035,.085,.006)], k=.006, col='gum', op='cut')
        s.both(lambda z: s.ell((.072,.026,z*.080),(.032,.028,.026), k=.014, col='dark', op='cut')); s.both(lambda z: s.eye((.066,.024,z*.072),.033,(.85,-.06,z*.6),'#f0a21e', psize=.40)); s.both(lambda z: s.cone((.140,.040,z*.046),(.030,.070,z*.092),.017,.020, k=.008, col='fur'))
        for i in range(5):
            for z in (-1,0,1): s.cone((-.06-.02*i,.05-.05*i,z*.06),(-.20-.01*i,.02-.07*i,z*.10),.05,.008, k=.02, col='gold')
    g = np.random.default_rng(3)
    for i in range(22): a = g.uniform(-1.7,1.7); x = g.uniform(-.25,.22); y = 1.24+.45*(x+.1); s.cone((x+.13*np.cos(a)*.5,y+.02,.17*np.sin(a)),(x-.14,y-.14,.21*np.sin(a)),.065,.008, k=.02, col='fur' if i % 3 else 'cov')
    def pat(s, V, N, C):
        n = noise3(V, 6, 2); f = np.clip(s.reg['prim']+s.reg['sec'], 0, 1); return C*(1+.22*f*np.sign(np.sin((V[:,0]*1.2-V[:,1])*34+3*n))*smooth(-.2,.4,n))[:, None]
    return s.build(h, margin=.12).paint(pattern=pat, dab=.05, blend=.014, clump=.055, clump_h=.010, chisel=.3, chisel_size=.12, furry=('fur','gold','cov','pale'))
def cobra(h=.0085):
    s = Sculpt(dict(fur='#4a4526', belly='#e3c877', band='#e8d38c', dark='#14120c', gum='#7a2a34', tooth='#efe6cc', tongue='#1a1416', scar='#c98e78'))
    pts = []
    for i in range(38):
        t = i/37; a = np.radians(-60-640*t); R = .50-.13*t; pts.append((R*np.cos(a)-.10, .15+.30*t, R*np.sin(a), .075+.075*min(1,t*3.2)))
    a0 = pts[0]; s.chain([(a0[0]+.16,.05,a0[2]-.42,.012),(a0[0]+.12,.07,a0[2]-.20,.045),a0], k=.04); s.chain(pts, k=.045)
    e = pts[-1]; s.chain([e,(-.26,.62,.18,.155),(-.36,.86,.05,.150),(-.24,1.10,0,.145),(-.06,1.32,0,.130),(.08,1.56,0,.115)], k=.07)
    with s.frame((-.06,1.38,0),(0,-14,-22)):                                                                                              # hood, spread toward the enemy
        s.ell((.02,.02,0),(.085,.43,.33), k=.08); s.ell((.00,-.20,0),(.085,.32,.24), k=.08); s.both(lambda z: s.cone((.035,-.36,z*.10),(.030,.26,z*.22),.05,.075, k=.05)); s.mark('hood'); s.ell((.115,-.02,0),(.035,.46,.115), k=.05, col='belly')
    with s.frame((.18,1.74,.01),(0,-18,-6),1.38):
        s.ell((-.03,.02,0),(.170,.085,.125), k=.05); s.ell((.10,.018,0),(.115,.062,.088), k=.04); s.ell((-.06,-.01,0),(.14,.09,.145), k=.05)
        s.cone((-.04,-.075,0),(.150,-.125,0),.060,.044, k=.02, col='belly', flat=((0,1,0),.65)); s.ell((.110,-.052,0),(.130,.034,.074),(0,0,-14), k=.010, col='gum', op='cut')
        s.both(lambda z: s.chain([(.165,-.010,z*.042,.014),(.178,-.060,z*.044,.010),(.165,-.108,z*.044,.002)], k=.004, col='tooth')); s.chain([(.08,-.075,0,.012),(.24,-.075,.0,.010),(.34,-.050,.01,.008)], k=.006, col='tongue'); s.both(lambda z: s.cone((.34,-.050,.01),(.43,-.030,.01+z*.042),.008,.003, k=.004, col='tongue'))
        s.both(lambda z: s.ell((.200,.030,z*.040),(.012,.010,.010), k=.006, col='dark', op='cut')); s.both(lambda z: s.eye((.085,.042,z*.076),.034,(.8,.0,z*.7),'#e2b22c', psize=.40)); s.both(lambda z: s.cone((.150,.058,z*.056),(.030,.074,z*.100),.018,.020, k=.010))
    def pat(s, V, N, C):
        x, y, z = V.T; n = noise3(V, 4, 2); W = np.clip(s.reg['fur'], 0, 1)*(1-np.clip(s.reg['gum']+s.reg['tooth']+s.reg['tongue'], 0, 1)); a = np.arctan2(z, x+.10); low = smooth(.62,.50,y)
        u = (a/(2*np.pi)*9+.12*n) % 1; C = mixc(C, s.pal['band'], smooth(.80,.88,np.abs(u-.5)*2)*low*W*.95); u = ((y+.30*x)*5.2+.10*n) % 1; C = mixc(C, s.pal['band'], smooth(.80,.88,np.abs(u-.5)*2)*smooth(.56,.64,y)*smooth(1.12,1.02,y)*W*.95)
        H = s.local('hood', V); back = smooth(.05,-.05,H[:,0]); front = 1-back; C = mixc(C, hexc('#8c7a35'), front*smooth(-.45,-.2,H[:,1])*smooth(.55,.4,H[:,1])*W*smooth(1.0,1.15,y)*.75)
        for j, yy in enumerate((.20,-.02,-.24)): C = mixc(C, s.pal['dark'], smooth(.050,.030,np.abs(H[:,1]-yy-.45*np.abs(H[:,2])*(1 if j else .6)))*smooth(.09,.13,np.abs(H[:,2]))*smooth(1.0,1.1,y)*smooth(1.80,1.70,y)*W*.85)
        C = mixc(C, s.pal['dark'], np.clip(s.reg['belly'], 0, 1)*smooth(.75,.85,np.abs(((y*13) % 1)-.5)*2)*.35); return C
    return s.build(h).paint(pattern=pat, dab=.05, chisel=.4, chisel_size=.12, clump=.050, clump_h=.013, stretch=1.5, furry=('fur',))
def cassowary(h=.0085):
    s = Sculpt(dict(fur='#1d1b22', sheen='#3a3a52', blue='#2f7fc4', violet='#5a3f9c', red='#d23a2a', casque='#9a7a4e', beak='#2f2b2c', leg='#8d8268', claw='#d6c69a', dark='#0f0d10', gum='#5a1f22'))
    s.ell((-.28,1.10,0),(.50,.35,.33),(0,0,14), k=.12); s.ell((.06,1.24,0),(.24,.24,.22), k=.12); s.ell((-.62,.98,0),(.24,.22,.22), k=.12)
    s.chain([(.12,1.34,0,.165),(.32,1.52,0,.108),(.34,1.72,0,.082),(.38,1.92,.01,.080)], k=.06, col='blue')
    s.cone((.22,1.50,0),(.24,1.76,0),.06,.045, k=.04, col='red'); s.both(lambda z: s.chain([(.42,1.60,z*.045,.030),(.47,1.46,z*.060,.036),(.47,1.32,z*.062,.044)], k=.02, col='red'))
    g = np.random.default_rng(8)
    for i in range(95):
        a = g.uniform(-2.2,2.2); x = g.uniform(-.85,.18); r = .92 if x > -.6 else .75; p = np.array([x, 1.10+.25*(x+.28)+.30*r*np.cos(a), .30*r*np.sin(a)]); d = np.array([-.62,-.75,.22*np.sin(a)]); d /= np.linalg.norm(d); L = g.uniform(.26,.42); s.chain([(*p,.055),(*(p+d*L*.55+[0,.02,0]),.036),(*(p+d*L),.006)], k=.018, col='sheen' if i % 4 == 0 else 'fur')
    def leg(p): s.chain(p[:2], k=.08); s.chain(p[1:], k=.03, col='leg')
    leg([(-.24,.88,.17,.19),(-.02,.66,.20,.105),(-.22,.34,.20,.055),(-.06,.07,.20,.052)])
    with s.frame((-.06,.055,.20),(0,-4,0),1.35):
        for z, L in ((0,.24),(.085,.19),(-.075,.17)): s.chain([(0,0,z*.3,.042),(L*.55,.012,z,.034),(L,-.012,z*1.35,.026)], k=.014, col='leg'); s.cone((L,-.010,z*1.35),(L+(.17 if z < 0 else .075),-.022,z*1.5),.022,.003, k=.005, col='claw')
    leg([(-.10,.92,-.17,.19),(.24,.94,-.20,.105),(.40,.64,-.20,.055),(.80,.84,-.20,.052)])
    with s.frame((.82,.86,-.20),(0,0,58),1.45):
        for z, L in ((0,.24),(-.085,.19),(.075,.17)): s.chain([(0,0,z*.3,.042),(L*.55,.030,z,.034),(L,.0,z*1.35,.026)], k=.014, col='leg'); s.cone((L,.0,z*1.35),(L+(.21 if z > 0 else .075),-.030,z*1.5),.023,.003, k=.005, col='claw')
    with s.frame((.42,2.00,.02),(0,-20,-6),1.30):
        s.ell((0,0,0),(.125,.090,.085), k=.04, col='blue'); s.chain([(.08,.0,0,.055),(.20,-.018,0,.038),(.315,-.052,0,.012)], k=.03, col='beak'); s.cone((.06,-.050,0),(.255,-.080,0),.034,.012, k=.012, col='beak'); s.chain([(.31,-.066,.0,.005),(.18,-.050,.036,.007),(.07,-.040,.062,.006)], k=.006, col='gum', op='cut')
        s.chain([(.055,.055,0,.075),(-.010,.165,0,.095),(-.070,.225,0,.055)], k=.03, col='casque', flat=((0,0,1),.42)); s.ell((.060,.235,0),(.045,.030,.06),(0,0,-40), k=.006, col='dark', op='cut')                      # chipped casque
        s.both(lambda z: s.ell((.058,.020,z*.064),(.030,.026,.024), k=.012, col='dark', op='cut')); s.both(lambda z: s.eye((.054,.018,z*.058),.032,(.8,-.04,z*.65),'#e06a1c', psize=.42)); s.both(lambda z: s.cone((.115,.038,z*.040),(.010,.054,z*.076),.014,.016, k=.008, col='blue'))
    def pat(s, V, N, C):
        y = V[:,1]; n = noise3(V, 5, 2); b = np.clip(s.reg['blue'], 0, 1)*(1-np.clip(s.reg['beak']+s.reg['casque']+s.reg['red']*.7, 0, 1)); C = mixc(C, s.pal['violet'], b*smooth(1.72,1.45,y+.1*n)*.9); return mixc(C, hexc('#7fc4e0'), b*smooth(1.9,2.0,y+.05*n)*.5)
    return s.build(h).paint(pattern=pat, dab=.05, clump=.06, clump_h=.012, chisel=.35, chisel_size=.12, furry=('fur','sheen'))
if __name__ == '__main__':
    import sys; n = sys.argv[1]; globals()[n](*map(float, sys.argv[2:3])).save(f'mesh/{n}.npz')
