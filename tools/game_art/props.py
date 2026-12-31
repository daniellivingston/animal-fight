"""The guests' things: frisbee, toaster, butter, coffee and its pot. Small vertex-painted meshes in glb/props/, in meters.   python props.py frisbee"""
import sys, os, numpy as np
from bodies_guests import *
from bake import low, nz
from glbout import write
from scipy.spatial import cKDTree
def frisbee(k=40):
    """A red disc with a rolled rim and two white arcs that show it spinning. Lies flat, its top toward +y."""
    a = np.linspace(-.5*np.pi, .5*np.pi, 7); rim = [(.262+.020*np.cos(q), .010-.026*np.sin(q)) for q in a]
    q = np.array([(0,.050), (.075,.050), (.080,.046), (.092,.046), (.097,.050), (.140,.049), (.190,.046), (.225,.042)]+rim+[(.246,.0), (.238,.024), (.190,.032), (.0,.036)]); t = nz(np.gradient(q, axis=0)); n = np.c_[-t[:,1], t[:,0]]; w = np.arange(k)*2*np.pi/k
    P = np.stack([np.outer(q[:,0], np.cos(w)), np.repeat(q[:,1:], k, 1), np.outer(q[:,0], np.sin(w))], -1).reshape(-1, 3); N = np.stack([np.outer(n[:,0], np.cos(w)), np.repeat(n[:,1:], k, 1), np.outer(n[:,0], np.sin(w))], -1).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(len(q)-1), np.arange(k), indexing='ij'); m = (j+1) % k; f = np.stack([i*k+j, i*k+m, i*k+k+m, i*k+k+j], -1).reshape(-1, 4); F = np.r_[f[:, [0,1,2]], f[:, [0,2,3]]]; c = np.cross(P[F[:,1]]-P[F[:,0]], P[F[:,2]]-P[F[:,0]]); F = F[np.linalg.norm(c, axis=1) > 1e-9]
    if N[0, 1] < 0: N = -N
    c = np.cross(P[F[:,1]]-P[F[:,0]], P[F[:,2]]-P[F[:,0]]); flip = (c*N[F].sum(1)).sum(1) < 0; F[flip] = F[flip][:, ::-1]
    C = np.tile(hexc('#e0261f'), (len(P), 1)); row = np.repeat(np.arange(len(q)), k); C[(row == 2) | (row == 3)] = hexc('#a3140f'); C[(row >= 5) & (row <= 6) & (np.abs(np.cos(np.tile(w, len(q)))) > .55)] = hexc('#fff4e4'); C[row >= len(q)-4] = hexc('#b81a15')
    return P, N, F, np.c_[C, np.ones(len(P))]
def pat():
    s = Pal(dict(pat='#ffd548')); s.box((0,0,0),(.27,.105,.23), col='pat', rd=.045); return s.build(.006).paint(dab=.08, dab_n=.25, chisel=.3, furry=()), 300
def drop():
    s = Pal(dict(coffee='#4a2612', foam='#c98a4a')); s.ell((.03,0,0),(.17,.15,.15), k=.05, col='coffee'); s.cone((-.02,0,0),(-.34,.03,0),.12,.02, k=.06, col='coffee'); s.ell((-.28,.13,.03),(.055,.055,.055), k=.02, col='coffee'); s.ell((-.12,-.17,-.02),(.045,.045,.045), k=.02, col='coffee')
    def p(s, V, N, C): return mixc(mixc(C, s.pal['foam'], smooth(.25,.75,N[:,1])*.75), hexc('#fff1d8'), smooth(.93,.98,(N @ U((.35,.75,.55)))))
    return s.build(.006).paint(pattern=p, dab=.06, dab_n=.15, chisel=.1, furry=()), 500
def rbox(c, h, r, col, seg=3):
    """A box with round edges, one colour."""
    h = np.array(h, float); r = min(r, h.min()*.999); P, N, F = [], [], []; k = 2*(seg+1)
    for ax in range(3):
        for sg in (1, -1):
            u, v = (ax+1) % 3, (ax+2) % 3; line = lambda e: np.r_[-e+r*(1-np.cos(np.linspace(0, np.pi/2, seg+1))), e-r*(1-np.cos(np.linspace(np.pi/2, 0, seg+1)))]; A, B = np.meshgrid(line(h[u]), line(h[v]), indexing='ij'); p = np.zeros((k*k, 3)); p[:, ax] = sg*h[ax]; p[:, u], p[:, v] = A.ravel(), B.ravel()
            i = np.clip(p, -(h-r), h-r); n = nz(p-i); o = sum(map(len, P)); P.append(i+n*r); N.append(n); g = np.arange(k*k).reshape(k, k)+o; q = np.stack([g[:-1,:-1], g[1:,:-1], g[1:,1:], g[:-1,1:]], -1).reshape(-1, 4); q = q if sg > 0 else q[:, ::-1]; F += [q[:, [0,1,2]], q[:, [0,2,3]]]
    P, N = np.vstack(P)+c, np.vstack(N); return P, N, np.vstack(F), np.tile([*hexc(col), 1.], (len(P), 1))
