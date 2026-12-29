"""python bake.py gorilla 14000 1024 : low-poly mesh, painted textures and skin weights from the full sculpt."""
import sys, os, pickle, subprocess, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../concept_art'))
from sculpt import Sculpt, hexc, lin
from scipy.spatial import cKDTree
from scipy import ndimage as ndi
from PIL import Image
B = os.environ.get('BLENDER', 'blender')
nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-12)
def low(src, dst, tris, ang=62, *more):
    r = subprocess.run([B, '-b', '--python-exit-code', '1', '-P', 'lowpoly.py', '--', src, dst, str(tris), str(ang), *map(str, more)], capture_output=True, text=True)
    if r.returncode: print(r.stdout[-800:], r.stderr[-800:]); raise SystemExit(1)
    d = np.load(dst); P, I, U = d['P'], d['I'], d['U'].copy(); U[..., 1] = 1-U[..., 1]                # glTF: v down
    fn = np.cross(P[I[:,1]]-P[I[:,0]], P[I[:,2]]-P[I[:,0]]); N = np.zeros_like(P)
    for i in range(3): np.add.at(N, I[:, i], fn)
    N = nz(N); key = np.c_[I.reshape(-1), np.round(U.reshape(-1, 2)*8192).astype(int)]; _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
    return dict(P=P[I.reshape(-1)[ix]], N=N[I.reshape(-1)[ix]], U=U.reshape(-1, 2)[ix], F=inv.reshape(-1, 3), src=I.reshape(-1)[ix], P0=P, I0=I)
def tangents(m):
    P, U, F, N = m['P'], m['U'], m['F'], m['N']; e1, e2 = P[F[:,1]]-P[F[:,0]], P[F[:,2]]-P[F[:,0]]; d1, d2 = U[F[:,1]]-U[F[:,0]], U[F[:,2]]-U[F[:,0]]; d1, d2 = d1*[1,-1], d2*[1,-1]
    det = d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; r = np.where(np.abs(det) > 1e-14, 1/np.where(det == 0, 1, det), 0)[:, None]; t = (e1*d2[:,1:2]-e2*d1[:,1:2])*r; b = (e2*d1[:,0:1]-e1*d2[:,0:1])*r
    T = np.zeros_like(P); Bt = np.zeros_like(P); ar = np.abs(det)[:, None]
    for i in range(3): np.add.at(T, F[:, i], nz(t)*ar); np.add.at(Bt, F[:, i], nz(b)*ar)
    T = nz(T-N*(T*N).sum(1, keepdims=True)); bad = np.linalg.norm(T, axis=1) < .5; T[bad] = nz(np.cross(N[bad], [0.3,1,.2])); w = np.where((np.cross(N, T)*Bt).sum(1) < 0, -1., 1.); return np.c_[T, w]
def raster(m, S):
    """Per texel: triangle and barycentrics."""
    tri = np.full((S, S), -1, np.int32); bc = np.zeros((S, S, 3), np.float32); X = m['U'][m['F']]*S-.5
    for f, (a, b, c) in enumerate(X):
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)-1; x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)+2; x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S), min(y1, S)
        if x1 <= x0 or y1 <= y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9: continue
        w1 = ((gx-a[0])*(c[1]-a[1])-(c[0]-a[0])*(gy-a[1]))/d; w2 = ((b[0]-a[0])*(gy-a[1])-(gx-a[0])*(b[1]-a[1]))/d; w0 = 1-w1-w2; q = np.minimum(np.minimum(w0, w1), w2); cur = tri[y0:y1, x0:x1]; ins = (q >= 0) | ((q > -.35) & (cur < 0))
        cur[ins] = f; bc[y0:y1, x0:x1][ins] = np.stack([w0, w1, w2], -1)[ins]
    return tri, bc
def fill(im, mask):
    ix = ndi.distance_transform_edt(~mask, return_distances=False, return_indices=True); return im[ix[0], ix[1]]
def bake(m, hi, S, nmap=True, k=4):
    tri, bc = raster(m, S); ok = tri >= 0; f = m['F'][tri[ok]]; w = np.clip(bc[ok], 0, 1)[..., None]; w /= w.sum(1, keepdims=True)
    P = (m['P'][f]*w).sum(1); d, i = cKDTree(hi['V']).query(P, k=k, workers=-1); q = 1/(d+1e-4)**1.5; q = (q/q.sum(1, keepdims=True))[..., None]; C = (hi['C'][i]*q).sum(1)
    im = np.zeros((S, S, 3), np.float32); im[ok] = C; im = fill(im, ok); nm = None
    if nmap:
        N = nz((m['N'][f]*w).sum(1)); T4 = m['T'][f]; T = nz((T4[..., :3]*w).sum(1)); Bn = np.cross(N, T)*T4[:, 0, 3:4]; H = nz((hi['N'][i]*q).sum(1)); t = np.stack([(H*T).sum(1), (H*Bn).sum(1), np.clip((H*N).sum(1), .15, 1)], -1)
        nm = np.zeros((S, S, 3), np.float32); nm[..., 2] = 1; nm[ok] = nz(t); nm = fill(nm, ok)
    return im, nm, ok
