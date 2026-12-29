"""Stage kit: foliage, grass, vines and a scene runner on top of sculpt.py. Everything in meters unless noted."""
import os, json, numpy as np, cv2
from sculpt import *
from cats import mixc
from shoot import shoot
from paintfx import kuwahara, grain
from PIL import Image
L = lambda h: lin(hexc(h))
def store(n, V, F, C, N): np.savez(f'mesh/{n}.npz', V=np.asarray(V, np.float32), F=np.asarray(F, np.int32), C=np.asarray(C, np.float32), N=np.asarray(N, np.float32), eyes='[]'); return n
def leaves(n, blobs, per, size, cols, seed=0, droop=.5, thin=.42):
    """Leaf cards over ellipsoid blobs [(c, r)], shaded as one soft volume."""
    g = np.random.default_rng(seed); V, F, C, N = [], [], [], []; cols = [L(c) for c in cols]; k = 0
    for c, r in blobs:
        c, r = np.array(c, float), np.array(r, float)*np.ones(3); d = g.normal(size=(per, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); d[:, 1] = np.where(d[:, 1] < -.45, -d[:, 1], d[:, 1]); p = c+d*r*g.uniform(.72, 1.04, (per, 1))
        out = d*.6+g.normal(size=(per, 3))*.45+np.array([0, -droop, 0]); out /= np.linalg.norm(out, axis=1, keepdims=True); nn = d+g.normal(size=(per, 3))*.35; sd = np.cross(out, nn); sd /= np.linalg.norm(sd, axis=1, keepdims=True)
        s = size*g.uniform(.6, 1.35, (per, 1)); w = s*thin; up = np.cross(sd, out)
        Q = np.stack([p, p+out*s*.42+sd*w*.5+up*s*.06, p+out*s-np.array([0, .18, 0])*s, p+out*s*.42-sd*w*.5+up*s*.06], 1); V.append(Q.reshape(-1, 3)); i = np.arange(per)*4+k; F.append(np.stack([i, i+1, i+2, i+3], 1)); k += per*4
        t = np.clip(.5+.5*d[:, 1]+g.normal(size=per)*.16, 0, 1)*(len(cols)-1); a = np.floor(t).astype(int).clip(0, len(cols)-2); f = (t-a)[:, None]; cc = np.array(cols)[a]*(1-f)+np.array(cols)[a+1]*f; C.append(np.repeat(cc*g.uniform(.8, 1.2, (per, 1)), 4, 0)); N.append(np.repeat(d*.8+up*.2, 4, 0))
    N = np.vstack(N); return store(n, np.vstack(V), np.vstack(F), np.vstack(C), N/np.linalg.norm(N, axis=1, keepdims=True))
def blades(n, roots, ln, w, cols, seed=0, bend=.5, seg=5, dirs=None):
    """Curved strips: grass, ferns, palm and banana leaves."""
    g = np.random.default_rng(seed); V, F, C, N = [], [], [], []; k = 0; cols = [L(c) for c in cols]
    for j, p in enumerate(roots):
        a = g.uniform(0, 2*np.pi); d = np.array([np.cos(a), 0, np.sin(a)]) if dirs is None else np.array(dirs[j], float); l = ln*g.uniform(.6, 1.3); b = bend*g.uniform(.6, 1.4); sd = np.cross(d, [0, 1, 0]); sd /= np.linalg.norm(sd)+1e-9; c = cols[g.integers(len(cols))]*g.uniform(.8, 1.2)
        for i in range(seg+1):
            t = i/seg; q = np.array(p, float)+d*l*b*t**1.4+np.array([0, 1, 0])*l*(t-b*.55*t*t); ww = w*(np.sin(np.pi*min(1, t*.85+.13))**.8)*(1 if t < 1 else 0); V += [q-sd*ww/2, q+np.array([0, ww*-.12, 0]), q+sd*ww/2]; C += [c*(.5+.75*t)]*3; N += [[-sd[0]*.4, .9, -sd[2]*.4+.35], [0, .9, .4], [sd[0]*.4, .9, sd[2]*.4+.35]]
            if i < seg: o = k+i*3; F += [[o, o+1, o+4, o+3], [o+1, o+2, o+5, o+4]]
        k += (seg+1)*3
    N = np.array(N); return store(n, V, F, C, N/np.linalg.norm(N, axis=1, keepdims=True))
def mountain(n, seed, rock, snow, line=.30, peaks=5, pts=3200, plate=9, sharp=1.0):
    """Ridged heightfield cut into flat painted facets. Unit size: about 2 wide, 1 tall."""
    from scipy.spatial import Delaunay
    g = np.random.default_rng(seed); P = np.c_[g.uniform(-1.25,1.25,pts), g.uniform(-.75,.75,pts)]; pk = [(0,0,1.0,.95)]+[(g.uniform(-.8,.8), g.uniform(-.2,.45), g.uniform(.35,.75), g.uniform(.45,.7)) for _ in range(peaks)]
    Q = np.c_[P[:,0], np.zeros(pts), P[:,1]]; wx, wz = noise3(Q, 2.2, seed+1), noise3(Q, 2.2, seed+2); H = np.zeros(pts)
    for a, b, h, w in pk: d = np.hypot(P[:,0]+.16*wx-a, (P[:,1]+.16*wz-b)*1.25)/w; H = np.maximum(H, h*np.clip(1-d, 0, 1)**(1.25*sharp))
    rd = 1-np.abs(noise3(Q, 3.6, seed+3, 2))*2.2; rd2 = 1-np.abs(noise3(Q, 8, seed+4, 2))*2.2; H = np.minimum(H*(.72+.30*rd+.10*rd2)+.03*rd2*(H > .02), plate); T = Delaunay(P).simplices; V = np.stack([P[:,0], H, P[:,1]], 1)[T]; N = np.cross(V[:,1]-V[:,0], V[:,2]-V[:,0]); N /= np.linalg.norm(N, axis=1, keepdims=True); fl = N[:,1] < 0; N[fl] *= -1; V[fl] = V[fl][:, ::-1]
    c = V.mean(1); m = smooth(line-.10, line+.10, c[:,1]+.16*noise3(c, 5, seed+5)+.22*(N[:,1]-.55))[:, None]; C = L(rock)*(1-m)+L(snow)*m; C = C*(1+g.normal(size=len(C))*.07)[:, None]*(1+.35*np.clip(N[:,:1]*0+N[:,1:2]-.5, -.5, .5))
    return store(n, V.reshape(-1, 3), np.arange(len(V)*3).reshape(-1, 3), np.repeat(np.clip(C, 0, 1), 3, 0), np.repeat(N, 3, 0))
def quad(n, p, col): c = L(col); return store(n, p, [[0, 1, 2, 3]], [c]*4, [np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0]))/np.linalg.norm(np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0])))]*4)
def put(n, pos=(0,0,0), scale=1, yaw=0, **k): return dict(file=os.path.abspath(f'mesh/{n}.npz'), pos=list(pos), scale=scale, yaw=yaw, **k)
def sculpted(n, s, h=.02, **k):
    s.build(h).paint(**{**dict(furry=(), chisel=.9, chisel_size=.16, dab=.07, dab_n=.8), **k}).save(f'mesh/{n}.npz'); return n
