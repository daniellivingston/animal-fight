"""Skeleton, inverse kinematics, eased keyframes and glTF export. Poses are written per side view:
angles in degrees, positive = nose up; limb targets in model units, offset from the neutral stance."""
import numpy as np, json, struct, pickle
from scipy.spatial.transform import Rotation as Ro
nz = lambda v: v/(np.linalg.norm(v)+1e-12)
def eul(p=0, y=0, r=0): return (Ro.from_euler('y', y, degrees=True)*Ro.from_euler('z', p, degrees=True)*Ro.from_euler('x', r, degrees=True)).as_matrix()
EASE = dict(l=lambda t: t, s=lambda t: t*t*(3-2*t), i=lambda t: t*t, I=lambda t: t**3, o=lambda t: 1-(1-t)**2, x=lambda t: 1-(1-t)**4, h=lambda t: 0.0 if t < 1 else 1.0, b=lambda t: 1+2.7*(t-1)**3+1.7*(t-1)**2)
def frame(d, n): d = nz(d); n = nz(n-d*(n@d)); return np.stack([d, n, np.cross(d, n)], 1)

# folded wing: chord down the flank, upper side out; each bone's heading in the wing plane at rest and folded, and how much of the tip bend it takes
FOLD = np.array([[.93,0,.36],[.36,0,-.93],[0,1,0]], float); WING = dict(arm=(123,160,0), fore=(57,8,.35), hand=(84,172,1), tert=(180,183,0), sec=(180,178,.35), pra=(166,177,1), prb=(141,175,1.1), prc=(116,173,1.2))