def toaster():
    """The slot sits off centre: whoever sits on the toast has to fit in as well."""
    m = [rbox((0,.46,0),(.74,.38,.50),.17,'#d3dbe0',5), rbox((0,.34,0),(.752,.045,.512),.17,'#4f7fd8',5), rbox((0,.05,0),(.69,.06,.45),.05,'#33383f'), rbox((0,.838,-.27),(.62,.014,.13),.013,'#241d1a',1), rbox((0,.846,-.27),(.58,.010,.09),.009,'#ff9a3a',1), rbox((-.755,.46,0),(.012,.24,.035),.01,'#33383f',1), rbox((-.82,.30,0),(.075,.045,.10),.04,'#d8453a',2)]
    m[1][0][:, 1] = .34+np.sign(m[1][0][:, 1]-.34)*.045; at = np.cumsum([0]+[len(q[0]) for q in m]); return np.vstack([q[0] for q in m]), np.vstack([q[1] for q in m]), np.vstack([q[2]+k for q, k in zip(m, at)]), np.vstack([q[3] for q in m])
def pot():
    s = Pal(dict(steel='#c4ccd2', dark='#1f1c1e', lid='#aab4bc')); s.cone((0,.02,0),(0,.20,0),.17,.135, k=.02, col='steel'); s.cone((0,.24,0),(0,.44,0),.115,.165, k=.02, col='steel'); s.cone((0,.47,0),(0,.53,0),.15,.05, k=.02, col='lid'); s.ell((0,.60,0),(.04,.04,.04), k=.01, col='dark'); s.cone((.12,.40,0),(.22,.46,0),.05,.02, k=.03, col='steel'); s.chain([(-.13,.44,0,.028),(-.28,.42,0,.028),(-.27,.18,0,.026)], k=.02, col='dark')
    def p(s, V, N, C): a = np.arctan2(V[:,2], V[:,0])*8/(2*np.pi); return C*(1-.16*(np.floor(a) % 2)*np.clip(s.reg['steel'],0,1))[:, None]                                    # eight sides, like the real one
    return s.build(.006).paint(pattern=p, dab=.06, dab_n=.12, chisel=.1, furry=()), 900
def fish():
    """A sockeye in its best suit: green head, red back. Nose toward +x."""
    s = Pal(dict(red='#d8432f', head='#5f7d4b', belly='#f2d9c0', fin='#a32d24', dark='#1c1512')); s.chain([(-.30,0,0,.045),(-.10,.005,0,.115),(.10,.005,0,.120),(.24,.0,0,.085)], k=.05, flat=((0,0,1),.62), col='red')
    s.chain([(.22,.005,0,.090),(.33,-.005,0,.060),(.385,-.022,0,.028)], k=.04, flat=((0,0,1),.66), col='head'); s.chain([(.24,-.045,0,.050),(.355,-.070,0,.022)], k=.02, flat=((0,0,1),.6), col='head')                      # the hooked jaw of the season
    for y, l in ((.15,-.50),(-.13,-.48)): s.chain([(-.29,0,0,.045),(-.39,y*.6,0,.052),(l,y,0,.018)], k=.03, flat=((0,0,1),.30), col='fin')
    s.chain([(.06,.10,0,.05),(-.04,.175,0,.030),(-.12,.165,0,.012)], k=.03, flat=((0,0,1),.3), col='fin'); s.chain([(-.08,-.09,0,.035),(-.16,-.155,0,.014)], k=.02, flat=((0,0,1),.3), col='fin'); s.both(lambda z: s.chain([(.14,-.05,z*.06,.030),(.02,-.10,z*.125,.014)], k=.02, col='fin', flat=((0,1,0),.4)))
    s.both(lambda z: s.eye((.285,.028,z*.040),.026,(.2,.1,z),'#e6c34a', psize=.55))
    def p(s, V, N, C): x, y, z = V.T; f = np.clip(s.reg['red'], 0, 1); C = mixc(C, s.pal['belly'], smooth(-.35,-.75,N[:,1])*f*.9); C = mixc(C, hexc('#8c1f22'), smooth(.30,.85,N[:,1])*f*.7); return mixc(C, hexc('#ffe9d8'), smooth(.90,.97,N @ U((.25,.75,.6)))*.8)
    return s.build(.006).paint(pattern=p, dab=.06, dab_n=.22, chisel=.15, furry=()), 700