def sky(size, stops, sun=None, sunc='#ffffff', r=.3, amt=.8, clouds=0, cc='#ffffff', seed=1, cy=(.1,.6)):
    W, H = size; y = np.linspace(0, 1, H)[:, None]; xs = [a for a, _ in stops]; cs = np.array([hexc(c) for _, c in stops]); im = np.stack([np.interp(y[:, 0], xs, cs[:, i]) for i in range(3)], -1)[:, None].repeat(W, 1); X, Y = np.meshgrid(np.arange(W)/H, np.arange(H)/H)
    if clouds:
        g = np.random.default_rng(seed); f = 0
        for o in range(5): f = f+cv2.resize(g.uniform(0, 1, (3*2**o+2, 4*2**o+2)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)*.5**o
        f = (f-f.min())/(f.max()-f.min()); m = smooth(.50, .72, f)*smooth(cy[1], cy[1]-.2, Y)*smooth(cy[0]-.15, cy[0], Y)*clouds; im = im*(1-m[..., None])+hexc(cc)*m[..., None]
    if sun: d = np.hypot(X-sun[0]*W/H, Y-sun[1]); g = np.clip(np.exp(-(d/r)**1.3)*amt, 0, 1)[..., None]; im = im*(1-g)+hexc(sunc)*g
    return im.astype(np.float32)
def finish(layer, bg, out, rays=None, bloom=.35, r=3, vig=.25, motes=0, mote='#fff2c0', grade=(1,1,1), seed=0, sat=1.0, rain=0):
    f = layer.astype(np.float32)/255; a = f[..., 3:]; im = f[..., :3]*a+bg*(1-a); H, W = im.shape[:2]; im = kuwahara(im.astype(np.float32), r); g = np.random.default_rng(seed); X, Y = np.meshgrid(np.arange(W)/W, np.arange(H)/H)
    if rays:
        (sx, sy), c, amt = rays; an = np.arctan2(Y-sy, (X-sx)*W/H); n = g.uniform(0, 1, 90).astype(np.float32); n = np.convolve(np.tile(n, 3), [.25,.5,.25], 'same')[90:180]; b = np.interp((an+np.pi)/(2*np.pi)*90*2 % 90, np.arange(90), n); m = smooth(.45, .9, b)*np.exp(-np.hypot((X-sx)*W/H, Y-sy)*1.25)*smooth(-.1, .25, Y-sy)*amt; im = 1-(1-im)*(1-m[..., None]*hexc(c))
    if rain:
        q = np.zeros((H, W), np.float32)
        for _ in range(rain): x, y, l = g.uniform(0, W), g.uniform(-40, H), g.uniform(12, 44); cv2.line(q, (int(x), int(y)), (int(x-l*.18), int(y+l)), float(g.uniform(.15,.5)), 1, cv2.LINE_AA)
        im = 1-(1-im)*(1-q[..., None]*np.array([.7,.8,1]))
    for _ in range(motes): x, y, q = g.uniform(0, W), g.uniform(0, H), g.uniform(.8, 2.6)*H/1080; m = np.zeros((H, W), np.float32) if _ == 0 else m0; m0 = m; cv2.circle(m0, (int(x), int(y)), int(np.ceil(q)), float(g.uniform(.3,.9)), -1, cv2.LINE_AA)
    if motes: im = 1-(1-im)*(1-cv2.GaussianBlur(m0, (0, 0), 1)[..., None]*hexc(mote))
    hi = np.clip(im-.68, 0, 1)*2; im = 1-(1-np.clip(im, 0, 1))*(1-np.clip(cv2.GaussianBlur(hi.astype(np.float32), (0, 0), H/45), 0, 1)*bloom); im = im+(im*im*(3-2*im)-im)*.35; lum = im.mean(-1, keepdims=True); im = lum+(im-lum)*1.08*sat
    v = 1-vig*smooth(.45, 1.05, np.hypot((X-.5)*1.25, (Y-.5)*1.1)*1.35); im = im*v[..., None]*np.array(grade); im = im*(1+.009*grain((H, W), 2)[..., None]); bl = cv2.GaussianBlur(im.astype(np.float32), (0, 0), 1.4); im = np.clip(im+(im-bl)*.5, 0, 1); Image.fromarray((im*255+.5).astype(np.uint8)).save(out, quality=93)
def cam(dist=22, cx=0, cy=2.2, pitch=5, fov=30): return dict(yaw=0, elev=pitch, at=(cx, cy, 0), dist=dist, fov=fov)
from final import k as game_scale
def fighter(n, x, y=0, face=1, tilt=20, k=1.0, z=0):
    """A fighter at its real in-game size, turned toward the camera as FighterModel.CAMERA_TILT does. (k is ignored.)"""
    return put(n, (x, y, z), game_scale(n), -tilt if face > 0 else tilt, **({} if face > 0 else dict(flip=True)))
