"""Amazon canopy as game meshes.   python stage_amazon.py sculpt | build     (run sculpt once, then build)"""
import sys, os; sys.path.insert(0, '../concept_art')
import numpy as np
from kit import *; import bake as B, glbout
g = np.random.default_rng(11); OUT = 'glb/amazon'; os.makedirs(OUT, exist_ok=True)
P = dict(bark='#6a4a36', moss='#6f8f34', wood='#c98a4e', dark='#2c1d18', root='#5a3e30', fungus='#e08a3c')
def sculpt(which):
    if which == 'deck':                                                            # a fallen kapok, 16 m of flat top, square corners at the ledges. 1 unit = 6 m
        s = Sculpt(P); s.chain([(-1.34,-.27,0,.33),(-.5,-.25,.02,.30),(.6,-.25,0,.285),(1.36,-.27,0,.27)], k=.1, col='bark')
        for i in range(9): a = 2*np.pi*i/9; s.chain([(-1.22,-.26,0,.12),(-1.38,-.30+.30*np.sin(a),.32*np.cos(a),.075),(-1.50-.1*(i%2),-.34+.56*np.sin(a),.56*np.cos(a),.032)], k=.07, col='root')
        for i in range(12): a = 2*np.pi*i/12; s.cone((1.32,-.29+.16*np.sin(a),.17*np.cos(a)),(1.52+.07*(i%3),-.30+.18*np.sin(a),.19*np.cos(a)),.055,.008,k=.03,col='wood')
        for x in np.linspace(-1.2,1.2,15): z = .30*(1 if g.random() < .8 else -1); y = g.uniform(-.42,-.12); s.chain([(x,y,z*.9,.030),(x+.22,y+.02,z*.98,.034),(x+.42,y-.01,z*.88,.02)], k=.03, col='bark')
        for x, y in ((-.92,-.30),(-.80,-.40),(-1.0,-.42),(.42,-.36),(.55,-.44),(1.05,-.34)): s.ell((x,y,.29),(.10,.022,.11),(12,0,4),k=.012,col='fungus')
        s.box((0,.25,0),(2.2,.25,1),k=.03,col='moss',op='cut',rd=.0)
        for x in (-1,1): s.box((x*1.85,-.14,0),(.5,.22,1),k=.04,col='bark',op='cut',rd=0)                 # nothing pokes past the ledges near the top
        for x in np.linspace(-1.27,1.27,33): s.ell((x,-.034,g.choice([-1,1])*g.uniform(.20,.27)),(.09,.034,.07),k=.05,col='moss')
        s.box((0,-.032,0),(1.334,.032,.26),k=.03,col='moss',rd=.02)
        def pat(s, V, N, C): n = noise3(V, 5, 2); return mixc(C, s.pal['moss'], smooth(.35,.8,N[:,1]+.5*n)*.85*(1-np.clip(s.reg['fungus']*1.5,0,1)))
        sculpted('am_deck', s, .0115, pattern=pat, chisel_size=.13)
    if which == 'plat':
        s = Sculpt(P); s.chain([(-.345,-.040,0,.058),(.345,-.040,0,.052)], k=.03, col='bark'); s.chain([(-.33,-.040,.09,.050),(.34,-.040,.09,.048)], k=.02, col='bark'); s.chain([(-.34,-.040,-.09,.050),(.33,-.040,-.09,.048)], k=.02, col='bark')
        s.box((0,-.014,0),(.372,.014,.13),k=.03,col='moss',rd=.01); s.box((0,.10,0),(.6,.10,.4),k=.01,col='moss',op='cut',rd=0)
        for x in (-.28,.28): s.chain([(x,.03,.15,.014),(x,-.10,.10,.016),(x,-.10,-.10,.016),(x,.03,-.15,.014)], k=.01, col='root'); s.cone((x,.0,.14),(x*.96,1.9,.02),.011,.009,k=.01,col='root'); s.cone((x,.0,-.14),(x*.96,1.9,-.02),.011,.009,k=.01,col='root')
        sculpted('am_plat', s, .0085, chisel_size=.09, dab=.05)
    if which == 'tree':                                                            # background kapok; also the posts and the boa's branch
        s = Sculpt(P); s.chain([(0,-1.6,0,.26),(0,-.6,0,.20),(.03,1.0,0,.17),(.0,2.6,0,.19)], k=.1, col='bark')
        for i in range(8): a = 2*np.pi*i/8+.2; s.chain([(.10*np.cos(a),.0,.10*np.sin(a),.05),(.26*np.cos(a),-.9,.26*np.sin(a),.06),(.85*np.cos(a),-1.65,.85*np.sin(a),.05)], k=.10, col='root')
        for a, y, q in ((.4,1.3,1),(2.7,1.7,.9),(1.4,2.0,.8),(3.6,1.1,.7)): s.chain([(0,y,0,.09),(.45*q*np.cos(a),y+.22,.45*q*np.sin(a),.06),(1.05*q*np.cos(a),y+.34,1.05*q*np.sin(a),.03)], k=.07, col='bark')
        sculpted('am_tree', s, .026)
        s = Sculpt(P); s.chain([(0,.1,0,.20),(0,-.7,0,.22),(.02,-2.4,0,.30)], k=.1, col='bark')
        for i in range(7): a = 2*np.pi*i/7+.3; s.chain([(.12*np.cos(a),-.2,.12*np.sin(a),.05),(.22*np.cos(a),-1.0,.22*np.sin(a),.07),(.62*np.cos(a),-1.9,.62*np.sin(a),.05)], k=.08, col='root')
        sculpted('am_post', s, .024)
        s = Sculpt(P); s.chain([(1.25,.34,-.5,.10),(.75,.12,-.18,.060),(.3,.02,-.02,.038),(0,0,0,.034),(-.34,.03,.02,.020),(-.52,.07,.05,.010)], k=.03, col='bark'); s.chain([(.42,.05,-.05,.03),(.25,.20,-.12,.018),(.12,.29,-.16,.009)], k=.03, col='bark'); s.chain([(-.12,.0,0,.022),(-.24,-.10,.05,.012),(-.34,-.14,.07,.007)], k=.02, col='bark')
        sculpted('am_branch', s, .011)
    if which == 'boa':                                                             # straight along x, head at +x; BoaHazard bends it. In meters
        s = Sculpt(dict(fur='#3f9a3a', white='#f0f0d8', belly='#d9d56a', dark='#7a2430')); L_ = 7.5; s.chain([(-L_,0,0,.03),(-L_*.8,0,0,.10),(-L_*.5,0,0,.19),(-L_*.28,0,0,.185),(-.55,0,0,.12),(-.16,0,0,.105)], k=.03)
        s.ell((.06,.01,0),(.27,.115,.185),k=.05); s.ell((.27,-.012,0),(.16,.088,.125),k=.05); s.both(lambda z: s.eye((.22,.075,z*.112),.052,(.7,.1,z*.8),'#e8c93a',pupil='slit')); s.chain([(.44,-.030,0,.010),(.18,-.035,.165,.012)],k=.012,col='dark',op='cut'); s.chain([(.44,-.030,0,.010),(.18,-.035,-.165,.012)],k=.012,col='dark',op='cut')
        def pat(s, V, N, C): q = noise3(V, 3, 2); C = mixc(C, s.pal['belly'], smooth(-.35,-.75,N[:,1])*np.clip(s.reg['fur'],0,1)); return mixc(C, s.pal['white'], smooth(.70,.84,np.abs(((V[:,0]*1.45+.25*q) % 1)-.5)*2)*smooth(.35,.75,N[:,1]+.2*q)*np.clip(s.reg['fur'],0,1)*smooth(-.35,-.6,V[:,0])*.95)
        s.build(.021).paint(pattern=pat, furry=('fur',), clump=.12, clump_h=.02, chisel=.2, dab=.14).save('mesh/am_boa.npz')