def nut():
    """Refuses to be cracked."""
    s = Pal(dict(shell='#8a5226', cap='#d9b27c', dark='#3a2012')); s.ell((0,0,0),(.21,.185,.185), k=.02, col='shell'); s.cone((.12,0,0),(.255,0,0),.10,.018, k=.05, col='shell'); s.ell((-.135,0,0),(.095,.150,.150), k=.02, col='cap')
    def p(s, V, N, C): a = np.arctan2(V[:,2], V[:,1]); f = np.clip(s.reg['shell'], 0, 1); C = mixc(C, s.pal['dark'], smooth(.35,.95,np.cos(a*7+3*V[:,0]))*f*.55); return mixc(C, hexc('#fff1d8'), smooth(.93,.98,N @ U((.3,.75,.55)))*f)
    return s.build(.005).paint(pattern=p, dab=.05, dab_n=.2, chisel=.2, furry=()), 400
def bone():
    """The bone of every cartoon dog: a shaft with two knuckles at each end. Lies along x."""
    s = Pal(dict(bone='#f3e6c8', shade='#c9ab78')); s.chain([(-.27,0,0,.068),(0,0,0,.052),(.27,0,0,.068)], k=.04, col='bone')
    for x in (-1, 1):
        for y in (-1, 1): s.ell((x*.325,y*.078,0),(.098,.094,.088), k=.035, col='bone')
    def p(s, V, N, C): x, y, z = V.T; C = mixc(C, s.pal['shade'], smooth(.050,.0,np.abs(y))*smooth(.30,.42,np.abs(x))*.75); C = mixc(C, s.pal['shade'], smooth(.2,-.9,N[:,1])*.35); return mixc(C, hexc('#fffaf0'), smooth(.90,.97,N @ U((.3,.75,.55))))
    return s.build(.005).paint(pattern=p, dab=.05, dab_n=.2, chisel=.12, furry=()), 700
def stream():
    s = Pal(dict(coffee='#4a2612')); s.cone((0,0,0),(0,-.42,0),.030,.022, col='coffee'); return s.build(.005).paint(dab=.05, dab_n=.1, chisel=0, furry=()), 120
def venom():
    s = Pal(dict(v='#a8c832')); s.ell((.03,0,0),(.15,.12,.12), k=.05, col='v'); s.cone((-.02,0,0),(-.36,.02,0),.10,.018, k=.06, col='v'); s.ell((-.30,.11,.03),(.045,.045,.045), k=.02, col='v'); s.ell((-.14,-.14,-.02),(.036,.036,.036), k=.02, col='v')
    def p(s, V, N, C): return mixc(mixc(C, hexc('#e6f08a'), smooth(.2,.8,N[:,1])*.8), hexc('#fbffe0'), smooth(.93,.98,(N @ U((.35,.75,.55)))))
    return s.build(.006).paint(pattern=p, dab=.06, dab_n=.15, chisel=.1, furry=()), 420
def shed(n, clip='idle', cell=.030, up=.7, light='#f3e8c4', dark='#b09a68'):
    """An empty skin: the fighter's own mesh in its stance, dry and pale, with a ghost of its markings."""
    import importlib; from PIL import Image
    r = importlib.import_module(n+'_moves').animate(); m = np.load(f'mesh/{n}_game.npz'); R, X = r.anims[clip][0]; P, N = np.zeros_like(m['P'], float), np.zeros_like(m['N'], float)
    for i, b in enumerate(r.names):
        w = (m['W']*(m['J'] == i)).sum(1)[:, None]; P += w*((m['P']-r.J[b]*r.k) @ R[b].T+X[b]*r.k); N += w*(m['N'] @ R[b].T)
    a = np.asarray(Image.open(f'glb/{n}/{n}_albedo.png').convert('L'), float)/255; h, w = a.shape; q = a[np.clip((m['U'][:, 1]*h).astype(int), 0, h-1), np.clip((m['U'][:, 0]*w).astype(int), 0, w-1)]; q = np.clip((q-np.quantile(q, .1))/(np.quantile(q, .9)-np.quantile(q, .1)), 0, 1)
    _, i, inv = np.unique(np.round(P/cell).astype(int), axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1); c = np.bincount(inv); av = lambda v: np.stack([np.bincount(inv, v[:, j])/c for j in range(v.shape[1])], 1)          # one vertex per cell
    F = inv[m['F']]; F = F[(F[:,0] != F[:,1]) & (F[:,1] != F[:,2]) & (F[:,0] != F[:,2])]; F = np.unique(F, axis=0); C = mixc(np.tile(hexc(dark), (len(c), 1)), hexc(light), av(q[:, None])[:, 0]); return av(P)-(0,up,0), nz(av(N)), F, np.c_[C, np.ones(len(C))]
