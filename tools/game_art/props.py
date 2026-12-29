"""The guests' things: ball, toaster, butter, coffee and its pot. Small vertex-painted meshes in glb/props/, in meters.   python props.py ball"""
import sys, os, numpy as np
from bodies_guests import *
from bake import low, nz
from glbout import write
from scipy.spatial import cKDTree
def ball():
    s = Pal(dict(fur='#cfe23a', seam='#f6f4e4')); s.ell((0,0,0),(.17,.17,.17))
    def pat(s, V, N, C): x, y, z = (V/np.linalg.norm(V, axis=1, keepdims=True)).T; a = np.arctan2(y, x); return mixc(C, s.pal['seam'], smooth(.16,.09,np.abs(z-.52*np.cos(2*a))))       # the seam of every tennis ball
    return s.build(.005).paint(pattern=pat, dab=.05, dab_n=.2, clump=.03, clump_h=.004, chisel=.05, tip_v=.1), 700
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
def stream():
    s = Pal(dict(coffee='#4a2612')); s.cone((0,0,0),(0,-.42,0),.030,.022, col='coffee'); return s.build(.005).paint(dab=.05, dab_n=.1, chisel=0, furry=()), 120
def mesh(n, s, tris):
    s.save(f'mesh/p_{n}.npz'); m = low(f'mesh/p_{n}.npz', f'mesh/p_{n}_low.npz', tris); P, I = m['P0'], m['I0']; d, i = cKDTree(s.V).query(P, k=6); w = 1/(d+1e-3); C = (s.C[i]*w[..., None]).sum(1)/w.sum(1)[:, None]
    fn = np.cross(P[I[:,1]]-P[I[:,0]], P[I[:,2]]-P[I[:,0]]); N = np.zeros_like(P); [np.add.at(N, I[:, j], fn) for j in range(3)]; return P, nz(N), I, np.c_[C, np.ones(len(C))]
if __name__ == '__main__':
    os.makedirs('glb/props', exist_ok=True)
    for n in sys.argv[1:]: o = globals()[n](); P, N, I, C = o if len(o) == 4 else mesh(n, *o); write(f'glb/props/{n}.glb', [dict(name=n, P=P, N=N, F=I, C=C)])