hz = lambda f, low, col='#f2c878': (L(col), f, low)
SUN = np.array([-5,9,3.5])/np.linalg.norm([-5,9,3.5]); BACK = np.array([-6,7,-9])/np.linalg.norm([-6,7,-9])
def srgb(c): return np.clip(c, 0, 1)**(1/2.2)
def shade(p, n, c, haze, wrap=.35, gain=1.):
    """Bakes the sun, sky and backlight into vertex colours, then the haze: thicker further down."""
    d = np.clip((n @ SUN+wrap)/(1+wrap), 0, 1)[:, None]; b = np.clip(n @ BACK, 0, 1)[:, None]; sky = (.5+.5*n[:, 1:2]); c = c*(np.array([.30,.50,.50])*(.45+.75*sky)+np.array([1.25,1.02,.70])*d+np.array([.9,.72,.40])*b*.55)*gain
    if haze is not None: col, f, low = haze; q = (low+(f-low)*np.clip((p[:, 1]+9)/16, 0, 1))[:, None]; c = c*(1-q)+col*q
    return srgb(c)
def place(V, N, pos, k, yaw): a = np.radians(yaw); R = np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); return (V*k) @ R.T+np.array(pos), N @ R.T
def lowres(n, tris):
    d = np.load(f'mesh/{n}.npz'); m = B.low(f'mesh/{n}.npz', f'mesh/{n}_low.npz', tris); V, F = m['P0'], m['I0']; fn = np.cross(V[F[:,1]]-V[F[:,0]], V[F[:,2]]-V[F[:,0]]); N = np.zeros_like(V); [np.add.at(N, F[:, i], fn) for i in range(3)]; _, i = B.cKDTree(d['V']).query(V, k=6, workers=-1); return V, B.nz(N), F, d['C'][i].mean(1)
