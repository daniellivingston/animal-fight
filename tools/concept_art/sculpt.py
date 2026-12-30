"""Implicit-surface sculpting: smooth-blended primitives -> mesh with painted vertex colours.
x = forward, y = up, z = toward camera (the animal's right side when facing +x)."""
import numpy as np, time
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from skimage import measure

def rot(rx=0, ry=0, rz=0):
    a, b, c = np.radians([rx, ry, rz])
    X = np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
    Y = np.array([[np.cos(b),0,np.sin(b)],[0,1,0],[-np.sin(b),0,np.cos(b)]])
    Z = np.array([[np.cos(c),-np.sin(c),0],[np.sin(c),np.cos(c),0],[0,0,1]])
    return Z @ Y @ X

def hexc(h):
    h = h.lstrip('#'); c = np.array([int(h[i:i+2], 16) for i in (0, 2, 4)]) / 255.0
    return c
def lin(c): c = np.asarray(c); return np.where(c <= .04045, c/12.92, ((c+.055)/1.055)**2.4)
def smooth(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)

class Sculpt:
    def __init__(s, pal):
        s.pal = {k: hexc(v) for k, v in pal.items()}
        s.ops, s.eyes, s.stack = [], [], [(np.eye(3), np.zeros(3), 1.0)]; s.tag = ''; s.marks = {}
    # --- transforms
    def frame(s, pos=(0,0,0), r=(0,0,0), scale=1.0):
        R, t, k = s.stack[-1]
        s.stack.append((R @ rot(*r), t + R @ (np.array(pos, float) * k), k * scale)); return s
    def __enter__(s): return s
    def __exit__(s, *a): s.stack.pop()
    def mark(s, name): s.marks[name] = s.stack[-1]
    def local(s, name, V): R, t, k = s.marks[name]; return (V-t) @ R / k
    def _w(s, p): R, t, k = s.stack[-1]; return R @ (np.array(p, float) * k) + t
    def _k(s): return s.stack[-1][2]
    # --- primitives
    def ell(s, c, r, rt=(0,0,0), k=.08, col='fur', op='add'):
        R, t, sc = s.stack[-1]; r = np.broadcast_to(np.array(r, float), 3) * sc
        s.ops.append(dict(t='e', c=s._w(c), R=R @ rot(*rt), r=r, k=k*sc, tag=s.tag, col=col, op=op, ax=(R @ rot(*rt))[:, int(np.argmax(r))]))
    def cone(s, a, b, ra, rb, k=.08, col='fur', op='add', flat=None):
        """Round cone a->b. flat=(axis, factor) squashes across an axis (local space)."""
        sc = s._k(); A, B = s._w(a), s._w(b)
        o = dict(t='c', a=A, b=B, ra=ra*sc, rb=rb*sc, k=k*sc, tag=s.tag, col=col, op=op, ax=(B-A)/(np.linalg.norm(B-A)+1e-9), flat=None)
        if flat is not None:
            n = s.stack[-1][0] @ np.array(flat[0], float); o['flat'] = (n/np.linalg.norm(n), flat[1])
        s.ops.append(o)
    def box(s, c, r, rt=(0,0,0), k=.04, col='fur', op='add', rd=.02):
        R, t, sc = s.stack[-1]; Q = R @ rot(*rt); r = np.array(r, float)*sc
        s.ops.append(dict(t='b', c=s._w(c), R=Q, r=r, rd=rd*sc, k=k*sc, tag=s.tag, col=col, op=op, ax=Q[:, int(np.argmax(r))]))
    def chain(s, pts, k=.08, col='fur', op='add', flat=None):
        for p, q in zip(pts, pts[1:]): s.cone(p[:3], q[:3], p[3], q[3], k, col, op, flat)
    def both(s, f):
        for z in (1, -1): f(z)
    def eye(s, c, r, look, iris, pupil='round', sclera='#1a1210', psize=.42, shine=0.):
        """shine: the size of a big catchlight with a small one across from it, for a puppy's wet eyes. 0: the usual glint."""
        R = s.stack[-1][0]; l = R @ np.array(look, float)
        s.eyes.append(dict(c=s._w(c).tolist(), r=r*s._k(), look=(l/np.linalg.norm(l)).tolist(), up=(R @ np.array([0,1.,0])).tolist(),
                           iris=hexc(iris).tolist(), sclera=hexc(sclera).tolist(), pupil=pupil, psize=psize, shine=shine))
    # --- distance
    def dist(s, o, P):
        if o['t'] == 'e':
            q = (P - o['c']) @ o['R']; r = o['r']
            k0 = np.sqrt(((q/r)**2).sum(-1)); k1 = np.sqrt(((q/r**2)**2).sum(-1)) + 1e-9
            return k0*(k0-1)/k1
        if o['t'] == 'b':
            q = np.abs((P-o['c']) @ o['R'])-(o['r']-o['rd']); return np.sqrt((np.maximum(q, 0)**2).sum(-1))+np.minimum(q.max(-1), 0)-o['rd']
        a, b, r1, r2 = o['a'], o['b'], o['ra'], o['rb']; m = 1.0
        if o['flat'] is not None:
            n, f = o['flat']; mid = a
            P = P + ((P-mid) @ n)[..., None] * n * (1/f-1); b = b + ((b-mid) @ n) * n * (1/f-1); m = f
        ba = b-a; l2 = ba @ ba; rr = r1-r2; a2 = l2-rr*rr; il2 = 1/(l2+1e-12)
        if a2 <= 0:
            c, r = (a, r1) if r1 > r2 else (b, r2); return (np.sqrt(((P-c)**2).sum(-1))-r)*m
        pa = P-a; y = pa @ ba; z = y-l2; v = pa*l2 - y[..., None]*ba
        x2 = (v*v).sum(-1); y2 = y*y*l2; z2 = z*z*l2; kk = np.sign(rr)*rr*rr*x2
        d = (np.sqrt(np.maximum(x2*a2*il2, 0)) + y*rr)*il2 - r1
        c1 = np.sign(z)*a2*z2 > kk; c2 = np.sign(y)*a2*y2 < kk
        d = np.where(c2, np.sqrt(np.maximum(x2+y2, 0))*il2 - r1, d)
        d = np.where(c1, np.sqrt(np.maximum(x2+z2, 0))*il2 - r2, d)
        return d*m
    def bounds(s, o):
        if o['t'] == 'b': e = np.abs(o['R']*o['r']).sum(1); return o['c']-e, o['c']+e
        if o['t'] == 'e': e = np.sqrt(((o['R']*o['r'])**2).sum(1)); return o['c']-e, o['c']+e
        r = max(o['ra'], o['rb'])
        return np.minimum(o['a']-o['ra'], o['b']-o['rb']), np.maximum(o['a']+o['ra'], o['b']+o['rb'])
    def build(s, h=.012, margin=.16):
        t0 = time.time(); add = [o for o in s.ops if o['op'] == 'add']
        lo = np.min([s.bounds(o)[0] for o in add], 0) - .1; hi = np.max([s.bounds(o)[1] for o in add], 0) + .1
        n = np.ceil((hi-lo)/h).astype(int); D = np.full(n, margin*1.5, np.float32)
        for o in s.ops:
            a, b = s.bounds(o); i0 = np.maximum(((a-margin-lo)/h).astype(int), 0); i1 = np.minimum(np.ceil((b+margin-lo)/h).astype(int)+1, n)
            if (i1 <= i0).any(): continue
            sl = tuple(slice(p, q) for p, q in zip(i0, i1))
            g = np.stack(np.meshgrid(*[lo[j]+h*np.arange(i0[j], i1[j]) for j in range(3)], indexing='ij'), -1).astype(np.float32)
            d = s.dist(o, g).astype(np.float32); c = D[sl]; k = max(o['k'], 1e-4)
            if o['op'] == 'add':
                e = np.maximum(k-np.abs(c-d), 0)/k; D[sl] = np.minimum(c, d) - e*e*k/4
            else:
                e = np.maximum(k-np.abs(c+d), 0)/k; D[sl] = np.maximum(c, -d) + e*e*k/4
        V, F, _, _ = measure.marching_cubes(D, 0.0)
        s.D, s.lo, s.h = D, lo, h; s.F = F[:, ::-1].astype(np.int32); s.G = V; s.V = V*h+lo
        gr = [ndi.map_coordinates(np.gradient(D, axis=i), V.T, order=1) for i in range(3)] if D.size < 4e7 else None
        N = np.stack(gr, -1); s.N = N/(np.linalg.norm(N, axis=1, keepdims=True)+1e-9)
        q = s.V[s.F]; fn = np.cross(q[:,1]-q[:,0], q[:,2]-q[:,0])
        if (fn*s.N[s.F[:,0]]).sum() < 0: s.F = s.F[:, ::-1].copy()
        print(f'mesh {len(V)} verts, grid {tuple(n)}, {time.time()-t0:.1f}s'); return s
    def samp(s, P, A=None): return ndi.map_coordinates(s.D if A is None else A, ((P-s.lo)/s.h).T, order=1, mode='nearest')
    # --- paint
    def remesh_normals(s):
        q = s.V[s.F]; fn = np.cross(q[:,1]-q[:,0], q[:,2]-q[:,0]); N = np.zeros_like(s.V)
        for i in range(3): np.add.at(N, s.F[:, i], fn)
        return N/(np.linalg.norm(N, axis=1, keepdims=True)+1e-12)
    def seeds(s, rng, size, stretch, fl, k=8):
        V = s.V; ns = max(8, int(len(V)*s.h*s.h*.8/(size*size*stretch*.42))); ids = rng.choice(len(V), ns, replace=False)
        _, nb = cKDTree(V[ids]).query(V, k=k); dv = V[:, None]-V[ids][nb]; f = fl[ids][nb]; al = (dv*f).sum(-1)
        pr = np.maximum((dv*dv).sum(-1)-al*al, 0); j = np.argmin(al*al/stretch**2+pr, 1); r = np.arange(len(V))
        return ids, nb[r, j], al[r, j]/(size*stretch), np.sqrt(pr[r, j])/size
    def paint(s, blend=.022, dab=.075, dab_n=.55, seed=1, pattern=None, stretch=2.6, contrast=1.0, dab_v=.07,
              furry=('fur',), clump=.075, clump_h=.030, chisel=.55, chisel_size=.20, tip_v=.42, dab_h=.04,
              flow=None, clump_s=2.3, lit=(.62,.52)):
        """flow(s, V, N, fl) may turn the fur's direction; clump_s is how long a clump is for its width (long and thin: wavy hair); lit: light from below, and how much more from above."""
        rng = np.random.default_rng(seed); V, N = s.V, s.N; vs = V.astype(np.float32)
        W = np.zeros(len(V)); C = np.zeros((len(V), 3)); ax = np.zeros((len(V), 3)); best = np.full(len(V), 9e9)
        s.reg = {}; s.tw = {}
        for o in s.ops:
            d = s.dist(o, vs); d = np.abs(d) if o['op'] != 'add' else np.maximum(d, -.01)
            w = np.exp(-(np.clip(d, 0, None)/blend)**1.5); W += w; C += w[:, None]*s.pal[o['col']]
            s.reg[o['col']] = np.maximum(s.reg.get(o['col'], 0), w)
            s.tw[o['tag']] = np.maximum(s.tw.get(o['tag'], 0), w)
            m = d < best; best[m] = d[m]; ax[m] = o['ax']
        C /= W[:, None]+1e-9
        # flow: along the limb, sagging a little with gravity
        fl = ax*np.sign(-ax[:, 1:2]+1e-6) + np.array([0, -.35, 0]); fl -= (fl*N).sum(1, keepdims=True)*N
        if flow is not None: fl = flow(s, V, N, fl); fl -= (fl*N).sum(1, keepdims=True)*N
        fl /= np.linalg.norm(fl, axis=1, keepdims=True)+1e-9
        # curvature (blurred distance field) and occlusion
        cv = lambda sg: ndi.map_coordinates(ndi.gaussian_filter(np.clip(s.D, -.15, .15), sg/s.h), s.G.T, order=1)
        c1, c2 = cv(.018)/.018, cv(.06)/.06
        ao = np.mean([np.clip(1-s.samp(V+N*q)/q, 0, 1.4) for q in (.03, .07, .14)], 0)
        s.curv, s.ao = c1, ao
        if pattern is not None: C = pattern(s, V, N, C)
        V0 = V.copy(); fw = np.clip(sum(s.reg.get(c, 0) for c in furry)/(W+1e-9), 0, 1)*(1-np.clip(ao-.7, 0, .5)*1.2); tip = np.zeros(len(V))
        # chisel: pull the surface toward a few flat planes
        ids, pk, _, _ = s.seeds(rng, chisel_size, 1.25, fl); off = ((V-V[ids][pk])*N[ids][pk]).sum(1); disp = -np.clip(off, -.05, .05)*chisel*(.28+.72*fw)
        # fur clumps: overlapping shingles that lift toward the tip and break sharply
        for size, amt in ((clump, 1.0), (clump*.5, .42)):
            ids, pk, u, w = s.seeds(rng, size, clump_s, fl); lift = np.clip(u*.9+.5, 0, 1)*np.clip(1-(w*1.1)**2, 0, 1)
            jit = rng.uniform(.55, 1.25, len(ids))[pk]; disp = disp+lift*jit*clump_h*amt*fw; tip += (lift*jit-.45)*amt*fw
        from scipy.sparse import coo_matrix
        e = np.vstack([s.F[:, [0,1]], s.F[:, [1,2]], s.F[:, [2,0]]]); A = coo_matrix((np.ones(2*len(e)), (np.r_[e[:,0],e[:,1]], np.r_[e[:,1],e[:,0]])), shape=(len(V),)*2).tocsr()
        dg = np.asarray(A.sum(1)).ravel(); sm = lambda x: .4*x+.6*(A @ x)/dg
        disp = sm(disp); s.V = V+N*disp[:, None]
        V = s.V; Nm = s.remesh_normals(); s.fw = fw
        # brush dabs: each dab gets one normal and one value, like a loaded brush laid on the form
        Nd = Nm.copy(); val = tip*tip_v; hue = tip*.05
        for size, amt in ((dab, 1.0), (dab*.45, .6)):
            ids, pk, u, w = s.seeds(rng, size, stretch, fl); Nd += dab_n*amt*Nm[ids][pk]
            val += rng.normal(size=len(ids))[pk]*dab_v*amt; hue += rng.normal(size=len(ids))[pk]*dab_h*amt
        s.Ns = Nd/np.linalg.norm(Nd, axis=1, keepdims=True)
        # painted light: warm top, cool under, dark creases, bright worn edges
        up = s.Ns[:, 1]; L = C*(1+val[:, None])
        L = L*(1+hue[:, None]*np.array([1, .1, -1.]))
        L = L*(lit[0]+lit[1]*smooth(-.7, .9, up))[:, None]
        cool = np.array([.72, .80, 1.05]); L = L*(1-(.30*smooth(.2, -.8, up))[:, None]*(1-cool))
        occ = np.clip(ao*.75, 0, 1)*contrast; L = L*(1-occ[:, None]*np.array([.62, .68, .60]))
        cav = np.clip(-c1*2.2, 0, 1)*contrast; L = L*(1-cav[:, None]*np.array([.45, .52, .45]))
        ed = np.clip(c1*2.4-.18, 0, 1)*smooth(-.5, .5, up)*contrast; L = L+ed[:, None]*(L*.55+np.array([.07, .06, .045]))
        s.C = np.clip(L, 0, .93); return s
    def save(s, path):
        import json
        np.savez(path, V=s.V.astype(np.float32), F=s.F, N=s.Ns.astype(np.float32), C=lin(s.C).astype(np.float32), eyes=json.dumps(s.eyes))

def noise3(P, f, seed=0, oct=3):
    """Cheap smooth 3D value noise in about [-1, 1]."""
    r = np.random.default_rng(seed); out = 0; amp = 1; tot = 0
    for i in range(oct):
        g = r.uniform(-1, 1, (32, 32, 32)); out = out+amp*ndi.map_coordinates(g, (P*f*2**i+r.uniform(0, 32, 3)).T % 32, order=1, mode='grid-wrap'); tot += amp; amp *= .5
    return out/tot