skin = lambda: shed('cobra')
def vine(l=12., step=.10):
    """Two stems twisted around each other, straight down from the origin, with heart-shaped leaves. The vine shader bends it. Alpha: 1 stem, 0 leaf."""
    g = np.random.default_rng(4); P, N, F, K = [], [], [], []
    def add(p, n, f, c, a): F.append(np.asarray(f)+sum(map(len, P))); P.append(p); N.append(n); K.append(np.c_[c, np.full(len(p), a)])
    y = np.arange(0, l+1e-6, step); a = np.arange(7)*2*np.pi/7; stems = ((0, .056, .054, '#6b4a26', 6.), (np.pi, .056, .046, '#5f7d30', 6.), (1.2, .112, .015, '#8fb04a', -4.3))       # two stems and a tendril the other way round
    for h, out, r, col, turn in stems:
        w = h+turn*y; end = np.clip((l-y)/.5, .12, 1)[:, None]; m = np.c_[np.cos(w)*out, -y, np.sin(w)*out]*np.c_[end, np.ones_like(end), end]; n = np.stack([np.cos(a), 0*a, np.sin(a)], 1); n = np.broadcast_to(n, (len(y), 7, 3)); p = m[:, None]+n*r*end[:, None]
        shade = .80+.22*np.sin(w*1.0+1)[:, None]*np.ones(7)+g.uniform(-.10, .10, (len(y), 7)); c = mixc(np.tile(hexc(col), (len(y)*7, 1)), hexc('#9db04c'), np.repeat(smooth(.3, .9, np.sin(y*2.3+h)*.5+.5), 7)*.35)*shade.reshape(-1, 1)
        i, j = np.meshgrid(np.arange(len(y)-1), np.arange(7), indexing='ij'); k = (j+1) % 7; q = np.stack([i*7+j, i*7+k, i*7+7+k, i*7+7+j], -1).reshape(-1, 4); add(p.reshape(-1, 3), n.reshape(-1, 3), np.r_[q[:, [0,1,2]], q[:, [0,2,3]]], c, 1.)
    rib = np.array([0, .16, .42, .72, 1.]); wide = np.array([.10, .36, .42, .24, 0.])                                                              # half width along the midrib
    for i, t in enumerate(np.arange(.25, l-.05, .27)):
        z = i*2.4+g.uniform(-.5, .5); L = g.uniform(.24, .36); d = np.array([np.cos(z), 0, np.sin(z)]); down = np.array([0, -1., 0]); s = np.cross(d, down); drop = .35+.55*rib
        m = np.array([0, -t, 0])+d*.08+L*(d*(rib*(1-.30*rib))[:, None]+down*(rib*drop)[:, None]); lift = np.cross(s, d*.8+down*.6); p = np.vstack([m, m+s*(wide*L)[:, None]+lift*(wide*L*.35)[:, None], m-s*(wide*L)[:, None]+lift*(wide*L*.35)[:, None]]); n = np.vstack([np.tile(lift, (5, 1)), np.tile(lift-s*.4, (5, 1)), np.tile(lift+s*.4, (5, 1))])
        f = [q for e in range(4) for q in ((e, e+1, e+6), (e, e+6, e+5), (e, e+11, e+1), (e, e+10, e+11))]; col = mixc(np.tile(hexc(('#3f8a34','#56a03a','#2f7436')[i % 3]), (15, 1)), hexc('#a4cc50'), np.r_[np.full(5, .30), np.zeros(10)]+np.tile(rib, 3)*.15); add(p, nz(n), f, col, 0.)
    return np.vstack(P), np.vstack(N), np.vstack(F), np.vstack(K)
def mesh(n, s, tris):
    s.save(f'mesh/p_{n}.npz'); m = low(f'mesh/p_{n}.npz', f'mesh/p_{n}_low.npz', tris); P, I = m['P0'], m['I0']; d, i = cKDTree(s.V).query(P, k=6); w = 1/(d+1e-3); C = (s.C[i]*w[..., None]).sum(1)/w.sum(1)[:, None]
    fn = np.cross(P[I[:,1]]-P[I[:,0]], P[I[:,2]]-P[I[:,0]]); N = np.zeros_like(P); [np.add.at(N, I[:, j], fn) for j in range(3)]; return P, nz(N), I, np.c_[C, np.ones(len(C))]
if __name__ == '__main__':
    os.makedirs('glb/props', exist_ok=True)
    for n in sys.argv[1:]: o = globals()[n](); P, N, I, C = o if len(o) == 4 else mesh(n, *o); write(f'glb/props/{n}.glb', [dict(name=n, P=P, N=N, F=I, C=C)])