def merge(name, parts):
    o = 0; F = []
    for q in parts: F.append(np.asarray(q[3])+o); o += len(q[0])
    return dict(name=name, P=np.vstack([q[0] for q in parts]), N=np.vstack([q[1] for q in parts]), C=np.vstack([q[2] for q in parts]), F=np.vstack(F))
rgba = lambda c, a=1.: np.c_[c, np.broadcast_to(np.asarray(a, float).reshape(-1, 1) if np.ndim(a) else a, (len(c), 1))]
tri = lambda F: F if F.shape[1] == 3 else np.vstack([F[:, [0,1,2]], F[:, [0,2,3]]])
def ndown(a): return B.nz((a[::2, ::2]+a[1::2, ::2]+a[::2, 1::2]+a[1::2, 1::2])/4)
def textured(n, tris, S, scale):
    d = np.load(f'mesh/{n}.npz'); m = B.low(f'mesh/{n}.npz', f'mesh/{n}_low.npz', tris); m['T'] = B.tangents(m); im, nm, ok = B.bake(m, d, S); im = srgb(im*1.12); nn = n[3:]; B.png(im, f'{OUT}/{nn}_albedo.png'); B.png(ndown(nm)*.5+.5 if S > 1024 else nm*.5+.5, f'{OUT}/{nn}_normal.png'); print(nn, len(m['F']), 'tris, texels %.0f%%' % (ok.mean()*100)); return dict(name=nn, P=m['P']*scale, N=m['N'], U=m['U'], T=m['T'], F=m['F'])


def root():
    """The Root Loop, in meters about the scene's RootLoop landing surface."""
    os.makedirs('mesh', exist_ok=True)
    s = Sculpt(dict(P, moss='#7e9a42'))
    s.chain([(2.5,-.54,-.45,.38), (1.65,-1.02,-.2,.35), (.82,-1.48,.08,.30),
             (-.25,-1.60,.20,.29), (-1.13,-1.36,.12,.26), (-1.48,-.92,.06,.24),
             (-1.42,-.53,0,.23), (-1.00,-.28,0,.25), (.12,-.22,0,.24),
             (1.12,-.27,-.05,.16)], k=.15, col='root')
    # Secondary roots tether the curl to the underside of the deck.
    s.chain([(2.40,-.56,.32,.19), (1.58,-1.20,.48,.15), (.70,-1.62,.46,.11),
             (-.34,-1.73,.33,.07), (-.95,-1.57,.27,.025)], k=.09, col='bark')
    s.chain([(1.25,-.31,-.16,.15), (.64,-.27,-.54,.19), (-.53,-.26,-.56,.18),
             (-1.13,-.32,-.41,.13)], k=.12, col='bark')
    s.box((-.02,-.15,0), (1.16,.15,.83), k=.12, col='moss', rd=.12)
    s.box((0,.24,0), (1.7,.24,1.1), k=.015, col='moss', op='cut', rd=0)
    for x, y, z, size in ((-.96,-.43,.48,.18), (-.76,-.48,.56,.13),
                          (.49,-.41,.53,.20), (.69,-.48,.51,.11)):
        s.ell((x,y,z), (size,.04,size*.64), (14,0,8), k=.035, col='fungus')
    def pat(s, v, n, c):
        patches = smooth(-.25, .32, noise3(v, 5, 21, 2))
        return mixc(c, L('#536c33'), patches * np.clip(s.reg['moss'], 0, 1) * .53)

    sculpted('am_root_loop', s, .035, pattern=pat, chisel_size=.24, dab=.09)
    v, n, f, c = lowres('am_root_loop', 3500)
    glbout.write(f'{OUT}/root_loop.glb', [dict(name='root_loop', P=v, N=n, F=f, C=rgba(srgb(c)))])