def png(a, p): Image.fromarray((np.clip(a, 0, 1)*255+.5).astype(np.uint8)).save(p, optimize=True)
def weights(m, d, names, sig, sharp={}, it=3):
    s = Sculpt({}); P = m['P0'].astype(np.float32); W = np.full((len(P), len(names)), 9., np.float32)
    for o in d['ops']:
        if o['op'] == 'add': j = names.index(o['bone']); W[:, j] = np.minimum(W[:, j], s.dist(o, P)/sharp.get(o['bone'], 1))
    W = np.maximum(W, -.02); W -= W.min(1, keepdims=True); W = np.exp(-(W/sig)**2); W /= W.sum(1, keepdims=True)
    from scipy.sparse import coo_matrix
    I = m['I0']; e = np.vstack([I[:, [0,1]], I[:, [1,2]], I[:, [2,0]]]); A = coo_matrix((np.ones(2*len(e)), (np.r_[e[:,0],e[:,1]], np.r_[e[:,1],e[:,0]])), shape=(len(P),)*2).tocsr(); A.data[:] = 1; dg = np.maximum(np.asarray(A.sum(1)), 1)
    for _ in range(it): W = .5*W+.5*(A @ W)/dg
    ix = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, ix, 1); w[w < .02] = 0; w /= w.sum(1, keepdims=True); return ix[m['src']], w[m['src']]
def eyes(m, d, names, im, nm, S, ES=72):
    """Adds the eyeballs, painted into tiles in the strip kept free at the bottom of the atlas."""
    out = []
    for n, e in enumerate(d['eyes']):
        c, l, up = (np.array(e[q], float) for q in ('c', 'look', 'up')); sd = nz(np.cross(up, l)); u2 = np.cross(l, sd); R, Q = 10, 16; pts = []; uv = []; x0 = 8+n*(ES+8); y0 = S-ES-2
        for i in range(R+1):
            ph = np.pi*.72*i/R
            for j in range(Q): t = 2*np.pi*j/Q; pts.append(l*np.cos(ph)+(sd*np.cos(t)+u2*np.sin(t))*np.sin(ph)); r = min(np.sin(ph) if ph < np.pi/2 else 1, 1)*.47; uv.append(((x0+ES*(.5+r*np.cos(t)))/S, (y0+ES*(.5-r*np.sin(t)))/S))
        pts = np.array(pts); F = [(i*Q+j, (i+1)*Q+j, (i+1)*Q+(j+1) % Q) for i in range(R) for j in range(Q)]+[(i*Q+j, (i+1)*Q+(j+1) % Q, i*Q+(j+1) % Q) for i in range(R) for j in range(Q)]
        a, b, cc = pts[F[Q+1][0]], pts[F[Q+1][1]], pts[F[Q+1][2]]
        if np.cross(b-a, cc-a) @ a < 0: F = [f[::-1] for f in F]
        out.append((pts*e['r']+c, pts, np.array(uv), np.array(F), names.index(e['bone'])))
        g = (np.arange(ES)+.5)/ES*2-1; X, Y = np.meshgrid(g/.94, -g/.94); rr = np.hypot(X, Y); iris = np.array(e['iris'])[None, None]*np.clip(1.15-.7*Y, .45, 1.6)[..., None]; col = np.tile(np.array(e['sclera']), (ES, ES, 1)).astype(np.float32); aa = lambda v: np.clip(v*ES*.45+.5, 0, 1)[..., None]
        col += (iris*.35-col)*aa(.80-rr); col += (iris-col)*aa(.70-rr); pu = rr-e['psize'] if e['pupil'] != 'slit' else np.hypot(X/.14, Y/.62)*.14-.14; col += (.02-col)*aa(-pu); col += (1-col)*aa(.15-np.hypot(X-.26, Y-.34)); im[y0:y0+ES, x0:x0+ES] = col; nm[y0:y0+ES, x0:x0+ES] = (0, 0, 1)
    return out
def main(n, tris, S):
    d = pickle.load(open(f'mesh/{n}.pkl', 'rb')); names = ['root']+list(d['J']); m = low(f'mesh/{n}.npz', f'mesh/{n}_low.npz', tris, 62, 14, dict(gorilla='.66,1.22,1.7', tiger='.84,.70,1.6')[n]); strip = (72+6)/S; m['U'] = m['U']*[1, 1-strip]; m['T'] = tangents(m); C = d['C'].astype(np.float32)
    im, nm, ok = bake(m, dict(V=d['V'], C=C, N=d['N']), S); ix, w = weights(m, d, names, .075 if n == 'gorilla' else .06, dict(jaw=.45))
    P, N, U, T, F = [m['P']], [m['N']], [m['U']], [m['T']], [m['F']]; J, W = [ix], [w]; o = len(P[0])
    for p, nn, uv, f, b in eyes(m, d, names, im, nm, S): P.append(p); N.append(nn); U.append(uv); t = nz(np.cross([0,1,.01], nn)); T.append(np.c_[t, np.ones(len(p))]); F.append(f+o); o += len(p); jj = np.zeros((len(p), 4), int); jj[:, 0] = b; ww = np.zeros((len(p), 4)); ww[:, 0] = 1; J.append(jj); W.append(ww)
    os.makedirs(f'glb/{n}', exist_ok=True); png(im, f'glb/{n}/{n}_albedo.png'); png(nm*.5+.5, f'glb/{n}/{n}_normal.png')
    k = d['height']/10/d['top']; np.savez(f'mesh/{n}_game.npz', P=np.vstack(P)*k, N=np.vstack(N), U=np.vstack(U), T=np.vstack(T), F=np.vstack(F), J=np.vstack(J), W=np.vstack(W)); pickle.dump(dict(names=names, J={'root': (0,0,0), **d['J']}, parent={'root': None, **{a: b or 'root' for a, b in d['parent'].items()}}, k=k), open(f'mesh/{n}_rig.pkl', 'wb')); print(n, 'scale', round(k, 3), 'verts', len(np.vstack(P)), 'tris', len(np.vstack(F)), 'texels used %.0f%%' % (ok.mean()*100))
if __name__ == '__main__': main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]))