class Rig:
    """limbs: name -> dict(chain=[upper, lower, (hock,) end], pole=vector, kind)"""
    mid = 8.                                                                                      # height of the body's middle in units; the modules know better
    def __init__(s, n, limbs, base, spin_center, tail=()):
        d = pickle.load(open(f'mesh/{n}_rig.pkl', 'rb')); s.n, s.names, s.parent, s.k = n, d['names'], d['parent'], d['k']; s.J = {a: np.array(b, float) for a, b in d['J'].items()}; s.limbs, s.base, s.c, s.tail = limbs, base, np.array(spin_center, float), tail; s.anims = {}
        s.limb_bones = {b for l in limbs.values() for b in l['chain']}; s.late = set()
        for _ in s.names: s.late |= {b for b in s.names if b not in s.limb_bones and (s.parent[b] in s.late or s.parent[b] in s.limb_bones)}          # what hands hold
        up = lambda b: 0 if not s.parent[b] else 1+up(s.parent[b]); s.order = sorted(s.names[1:], key=up); s.flops = []
        s.wings = {b for b in s.names for w in WING if b[:-1] == w} if 'tertR' in s.names else set()
    def norm(s, pose):
        """Flat dict of numbers, so keys can be blended one value at a time."""
        out = {}
        for q, v in pose.items():
            if isinstance(v, (int, float)): out[q] = float(v)
            else: out.update({f'{q}.{i}': float(x) for i, x in enumerate(v)})
        return out
    def solve(s, f):
        g = lambda q, d=0.0: f.get(q, d); vec = lambda q: np.array([g(f'{q}.{i}') for i in range(3)]); R, X = {}, {}
        Rt = eul(g('spin'), g('turn'), g('roll')); R['root'] = Rt; X['root'] = s.c+vec('all')-Rt @ s.c
        def free(b):
            p = s.parent[b]; X[b] = X[p]+R[p] @ (s.J[b]-s.J[p]+vec(b+'o')+(vec('root') if b == 'hips' else 0)); R[b] = (eul(0, g('turn')) if g(b+'a') > 1.5 else R['root' if g(b+'a') else p]) @ eul(g(b+'.0', g(b)), g(b+'.1'), g(b+'.2'))
        for b in s.order:
            if b in s.wings or b in s.late: continue
            if b in s.limb_bones and b not in [l['chain'][0] for l in s.limbs.values()]: continue
            if b in s.limb_bones: p = s.parent[b]; X[b] = X[p]+R[p] @ (s.J[b]-s.J[p]); continue
            free(b)                      # 'root' moves the body over planted hands and feet, 'all' moves everything, '<bone>o' one bone; '<bone>a': angles against the whole body (1) or the ground (2), not the parent bone
        for name, l in s.limbs.items():
            ch = l['chain']; end = ch[-1]; J = s.J; t = J[end]+vec(name); t = X['root']+R['root'] @ t
            side = 1 if J[ch[0]][2] > 0 else -1; a = X[ch[0]]+R[s.parent[ch[0]]] @ vec(name+'s'); pole = R['root'] @ (np.array(l['pole'])*[1,1,side]+vec(name+'p')*[1,1,side])
            c = g(name+'c')
            if c: b = s.parent[ch[0]]; t = t*(1-c)+(X[b]+R[b] @ (J[end]+vec(name)-J[b]))*c; pole = pole*(1-c)+(R[b] @ (np.array(l['pole'])*[1,1,side]))*c      # 'c': the target rides on the body instead of the ground
            if l.get('hock'):
                reach = np.linalg.norm(J[ch[1]]-J[ch[0]])+np.linalg.norm(J[ch[2]]-J[ch[1]]); rest = J[ch[3]]-J[ch[2]]; Rh = R['root'] @ eul(g(name+'k')); hk = t-Rh @ rest
                if np.linalg.norm(hk-a) > reach*.985:                       # leg stretched out: the hock lines up with it
                    d = nz(t-a); q = nz(R['root'] @ rest); w = np.clip((np.linalg.norm(hk-a)/reach-.985)*6, 0, 1); ax = np.cross(q, d); Rh = Ro.from_rotvec(nz(ax)*np.arcsin(np.clip(np.linalg.norm(ax), 0, 1))*w).as_matrix() @ Rh; hk = t-Rh @ rest
                tgt = hk; u, lo, mid = ch[0], ch[1], ch[2]
            else: tgt = t; u, lo, mid = ch[0], ch[1], ch[2]
            l1, l2 = np.linalg.norm(J[lo]-J[u]), np.linalg.norm(J[mid]-J[lo]); v = tgt-a; D = np.clip(np.linalg.norm(v), abs(l1-l2)*1.02+1e-3, (l1+l2)*.995); d = nz(v); tgt = a+d*D
            ca = (l1*l1+D*D-l2*l2)/(2*l1*D); n = nz(pole-d*(pole@d)); el = a+d*ca*l1+n*np.sqrt(max(1-ca*ca, 0))*l1
            r1, r2 = J[lo]-J[u], J[mid]-J[lo]; rn = np.cross(r1, r2); wn = np.cross(el-a, tgt-el); wn = wn if wn @ np.cross(d, n) != 0 else np.cross(d, n)
            if np.linalg.norm(wn) < 1e-6: wn = np.cross(n, d)
            R[u] = frame(el-a, wn) @ frame(r1, rn).T; R[lo] = frame(tgt-el, wn) @ frame(r2, rn).T; X[u], X[lo], X[mid] = a, el, tgt
            if l.get('hock'): R[mid] = Rh; X[end] = tgt+Rh @ rest; low = R[mid]
            else: low = R[lo]
            flat = R['root'] @ eul(g(name+'r'), 0, 0); follow = low @ eul(g(name+'f')); w = np.clip(g(name+'g', 1.0), 0, 1); R[end] = Ro.from_matrix(np.stack([follow, flat])).as_matrix()[1] if w >= 1 else follow if w <= 0 else slerp(follow, flat, w)
        if s.wings: s.fold(g, R, X)
        for b in s.order:
            if b in s.late: free(b)
        return R, X
    def fold(s, g, R, X):
        """Wings: w spread (0 folded along the body, 1 as sculpted, flat to the side), then e up, s swept back, p pitched, t tips bent up."""
        for q, sg in (('R', 1), ('L', -1)):
            w = np.clip(g('w'+q), 0, 1); Z = np.diag([1, 1, sg]); Rc = R['chest']; X['arm'+q] = X['chest']+Rc @ (s.J['arm'+q]-s.J['chest']+np.array([-.05,-.03,.10*sg])*(1-w))
            for n, (rest, want, tip) in WING.items():
                b = n+q; p = s.parent[b]; pre = eul(g(f'w{q}p'), -sg*g(f'w{q}s'), -sg*(g(f'w{q}e')+tip*g(f'w{q}t'))); R[b] = Rc @ slerp(np.eye(3), pre, w) @ slerp(Z @ FOLD @ eul(0, rest-want, 0) @ Z, np.eye(3), w)
                if n != 'arm': X[b] = X[p]+R[p] @ (s.J[b]-s.J[p])
    def key(s, keys, frame_):
        """keys: [(frame, ease into it, pose)]"""
        fs = [k[0] for k in keys]; i = int(np.searchsorted(fs, frame_, 'right'))-1
        if i < 0: return keys[0][2]
        if i >= len(keys)-1: return keys[-1][2]
        a, b = keys[i], keys[i+1]; t = EASE[b[1]]((frame_-a[0])/(b[0]-a[0])); return {q: a[2].get(q, s.dflt(q))*(1-t)+b[2].get(q, s.dflt(q))*t for q in a[2].keys() | b[2].keys()}
    def lerp(s, p, w): b = s.norm(s.base); p = s.norm(p); s.b0 = b; return {q: s.dflt(q)*(1-w)+p.get(q, s.dflt(q))*w for q in p}
    def dflt(s, q): return s.b0.get(q, 1.0 if q[-1] == 'g' and q[:-1] in s.limbs else 0.0)
    def anim(s, name, length, src, loop=False, tail=1.0):
        """src: keys [(frame, ease, pose dict)] over the base stance, or a function phase(0..1) -> pose dict."""
        s.b0 = s.norm(s.base)
        if callable(src): poses = [{**s.b0, **s.norm(src(i/length))} for i in range(length+1)]
        else: ks = [(f, e, {**s.b0, **s.norm(p)}) for f, e, p in src]; poses = [s.key(ks, i) for i in range(length+1)]
        if name in ('hurt1','hurt2') and not callable(src): poses = s.recoil(poses, src[1][0])
        sol = [s.solve(p) for p in poses]
        if s.tail and tail: s.follow(sol, loop, tail, poses)
        for b, hang, stiff in s.flops: s.flop(sol, loop, b, np.array(hang, float), stiff)
        s.anims[name] = sol
    def recoil(s, poses, hit):
        """A blow, made of rubber: it whips past the pose of frame hit and wobbles back, the head last."""
        lag = dict(hips=0, spine=0, chest=.5, neck=1.2, neck2=1.8, head=2.6, jaw=1., heado=1., six=2., seven=2.); peak, rest, n, out = poses[hit], poses[-1], len(poses)-1, []
        for i, p in enumerate(poses):
            q = dict(p)
            for c in peak:
                b = c.partition('.')[0]; d = peak[c]-s.dflt(c)
                if (b not in lag and c != 'root.0') or not d or c[-1] == 'a': continue
                big = 1. if b == 'jaw' else 1.35 if d > 0 or s.mid > 5. else 1.05; t = max(i-hit-lag.get(b, 0), 0)
                q[c] = s.dflt(c)+(p.get(c, s.dflt(c))-s.dflt(c))*big if i <= hit else s.dflt(c)+d*big*np.exp(-t/6.5)*np.cos(t*.60)*(1-i/n)
            out.append(q)
        return out
    def follow(s, sol, loop, amt, poses):
        """The tail lags behind the hips and settles like a damped spring."""
        T = s.tail; n = len(sol); rest = [s.J[b]-s.J[a] for a, b in zip(T, T[1:])] or [np.array([-.12,-.05,0])]; rest.append(rest[-1]); st = None
        for lap in range(2 if loop else 1):
            for i in range(n):
                R, X = sol[i]; base = R[s.parent[T[0]]]; org = X[s.parent[T[0]]]+base @ (s.J[T[0]]-s.J[s.parent[T[0]]]); want = [base @ eul(sum(poses[i].get(f'{b}.0', poses[i].get(b, 0)) for b in T[:j+1]), sum(poses[i].get(f'{b}.1', 0) for b in T[:j+1]), 0) @ rest[j] for j in range(len(T))]
                if st is None: st = [dict(p=None, v=np.zeros(3)) for _ in T]
                pos = org
                for j, b in enumerate(T):
                    goal = pos+want[j]; q = st[j]
                    if q['p'] is None: q['p'] = goal.copy()
                    k = (.34-.045*j)/max(amt, .3); q['v'] = (q['v']+(goal-q['p'])*k*.5)*.70; q['p'] = q['p']+q['v']+(goal-q['p'])*k*.5; dr = nz(q['p']-pos)
                    a = nz(rest[j]); ax = np.cross(a, dr); sn = np.linalg.norm(ax); an = np.arctan2(sn, a @ dr); R[b] = Ro.from_rotvec(ax/(sn+1e-9)*an).as_matrix(); X[b] = pos; q['p'] = pos+dr*np.linalg.norm(rest[j]); pos = q['p']
    def flop(s, sol, loop, b, hang, k):
        """A loose ear: swings after its parent and hangs a little toward the ground."""
        L = np.linalg.norm(hang); p = s.parent[b]; q = v = None
        for lap in range(2 if loop else 1):
            for R, X in sol:
                o = X[p]+R[p] @ (s.J[b]-s.J[p]); goal = o+nz(R[p] @ hang*.75+np.array([0,-L*.25,0]))*L
                if q is None: q = goal.copy(); v = np.zeros(3)
                v = (v+(goal-q)*k)*.78; q = q+v; d = nz(q-o); q = o+d*L; a = nz(R[p] @ hang); ax = np.cross(a, d); sn = np.linalg.norm(ax); an = np.clip(np.arctan2(sn, a @ d), 0, 1.5); R[b] = Ro.from_rotvec(ax/(sn+1e-9)*an).as_matrix() @ R[p]; X[b] = o
    def tip(s, name, frame_, bone, off=(0,0,0)): R, X = s.anims[name][min(frame_, len(s.anims[name])-1)]; return (X[bone]+R[bone] @ np.array(off))*s.k
    # --- export
    def glb(s, path, fps=60):
        import moods; moods.add(s)
        m = np.load(f'mesh/{s.n}_game.npz'); buf = bytearray(); views, acc = [], []
        def add(a, typ, comp, target=None, mm=False):
            while len(buf) % 4: buf.append(0)
            b = a.tobytes(); views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(b), **({'target': target} if target else {}))); buf.extend(b); e = dict(bufferView=len(views)-1, componentType=comp, count=len(a), type=typ)
            if mm: e.update(min=np.atleast_1d(a.min(0)).astype(float).tolist(), max=np.atleast_1d(a.max(0)).astype(float).tolist())
            acc.append(e); return len(acc)-1
        f4 = lambda a: np.ascontiguousarray(a, np.float32); at = dict(POSITION=add(f4(m['P']), 'VEC3', 5126, 34962, True), NORMAL=add(f4(m['N']), 'VEC3', 5126, 34962), TANGENT=add(f4(m['T']), 'VEC4', 5126, 34962), TEXCOORD_0=add(f4(m['U']), 'VEC2', 5126, 34962), JOINTS_0=add(m['J'].astype(np.uint8), 'VEC4', 5121, 34962), WEIGHTS_0=add(f4(m['W']), 'VEC4', 5126, 34962))
        ix = add(m['F'].reshape(-1).astype(np.uint16), 'SCALAR', 5123, 34963); ibm = np.tile(np.eye(4, dtype=np.float32), (len(s.names), 1, 1))
        for i, b in enumerate(s.names): ibm[i, 3, :3] = -s.J[b]*s.k
        nodes = [dict(name=b, translation=((s.J[b]-(s.J[s.parent[b]] if s.parent[b] else 0))*s.k).tolist(), children=[j for j, c in enumerate(s.names) if s.parent[c] == b]) for b in s.names]; [d.pop('children') for d in nodes if not d['children']]
        nodes.append(dict(name=s.n, mesh=0, skin=0)); gl = dict(asset=dict(version='2.0', generator='animal-fight tools/fighters'), scene=0, scenes=[dict(nodes=[0, len(nodes)-1])], nodes=nodes, meshes=[dict(name=s.n, primitives=[dict(attributes=at, indices=ix, material=0)])], materials=[dict(name=s.n, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.85))], skins=[dict(joints=list(range(len(s.names))), skeleton=0, inverseBindMatrices=add(ibm, 'MAT4', 5126))], animations=[])
        gl['animations'] += [s.clip(name, sol, add, fps) for name, sol in s.anims.items()]
        while len(buf) % 4: buf.append(0)
        gl.update(buffers=[dict(byteLength=len(buf))], bufferViews=views, accessors=acc); js = json.dumps(gl, separators=(',', ':')).encode(); js += b' '*(-len(js) % 4)
        open(path, 'wb').write(struct.pack('<4sIIII', b'glTF', 2, 28+len(js)+len(buf), len(js), 0x4E4F534A)[:20]+js+struct.pack('<II', len(buf), 0x004E4942)+bytes(buf)); print(path, len(s.anims), 'animations', (28+len(js)+len(buf))//1024, 'KB')
    def clip(s, name, sol, add, fps=60):
        """A solved clip as a glTF animation. add stores an array and says which accessor it is."""
        f4 = lambda a: np.ascontiguousarray(a, np.float32); chs, sam = [], []; n = len(sol); t = np.arange(n)/fps
        def track(node, path_, v, tol):
            keep = reduce(v, tol); chs.append(dict(sampler=len(sam), target=dict(node=node, path=path_))); sam.append(dict(input=add(f4(t[keep]), 'SCALAR', 5126, None, True), output=add(f4(v[keep]), 'VEC4' if v.shape[1] == 4 else 'VEC3', 5126), interpolation='LINEAR'))
        for i, b in enumerate(s.names):
            p = s.parent[b]; L = np.stack([(R[p].T if p else np.eye(3)) @ R[b] for R, X in sol]); q = Ro.from_matrix(L).as_quat()
            for j in range(1, n): q[j] *= 1 if q[j] @ q[j-1] >= 0 else -1
            track(i, 'rotation', q, .0012)
            pos = np.stack([(R[p].T @ (X[b]-X[p]) if p else X[b]) for R, X in sol])*s.k
            if b in ('root', 'hips') or np.abs(pos-(s.J[b]-(s.J[p] if p else 0))*s.k).max() > 2e-3: track(i, 'translation', pos, .0012)
        return dict(name=name, channels=chs, samplers=sam)
def slerp(A, B, w): r = Ro.from_matrix(A.T @ B).as_rotvec(); return A @ Ro.from_rotvec(r*w).as_matrix()
def reduce(v, tol):
    """Drops samples a straight line between their neighbours reproduces."""
    n = len(v); keep = [0]; i = 0
    while i < n-1:
        j = i+1
        while j < n-1:
            c = j+1; u = np.linspace(0, 1, c-i+1)[1:-1, None]
            if np.abs(v[i]*(1-u)+v[c]*u-v[i+1:c]).max() > tol: break
            j = c
        keep.append(j); i = j
    return np.array(keep)