TREES = ((-10.5,-9,5.6,0,.20,.75,'#8fc0a0'),(9.5,-11,6.2,40,.26,.80,'#8fc0a0'),(-2.6,-22,6.5,80,.52,.92,'#e0c884'),(16,-24,7,10,.50,.90,'#9cc4a4'),(-19,-25,7,130,.52,.90,'#b8c890'),(5.5,-38,8,200,.72,.96,'#f0cf88'),(-11,-42,8,20,.74,.97,'#f4d28a'),(24,-44,8,90,.74,.96,'#b9d0a8'),(-31,-44,8,250,.74,.96,'#b9d0a8'),(-24,-13,6.4,200,.34,.84,'#8fc0a0'),(25,-15,6.6,300,.36,.84,'#8fc0a0'),(38,-46,8,30,.76,.97,'#b9d0a8'))
CANOPY = ((-10,9.8,-9,1.1,0,.10,'#8fc0a0'),(10,10.4,-10,1.2,30,.16,'#8fc0a0'),(0,12.6,-14,1.3,0,.30,'#e0c884'),(-19,11,-26,1.9,10,.52,'#cfcf90'),(17,12,-26,1.9,0,.50,'#9cc4a4'),(4,16,-34,1.9,0,.62,'#f0cf88'),(-21,11.5,-12,1.4,60,.22,'#8fc0a0'),(22,12,-13,1.4,100,.26,'#8fc0a0'))
BUSH = ((-9,-5.2,-5,1.5,0,.12,.6,'#7fb8a0'),(9,-5.6,-6,1.6,20,.15,.6,'#7fb8a0'),(0,-7.6,-9,1.9,0,.30,.8,'#a8c896'),(-14,-7,-18,2.6,0,.55,.9,'#c8cc90'),(13,-7,-18,2.6,0,.52,.9,'#a0c8a4'),(1,-9,-30,3.4,0,.74,.97,'#eccf8c'),(-20,-6,-9,1.9,50,.25,.7,'#7fb8a0'),(20,-6.4,-10,1.9,80,.27,.7,'#7fb8a0'),(-26,-8,-32,3.6,0,.72,.96,'#c8cc90'),(27,-8,-32,3.6,0,.72,.96,'#b9d0a8'))
def build():
    root()
    # amazon.tscn places the left instance over the root and drives the right one with its soft platform.
    M = [textured('am_deck', 9000, 2048, 6), {**textured('am_plat', 3200, 1024, 6), 'at': [('plat_left',(-3.75,2.6,0),0), ('plat_right',(3.75,2.6,0),180)]}]
    near = lowres('am_tree', 11000); far = lowres('am_tree', 2200); parts = []
    for x, z, k, y, f, low, col in TREES:
        V, N, F, C = near if f < .3 else far; q = noise3(V*[7,.9,7]+x, 3, 3); C = C*np.clip(1+.95*q, .35, 1.9)[:, None]; C = mixc(C, L('#7d9a3a'), smooth(.0,.55,noise3(V*[1.6,1,1.6]+z, 3, 3)+.35*N[:, 1]-.12*V[:, 1])*.8); p, n = place(V, N, (x,-1.5,z), k, y); parts.append((p, n, rgba(shade(p, n, C, hz(f,low,col))), F))
    V, N, F, C = lowres('am_post', 1800)
    for x, z, y in ((-4.6,-.2,0),(4.4,-.3,70)): p, n = place(V, N, (x,-3.1,z), 6, y); parts.append((p, n, rgba(shade(p, n, C, hz(.02,.92,'#7fb8a0'), gain=.62)), F))
    V, N, F, C = lowres('am_branch', 1500); p, n = place(V, N, (8.0,5.3,-1.6), 6, 0); parts.append((p, n, rgba(shade(p, n, C, hz(.03,.03,'#8fc0a0'), gain=.9)), F)); M.append(merge('back', parts)); print('back verts', sum(len(q[0]) for q in parts))
    warm = ['#12301f','#1f5130','#3f7f38','#8fb242','#e2d56a']; g2 = np.random.default_rng(3); parts = []
    def card(n, cs): d = np.load(f'mesh/{n}.npz'); a = np.tile([0,.5,1,.5], len(d['V'])//4); return d['V'], d['N'], tri(d['F']), d['C'], a*cs
    leaves('g_canopy', [((g2.uniform(-5,5),g2.uniform(-1,1.4),g2.uniform(-1.5,1.5)), (g2.uniform(1.4,2.4),g2.uniform(.7,1.2),1.2)) for _ in range(12)], 330, .74, warm, 2)
    leaves('g_bush', [((g2.uniform(-3,3),g2.uniform(-.4,.4),g2.uniform(-.8,.8)), (1.2,.85,.8)) for _ in range(11)], 210, .60, ['#0f2b24','#1c5038','#2f7a45','#79a83f'], 3, thin=.5)
    for n, lst in (('g_canopy', [(x,y,z,k,a,f,f+.1,c) for x,y,z,k,a,f,c in CANOPY]), ('g_bush', BUSH)):
        V, N, F, C, w = card(n, .22)
        for x, y, z, k, a, f, low, col in lst:
            nl = len(V)//4; keep = np.random.default_rng(int(x*7+z*3) % 997).random(nl) < (.75 if f < .3 else .4); vk = np.repeat(keep, 4); V_, N_, C_, w_ = V[vk], N[vk], C[vk], w[vk]; F_ = tri(np.arange(keep.sum()*4).reshape(-1, 4)); p, nn = place(V_, N_, (x,y,z), k, a); parts.append((p, nn, rgba(shade(p, nn, C_, hz(f,low,col), .6), 1-w_*min(1, k/1.6)), F_))
    leaves('g_sprig', [((-.6,.05,0),(.75,.35,.4)),((-2.4,.35,.2),(.8,.4,.45)),((1.6,1.5,-.8),(.9,.5,.5)),((3.8,1.3,-2.2),(1.6,.8,.9))], 90, .55, warm, 6); V, N, F, C, w = card('g_sprig', .16); p, nn = place(V, N, (8.0,5.35,-1.6), 1, 0); parts.append((p, nn, rgba(shade(p, nn, C, hz(.03,.03,'#8fc0a0'), .6), 1-w), F)); M.append(merge('leaves', parts))
    g3 = np.random.default_rng(5); parts = []; n1 = 300; blades('g_grass', [(g3.uniform(-7.8,7.8),-.03,g3.choice([-1.45,1.42])+g3.uniform(-.14,.14)) for _ in range(n1)], .34, .06, ['#7fa03a','#5e8a34','#a9bd4d'], 1, seg=3); fern = []; dr = []
    for cx, cz in ((-7.3,-1.2),(-6.2,-1.5),(-2.2,-1.45),(2.6,-1.4),(6.6,-1.3),(7.4,-1.0)):
        for k in range(11): a = 2*np.pi*k/11+g3.uniform(-.2,.2); fern.append((cx,-.05,cz)); dr.append((np.cos(a),0,np.sin(a)))
    blades('g_fern', fern, 1.0, .20, ['#3f8a45','#5fa548','#2e7040'], 2, .75, 5, dr)
    for n, seg, s in (('g_grass',3,.10),('g_fern',5,.12)): d = np.load(f'mesh/{n}.npz'); t = np.tile(np.repeat(np.arange(seg+1)/seg, 3), len(d['V'])//((seg+1)*3)); parts.append((d['V'], d['N'], rgba(shade(d['V'], d['N'], d['C'], None, .7, 1.25), 1-s*t*t), tri(d['F'])))
    M.append(merge('grass', parts))
    v = [(x+q, z) for x, z, q in ((-8.6,-2.6,0),(-6.1,-3.4,.2),(.6,-3.0,0),(12.4,-3,0))]; parts = []                    # hanging lianas behind the fight
    for i, (x, z) in enumerate(v):
        t = np.linspace(0, 1, 12); ln = (6.4,4.6,3.6,6.0)[i]; c = np.c_[x+.25*np.sin(t*4+i), 13.5-(ln+3)*t, np.full(12, z)]; r = .085*(1-.35*t); a = np.arange(6)*np.pi/3; pts = (c[:, None]+np.stack([np.cos(a), 0*a, np.sin(a)], -1)[None]*r[:, None, None]).reshape(-1, 3); nn = np.tile(np.stack([np.cos(a), 0*a, np.sin(a)], -1), (12, 1)); F = np.array([(j*6+q, j*6+(q+1) % 6, (j+1)*6+(q+1) % 6, (j+1)*6+q) for j in range(11) for q in range(6)]); parts.append((pts, nn, rgba(shade(pts, nn, np.tile(L('#4a4030'), (len(pts), 1)), hz(.10,.2,'#8fc0a0')), 1-.35*np.repeat(t, 6)**2), tri(F)))
    M.append(merge('lianas', parts))
    g4 = np.random.default_rng(8); n = 90; c = np.c_[g4.uniform(-15,15,n), g4.uniform(-3,11,n), g4.uniform(-7,2.5,n)]; s = g4.uniform(.018,.05,n); o = np.array([[-1,-1],[1,-1],[1,1],[-1,1]]); M.append(dict(name='motes', P=np.repeat(c, 4, 0), N=np.tile([0,0,1.], (n*4, 1)), U=np.tile(o*.5+.5, (n, 1)), C=np.c_[np.repeat(s*10, 4), np.repeat(g4.uniform(0,1,(n,3)), 4, 0)], F=np.array([(i*4,i*4+1,i*4+2) for i in range(n)]+[(i*4,i*4+2,i*4+3) for i in range(n)])))
    g5 = np.random.default_rng(9); n = 46; c = np.c_[g5.uniform(-1,1,n), g5.uniform(0,1,n), g5.uniform(-1,1,n)]; M.append(dict(name='falling', P=np.repeat(c, 4, 0), N=np.tile([0,0,1.], (n*4, 1)), U=np.tile(o*.5+.5, (n, 1)), C=np.c_[np.repeat(srgb(np.array([L(q) for q in ('#8fb242','#e2d56a','#3f7f38','#c9a23c')])[g5.integers(0,4,n)]), 4, 0), np.repeat(g5.uniform(0,1,n), 4)], F=np.array([(i*4,i*4+1,i*4+2) for i in range(n)]+[(i*4,i*4+2,i*4+3) for i in range(n)])))
    glbout.write(f'{OUT}/amazon.glb', M)
GIRTH, HEAD = 1.28, 1.5
def boa():
    import json; m = textured('am_boa', 3600, 1024, 1); d = np.load('mesh/am_boa.npz'); n = 30; L_ = 7.5; xs = np.linspace(-L_, 0, n); u = (np.clip(m['P'][:, 0], -L_, 0)+L_)/L_*(n-1); i = np.clip(np.floor(u).astype(int), 0, n-2); f = u-i; f = f*f*(3-2*f); J = np.zeros((len(u), 4), int); W = np.zeros((len(u), 4)); J[:, 0], J[:, 1] = i, i+1; W[:, 0], W[:, 1] = 1-f, f; jaw = np.clip((m['P'][:, 0]-.04)/.10, 0, 1)*np.clip((-.028-m['P'][:, 1])/.012, 0, 1); hd = m['P'][:, 0] > 0; J[hd] = [n-1, n, 0, 0]; W[hd] = np.c_[1-jaw, jaw, 0*jaw, 0*jaw][hd]
    parts = dict(m, J=J, W=W); ey = json.loads(str(d['eyes'])) if 'eyes' in d.files else []; print('eyes', len(ey), ey[:1])
    im = np.array(Image.open(f'{OUT}/boa_albedo.png')).astype(np.float32)/255; S = len(im); EP, EN, EU, EF = [], [], [], []; o = len(m['P'])
    for e in ey:
        c, l = np.array(e['c'], float), np.array(e['look'], float); l /= np.linalg.norm(l); up = np.array([0,1.,0]); sd = B.nz(np.cross(up, l)); u2 = np.cross(l, sd); Q, R_ = 14, 7
        for a in range(R_+1):
            ph = np.pi*.6*a/R_
            for j in range(Q): t = 2*np.pi*j/Q; v = l*np.cos(ph)+(sd*np.cos(t)+u2*np.sin(t))*np.sin(ph); EP.append(c+v*e['r']); EN.append(v); r = min(np.sin(ph) if ph < np.pi/2 else 1, 1)*30; EU.append(((40+r*np.cos(t))/S, (S-40-r*np.sin(t))/S))
        for a in range(R_):
            for j in range(Q): p, q = a*Q+j+o, a*Q+(j+1) % Q+o; EF += [(p, p+Q, q+Q), (p, q+Q, q)]
        o += (R_+1)*Q
    if ey:
        T = np.zeros((len(EP), 4)); T[:, 0] = 1; T[:, 3] = 1; JJ = np.zeros((len(EP), 4), int); JJ[:, 0] = n-1; WW = np.zeros((len(EP), 4)); WW[:, 0] = 1
        U = m['U']*[1, 1-80/S]; m2 = dict(m, U=U); im2, nm2, _ = B.bake(m2, d, S); im2 = srgb(im2*1.1); X, Y = np.meshgrid(np.arange(80)-39.5, 39.5-np.arange(80)); rr = np.hypot(X, Y)/32; col = np.tile(L('#e8c93a')*1.1, (80,80,1)); col = np.where((np.hypot(X/5, Y/24) < 1)[..., None], .01, col); col = np.where((rr > .93)[..., None], .02, col); col = np.where((np.hypot(X-8, Y-10) < 4)[..., None], 1., col); im2[S-80:, :80] = srgb(col); nm2[S-80:, :80] = (0,0,1); B.png(im2, f'{OUT}/boa_albedo.png'); B.png(nm2*.5+.5, f'{OUT}/boa_normal.png'); a, b, c_ = [np.array(EP)[EF[20][q]-len(m['P'])] for q in range(3)]
        flip = np.cross(b-a, c_-a) @ np.array(EN)[EF[20][0]-len(m['P'])] < 0; EF = np.array(EF); EF = EF[:, ::-1] if flip else EF
        parts = dict(name='boa', P=np.vstack([m['P'], EP]), N=np.vstack([m['N'], EN]), U=np.vstack([U, EU]), T=np.vstack([m['T'], T]), J=np.vstack([J, JJ]), W=np.vstack([W, WW]), F=np.vstack([m['F'], EF]))
    x = parts['P'][:, 0]; h = np.clip(x/.05+1, 0, 1)[:, None]; parts['P'] = np.c_[np.where(x > 0, x*HEAD, x), parts['P'][:, 1:]*(GIRTH*(1-h)+HEAD*h)]
    glbout.write(f'{OUT}/boa.glb', [parts], [(f'b{i:02d}', (x, 0, 0)) for i, x in enumerate(xs)]+[('jaw', (.03, -.03, 0))])
if __name__ == '__main__':
    if sys.argv[1] == 'sculpt': sculpt(sys.argv[2])
    if sys.argv[1] == 'root': root()
    if sys.argv[1] == 'build': build()
    if sys.argv[1] == 'boa': boa()
    if sys.argv[1] == 'export':
        import shutil; from export import ROOT, TEXTURE, STATIC; D = f'{ROOT}/stages/amazon/art'; os.makedirs(D, exist_ok=True)
        for f in os.listdir(OUT):
            shutil.copy(f'{OUT}/{f}', D); i = f'{D}/{f}.import'
            if not os.path.exists(i): open(i, 'w').write(TEXTURE if f.endswith('.png') else STATIC)
        print('wrote', D)
