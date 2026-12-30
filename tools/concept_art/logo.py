"""The title logo: the flat lettering of logo_source.png, grown into tiger fur (ANIMAL), feathers (FIGHT) and a dry brush stroke (2).
python logo.py            -> out/animal.png, out/fight.png, out/two.png (layers of the same size) and out/logo.png (all together)
Everything is drawn at K times the size of the source and shipped at half of that."""
import os, sys, numpy as np, cv2
from scipy import ndimage as nd; from scipy.interpolate import splprep, splev
K = 3; X0, Y0, X1, Y1 = 40, 200, 1520, 800      # the part of the source that holds the lettering
W, H = (X1-X0)*K, (Y1-Y0)*K
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
smooth = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
rng = np.random.default_rng(7)

def up(a): return cv2.resize(a.astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
def crisp(a, lo=.36, hi=.64): return smooth(lo, hi, cv2.GaussianBlur(up(a), (0, 0), 2.0))
def noise(scale, seed, octaves=3, stretch=(1, 1)):
    """Smooth noise around 0, about -1 to 1. scale: size of its features in pixels."""
    r = np.random.default_rng(seed); out = np.zeros((H, W), np.float32); amp = 1; tot = 0
    for _ in range(octaves):
        h, w = int(H/scale/stretch[1])+4, int(W/scale/stretch[0])+4
        g = cv2.resize(r.normal(size=(h, w)).astype(np.float32), None, fx=scale*stretch[0], fy=scale*stretch[1], interpolation=cv2.INTER_CUBIC)
        out += amp*g[:H, :W]; tot += amp*amp; amp *= .5; scale = max(scale/2, 1.01)
    return out/np.sqrt(tot)/1.2

def cut():
    """Masks of the source: one per letter of each word, and the 2 with its colours."""
    s = cv2.imread('logo_source.png', cv2.IMREAD_UNCHANGED)[Y0:Y1, X0:X1, :3][..., ::-1].astype(np.float32)/255
    lo, hi = s.min(-1), s.max(-1); lab, n = nd.label(hi > .5); boxes = nd.find_objects(lab); words = ([], []); two = np.zeros(lo.shape, bool)
    for i, b in enumerate(boxes, 1):
        area = (lab[b] == i).sum()
        if area < 60 and b[1].start < 1040: continue
        cx = (b[1].start+b[1].stop)/2; cy = (b[0].start+b[0].stop)/2
        if cx > 1040 or b[1].stop > 1150: two |= lab == i
        else: words[cy > 235].append((cx, i))
    near = lambda i: nd.binary_dilation(lab == i, iterations=3)
    letters = [[crisp(np.where(near(i), smooth(.12, .82, hi), 0)) for _, i in sorted(w)] for w in words]
    t2 = nd.binary_dilation(two, iterations=3)
    return letters, crisp(np.where(t2, smooth(.10, .75, hi), 0)), s, t2

def field(mask):
    """Signed distance to the edge of a mask, positive inside."""
    b = mask > .5; return cv2.distanceTransform(b.astype(np.uint8), cv2.DIST_L2, 5)-cv2.distanceTransform((~b).astype(np.uint8), cv2.DIST_L2, 5)

def rim_light(d, light=(-.5, -.86), width=16):
    """How much the bevel along the edge faces the light: 1 towards it, -1 away, 0 inside."""
    s = cv2.GaussianBlur(d, (0, 0), 4); gx = cv2.Sobel(s, cv2.CV_32F, 1, 0, ksize=5); gy = cv2.Sobel(s, cv2.CV_32F, 0, 1, ksize=5); l = np.hypot(gx, gy)+1e-3
    return -(gx*light[0]+gy*light[1])/l*smooth(width, 0, d)*(d > -30)

def stripes(letters):
    """Tiger stripes as tapered, bent strokes across the letters, 0 to 1. Each comes in from one side and ends before the other,
    so a letter's shape never falls apart."""
    out = np.zeros((H, W), np.uint8); r = np.random.default_rng(23)
    def stroke(p, a, n, w, bend, fork=0):
        t = np.linspace(0, 1, 26); ang = a+bend*(t-.3)+.10*np.sin(t*7+r.uniform(0, 6)); step = n/25
        x = p[0]+np.cumsum(np.cos(ang))*step; y = p[1]+np.cumsum(np.sin(ang))*step
        wd = w*np.clip(t/.10, 0, 1)**.6*(1-t**1.7)*(1+.16*np.sin(t*13+r.uniform(0, 6))); nx, ny = -np.sin(ang), np.cos(ang)
        poly = np.concatenate([np.stack([x+nx*wd, y+ny*wd], 1), np.stack([x-nx*wd, y-ny*wd], 1)[::-1]])
        cv2.fillPoly(out, [np.round(poly*8).astype(np.int32)], 255, cv2.LINE_AA, 3)
        if fork: j = int(26*r.uniform(.3, .45)); stroke((x[j], y[j]), ang[j]+fork, n*.5, w*.62, bend*.6)
    for m in letters:
        b = m > .5; y0, y1 = np.where(b.any(1))[0][[0, -1]]
        # Down both sides of every stem, from the left and from the right in turn.
        k = int(r.integers(0, 2))
        for y in np.arange(y0+66, y1-46, 178):
            e = np.flatnonzero(np.diff(np.concatenate([[0], b[int(min(y, y1-3))].astype(int), [0]]))); k += 1
            for i, (l, q) in enumerate(zip(e[::2], e[1::2])):
                w = q-l
                if w < 60: continue
                j = r.uniform(-16, 16); n = min(w*r.uniform(.80, .94), 400)+46; th = r.uniform(43, 52)*min(1, .55+w/420); f = r.random() < .5
                if (k+i) % 2: stroke((l-42, y+j-30), .46+r.uniform(-.08, .08), n, th, -.34, .62 if f else 0)
                else: stroke((q+42, y+j-4), np.pi+.40+r.uniform(-.08, .08), n, th, .34, -.62 if f else 0)
                if w > 420: stroke((q+42, y+j+44) if (k+i) % 2 else (l-42, y+j+34), np.pi+.40 if (k+i) % 2 else .46, n*.8, th*.9, .34 if (k+i) % 2 else -.34)
    return out.astype(np.float32)/255

def comb(roots, length, angle, colour, width, canvas, bend=0, segs=6, spots=None, dark=None, cover=None):
    """Draws tapered hairs in the given order. colour: (n, 2, 3), root and tip. spots: where they are dark instead."""
    t = np.linspace(0, 1, segs+1); x = [roots[:, 0]]; y = [roots[:, 1]]
    for i in range(segs): a = angle+bend*t[i+1]; x.append(x[-1]+np.cos(a)*length/segs); y.append(y[-1]+np.sin(a)*length/segs)
    x, y = np.array(x), np.array(y); P = np.round(np.stack([x, y], -1)*16).astype(np.int32); u = t[1:, None, None]**.8; C = colour[:, 0][None]*(1-u)+colour[:, 1][None]*u
    if spots is not None:      # looked up a little behind, so that edges look combed, not smeared
        q = np.linspace(0, .62, segs)[:, None]; sx = roots[:, 0]+np.cos(angle)*length*q; sy = roots[:, 1]+np.sin(angle)*length*q
        s = spots[np.clip(sy, 0, H-1).astype(int), np.clip(sx, 0, W-1).astype(int)][..., None]; C = C*(1-s)+dark[None]*(.8+.7*u)*s
    C = np.clip(C, 0, 1)*255; w = np.maximum(np.round(width[None]*(1-.75*t[1:, None]**1.6)), 1).astype(int); L = cv2.LINE_AA; line = cv2.line
    for i in range(len(roots)):
        for s in range(segs):
            line(canvas, P[s, i].tolist(), P[s+1, i].tolist(), C[s, i].tolist(), int(w[s, i]), L, 4)
            if cover is not None: line(cover, P[s, i].tolist(), P[s+1, i].tolist(), 255, int(w[s, i]), L, 4)

def fur(letters):
    whole = np.max(letters, 0); d = field(whole); st = stripes(letters); n1, n2, n3 = noise(150, 1), noise(46, 2), noise(260, 3)
    top = np.where(whole.max(1) > .5)[0][0]; v = np.clip((YY-top)/(155*K), 0, 1.3)
    # The coat: gold on top, burnt orange below, cream where a tiger is pale.
    c = lambda *a: np.array(a, np.float32); coat = c(1., .60, .17)*(1-smooth(0, .5, v))[..., None]+c(.93, .39, .06)*(smooth(0, .5, v)*(1-smooth(.5, 1.1, v)))[..., None]+c(.66, .20, .035)*smooth(.5, 1.1, v)[..., None]
    coat = coat*(1+.10*n1+.07*n2)[..., None]; dark = c(.055, .035, .035)
    S = cv2.GaussianBlur(st, (0, 0), 1.6); base = coat*(1-S[..., None])+dark*S[..., None]
    canvas = (np.clip(base*.45, 0, 1)*255).astype(np.uint8).copy(); cover = np.zeros((H, W), np.uint8)
    wind = np.radians(118); lock = 34; r = rng
    # Locks: hairs lean towards the tip of the lock they belong to.
    gy, gx = np.mgrid[0:H//lock+3, 0:W//lock+3]; cx = (gx+r.uniform(-.45, .45, gx.shape))*lock; cy = (gy+r.uniform(-.45, .45, gx.shape))*lock; shade = r.uniform(.84, 1.16, gx.shape)
    from scipy.spatial import cKDTree; tree = cKDTree(np.stack([cx.ravel(), cy.ravel()], 1))
    ys, xs = np.where(d > 3)
    for count, ln, wd, lift in ((70000, 34, 5, .78), (56000, 44, 4, .98), (9000, 52, 3, 1.2)):
        i = r.integers(0, len(xs), count); p = np.stack([xs[i], ys[i]], 1).astype(np.float32)+r.uniform(-.5, .5, (count, 2)); X, Y = p[:, 0].astype(int), p[:, 1].astype(int)
        a = wind+.30*n1[Y, X]+.20*n2[Y, X]; dist, q = tree.query(p); lx, ly = cx.ravel()[q], cy.ravel()[q]; L = ln*r.uniform(.7, 1.25, count)
        ex = p[:, 0]+np.cos(a)*L; ey = p[:, 1]+np.sin(a)*L; tx = lx+np.cos(a)*lock*1.25; ty = ly+np.sin(a)*lock*1.25
        a = np.arctan2(ey*.5+ty*.5-p[:, 1], ex*.5+tx*.5-p[:, 0]); a = np.where(np.cos(a-wind) < .5, wind, a)
        side = np.clip(1-dist/lock*.9, .3, 1)
        k = (shade.ravel()[q]*lift*r.uniform(.84, 1.14, count)*(.66+.46*side))[:, None]; body = coat[Y, X]*k; root = body*.60; tip = body*1.12+c(.10, .06, .02)*k
        o = np.argsort(-(p[:, 0]*np.cos(wind)+p[:, 1]*np.sin(wind))+r.normal(0, 26, count))
        comb(p[o], L[o], a[o], np.stack([root, tip], 1)[o], np.full(count, wd)[o], canvas, bend=r.uniform(-.22, .22, count), spots=S, dark=(dark*k)[o], cover=cover)
    # Hair tips reach over the lower edges, a little over the others, and never into the next letter.
    ds = np.stack([field(m) for m in letters]); own = ds.argmax(0); near = np.sort(ds, 0); reach = np.full((H, W), 6., np.float32)
    for i, m in enumerate(letters): low = np.where((m > .5).any(1))[0][-1]; reach = np.where((own == i) & (YY > min(low, top+165*K)-4), 20, reach)
    reach = np.minimum(reach, (near[-1]-near[-2])-13); over = cover/255.*smooth(-reach-3, -reach+2, d)
    return canvas.astype(np.float32)/255, np.maximum(whole, over*(d < 2)), whole

def feather(L, B, r, bars=.5, light=1.0, kind=0):
    """One feather, pointing down, as RGBA of (L, B) pixels with its quill in the middle. kind 0: short and round, 1: a long flight feather."""
    y, x = np.mgrid[0:L, 0:B].astype(np.float32); t = y/L; c = B/2+np.sin(t*2.2)*B*.03*r.uniform(-1, 1); s = (x-c)/(B/2)
    lean = r.uniform(.72, .9) if kind else 1; ss = np.where(s < 0, s/lean, s)      # a flight feather's leading vane is narrower
    wd = (np.clip(t/.16, 0, 1)**.55*.94*np.clip(1-((t-.50)/.50).clip(0, 1)**2.1, 0, 1)**.62) if kind else np.clip(t/.3, 0, 1)**.7*.96*np.clip(1-((t-.45)/.55).clip(0, 1)**2.0, 0, 1)**.60
    h = np.random.default_rng(int(r.integers(1 << 30))); n1 = cv2.resize(h.normal(size=(8, 3)).astype(np.float32), (B, L), interpolation=cv2.INTER_CUBIC)
    # Barbs run from the quill outwards and down. Here and there they part.
    q = y-np.abs(ss)*B*.62*(1-.25*t); line = np.interp(q.ravel(), np.arange(-B, L), h.normal(size=L+B)).reshape(L, B).astype(np.float32); line = cv2.GaussianBlur(line, (0, 0), 1.7)*1.6
    split = np.zeros_like(q)
    for _ in range(int(r.integers(1, 4))):
        a = r.uniform(.35, .92)*L; g = r.choice([-1, 1]); split = np.maximum(split, np.exp(-((q-a)/(3+B*.022*np.abs(ss)))**2)*(np.sign(s) == g)*smooth(.35, .85, np.abs(ss)))
    edge = wd-np.abs(ss)+line*.022; A = smooth(0, .07, edge)*(1-split*.95)
    # White, with slate bars and a slate quill side, darker where the next row covers it.
    bar = smooth(-.15, .45, np.sin(q/L*2*np.pi*(4.6 if kind else 2.6)+n1*.7+r.uniform(0, 1)))*smooth(.98, .80, t)*smooth(.02, .3, t)*bars
    tone = (.80+.20*smooth(.1, .95, t)-.10*np.abs(ss)+.045*line+.05*n1)*light; tone = tone*(1-.62*bar)-.20*np.exp(-(s/.09)**2)*(ss > 0)*.6
    tone = tone+.10*smooth(.16, .02, edge)*(s < 0)-.16*smooth(.2, .02, edge)*(s > 0)      # lit from the left
    rgb = tone[..., None]*np.array([.985, .99, 1.0], np.float32)+np.array([-.012, 0, .022], np.float32)*(1-tone[..., None])*2
    quill = np.exp(-(s*B/2/((1.6+B*.018)*(1-.7*t)+.6))**2); rgb = rgb*(1-quill[..., None]*.75)+np.array([.97, .93, .84], np.float32)*quill[..., None]*.75
    return np.dstack([rgb, A]).clip(0, 1).astype(np.float32)

def lay(canvas, f, root, angle, shadow=.55):
    """Puts a feather on the canvas (RGBA, premultiplied), its quill at root, pointing along angle, with a shadow on what's below."""
    L, B = f.shape[:2]; pad = 34; f = cv2.copyMakeBorder(f, pad, pad, pad, pad, cv2.BORDER_CONSTANT); d = np.array([np.cos(angle), np.sin(angle)]); n = np.array([d[1], -d[0]])
    M = np.array([[n[0], d[0]], [n[1], d[1]]]); o = np.array(root)-M@np.array([B/2+pad, pad]); cs = np.array([[0, 0], [B+2*pad, 0], [0, L+2*pad], [B+2*pad, L+2*pad]])@M.T+o
    x0, y0 = np.floor(cs.min(0)).astype(int)-2; x1, y1 = np.ceil(cs.max(0)).astype(int)+4; x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
    if x1-x0 < 3 or y1-y0 < 3: return
    T = np.hstack([M, (o-[x0, y0])[:, None]]).astype(np.float32); g = f.copy(); g[..., :3] *= g[..., 3:]; g = cv2.warpAffine(g, T, (x1-x0, y1-y0), flags=cv2.INTER_LINEAR)
    c = canvas[y0:y1, x0:x1]; sh = cv2.GaussianBlur(np.roll(np.roll(g[..., 3], 16, 0), 5, 1), (0, 0), 11)*shadow; c[..., :3] *= (1-sh*(1-g[..., 3]))[..., None]; c[:] = g+c*(1-g[..., 3:])

def tidy(cover, least=4000):
    """Drops the crumbs."""
    lab, n = nd.label(cover > .06); size = np.bincount(lab.ravel()); size[0] = least; return cover*(size[lab] >= least)

def feathers(letters):
    """Rows of feathers like the tiles of a roof, from the tips up. Every stem ends in flight feathers."""
    whole = np.max(letters, 0); d = field(whole); canvas = np.zeros((H, W, 4), np.float32); canvas[..., :3] = [.10, .11, .14]; canvas[..., 3] = 1; r = np.random.default_rng(11)
    top = np.where(whole.max(1) > .5)[0][0]; wind = np.radians(112); dx, dy = np.cos(wind), np.sin(wind); tips = np.zeros((H, W, 4), np.float32); hem = tips.copy()
    def put(f, at, a, *more):
        for c in (canvas, *more): lay(c, f, at, a)
    ends = np.full((H, W), 1e5, np.float32)
    # The ends of the stems: a small fan each, its longest feather in front.
    fans = []
    own = np.stack([field(m) for m in letters]).argmax(0)
    for letter, m in enumerate(letters):
        b = m > .5; low = np.where(b.any(1))[0][-1]; edge = np.where(b.any(0), H-1-b[::-1].argmax(0), 0); foot = edge > min(low, top+162*K)-6; foot &= edge > top+150*K
        lab, n = nd.label(foot)
        for i in range(1, n+1):
            x = np.where(lab == i)[0]
            if len(x) < 60: continue
            for q in range(max(x[0]-260, 0), min(x[-1]+260, W)): yy = int(edge[np.clip(q, x[0], x[-1])]); ends[yy-240:, q] = np.where(own[yy-240:, q] == letter, yy, ends[yy-240:, q])
            k = max(int(round(len(x)/150)), 1)+(len(x) > 150); B = int(len(x)/k*(1.72 if k > 1 else 1.2))
            for j in range(k):
                u = (j+.5)/k; X = x[0]+u*(x[-1]-x[0]); Y = edge[int(X)]+np.interp(u, [0, 1], [52, 24]); L = int(620*r.uniform(.96, 1.04)); fans.append((-j, X, Y, L, B, wind+(.5-u)*.12))
    for x in np.arange(-100, W, 150): put(feather(600, 230, r, bars=.8, light=.86, kind=1), (x-dx*600, top+176*K-dy*600), wind)
    for _, X, Y, L, B, a in sorted(fans, key=lambda q: q[0]): put(feather(L, B, r, bars=r.uniform(.75, .95), light=.94*r.uniform(.97, 1.03), kind=1), (X-np.cos(a)*L, Y-np.sin(a)*L), a, tips)
    # Coverts above them: two or three rows, smaller and whiter towards the top.
    for row, (tip, L, step, bars, light) in enumerate(((.76, 470, 176, (.45, .75), .99), (.44, 400, 164, (.2, .5), 1.03), (.14, 330, 150, (.05, .25), 1.07))):
        xs = np.arange(-60+(row % 2)*step*.5, W, step)
        for x in xs[np.argsort(np.arange(len(xs)) % 2, kind='stable')]:
            k = L*r.uniform(.94, 1.07); a = wind+r.normal(0, .045); X, Y = x+r.normal(0, 9), top+tip*165*K+r.normal(0, 16)
            put(feather(int(k), int(step*1.42), r, bars=r.uniform(*bars), light=light*r.uniform(.96, 1.02), kind=int(row < 2)), (X-np.cos(a)*k, Y-np.sin(a)*k), a, *([hem] if row == 0 else []))
    foot = smooth(-142, -132, YY-ends)
    over = np.maximum(tips[..., 3], hem[..., 3]*whole); ds = np.sort(np.stack([field(m) for m in letters]), 0); over *= smooth(6, 12, ds[-1]-ds[-2])
    # Between the tips, darkness.
    return canvas[..., :3], tidy(np.maximum(whole*(1-foot)+np.maximum(whole*over, over*smooth(-6, 2, d+np.clip(YY-ends+140, 0, None)*.42))*foot, tips[..., 3]*smooth(-6, 2, d+np.clip(YY-ends+140, 0, None)*.42)*smooth(14, 22, ds[-1]-ds[-2]))), None

def brush(two, s, t2):
    """The 2: its own colours, with bristles along the stroke. Also returns how far along the stroke each pixel is, 0 to 1."""
    pts = lambda p: np.array(p, np.float32)/1.2*K
    one = pts([(1285, 300), (1330, 215), (1400, 150), (1480, 112), (1560, 100), (1625, 118), (1655, 165), (1630, 230), (1570, 300), (1480, 370), (1370, 445), (1250, 520), (1140, 590), (1040, 648)])
    base = pts([(1130, 610), (1230, 560), (1330, 525), (1430, 498), (1540, 478), (1700, 440)])
    def curve(p): u = splprep(p.T, s=len(p)*60, k=3)[0]; return np.stack(splev(np.linspace(0, 1, 90), u), 1).astype(np.float32)
    one, base = curve(one), curve(base)
    def along(line, x, y):
        best = np.full(x.shape, 1e9, np.float32); t = np.zeros_like(best); off = np.zeros_like(best); seg = np.linalg.norm(np.diff(line, axis=0), axis=1); start = np.concatenate([[0], np.cumsum(seg)])
        for p, q, l, s0 in zip(line[:-1], line[1:], seg, start):
            e = (q-p)/l; u = np.clip((x-p[0])*e[0]+(y-p[1])*e[1], 0, l); ox, oy = x-p[0]-u*e[0], y-p[1]-u*e[1]; h = np.hypot(ox, oy); w = h < best
            best = np.where(w, h, best); t = np.where(w, s0+u, t); off = np.where(w, h*np.sign(e[0]*oy-e[1]*ox), off)
        return best, t, off, start[-1]
    f = 3; x, y = XX[::f, ::f], YY[::f, ::f]; h1, a1, o1, n1 = along(one, x, y); h2, a2, o2, n2 = along(base, x, y)
    second = smooth(-30, 30, (y-(545-(x/K*1.2-1230)*.33)/1.2*K)+cv2.GaussianBlur((h1-h2), (0, 0), 6)*.6)*(y > 455/1.2*K)
    big = lambda a: cv2.resize(a.astype(np.float32), (W, H), interpolation=cv2.INTER_LINEAR); r = np.random.default_rng(5)
    def bristle(a, o, seed):
        q = np.random.default_rng(seed); out = 0
        for wide, long, amp in ((34, 2600, .45), (11, 1700, .55), (5, 1100, .6)):
            tile = cv2.resize(q.normal(size=(200, 14)).astype(np.float32), (14*16, 200*8), interpolation=cv2.INTER_CUBIC); out = out+amp*cv2.remap(tile, (a/long*16+20).astype(np.float32), ((o/wide+80)*8).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
        return out
    a1, o1, a2, o2, m2 = big(a1), big(o1), big(a2), big(o2), big(second); wob = noise(420, 9, 1)*9
    b = bristle(a1, o1+wob, 1)*(1-m2)+bristle(a2, o2+wob, 2)*m2; t = (a1/(n1+n2))*(1-m2)+((n1*.96+a2)/(n1+n2))*m2; t = .04+.92*t+.018*np.clip(b, -2, 2)
    # The colours of the source without its white rim, spread to the edge.
    keep = nd.binary_erosion(t2, iterations=9) & ((s.max(-1)-s.min(-1)) > .5); g = lambda z: cv2.GaussianBlur(z.astype(np.float32), (0, 0), 7); c = g(s*keep[..., None])/np.maximum(g(keep), 1e-4)[..., None]
    far = nd.distance_transform_edt(g(keep) < .02, return_indices=True)[1]; c = c[far[0], far[1]]; c = cv2.resize(c, (W, H), interpolation=cv2.INTER_CUBIC)
    c = c*(1+.055*np.clip(b, -1.6, 1.6))[..., None]; hot = smooth(.9, 2.1, b)[..., None]; c = c*(1-hot*.34)+np.array([1, .87, .42])*hot*.34; deep = smooth(-1.0, -2.2, b)[..., None]; c = c*(1-deep*.26)
    return c.clip(0, 1), two, t.clip(0, 1)

def layer(fill, cover, body, rim, hue, others=None, line=15*K, fade=None):
    """A finished layer: the black outline, the material with a bevel, and a bright line along the edges that face the light."""
    fade = np.ones((H, W), np.float32) if fade is None else fade
    d = field(body); l = rim_light(d, width=20); inner = np.exp(-np.maximum(d, 0)/13)*(d > 0)*fade; free = smooth(line*.55, 0, field(cover))*(1-fade)
    c = fill*(1-.40*inner-.25*free)[..., None]*(1+.30*l*(d > 0)*fade)[..., None]; e = smooth(1.0, 2.4, d)*smooth(rim+2.2, rim+.6, d); k = e*np.clip(.50+.62*l/np.maximum(smooth(20, 0, d), .05), .22, 1)*fade
    c = c*(1-k[..., None])+np.array(hue, np.float32)*k[..., None]
    o = smooth(line+1.5, line-1.5, cv2.GaussianBlur(cv2.distanceTransform((cover < .5).astype(np.uint8), cv2.DIST_L2, 5), (0, 0), 2))
    if others is not None: o = o*(1-others)
    a = cover+(1-cover)*o; return np.dstack([c*(cover/np.maximum(a, 1e-4))[..., None], a]).clip(0, 1)

def over(a, b): A = b[..., 3:]; o = A+a[..., 3:]*(1-A); return np.dstack([(b[..., :3]*A+a[..., :3]*a[..., 3:]*(1-A))/np.maximum(o, 1e-4), o])

def build():
    (animal, fight), two, s, t2 = cut(); f1, c1, b1 = fur(animal); f2, c2, _ = feathers(fight); b2 = c2; f3, c3, t = brush(two, s, t2)
    fade = lambda b, a, e: smooth(e, a, (YY-np.where(b.max(1) > .5)[0][0])/(155*K))
    words = np.maximum(c1, c2)
    A = layer(f1, c1, b1, 5.5, (1, .90, .70), c2, fade=fade(b1, .55, 1.0)); F = layer(f2, c2, b2, 5.5, (1, 1, 1), c1, fade=fade(b2, .55, 1.0)); T = layer(f3, c3, two, 8, (1, .97, .90), words)
    return A, F, T, t

def shrink(a, k=.5):
    """Half the size, as RGBA bytes in the order of cv2."""
    p = a.astype(np.float32).copy(); p[..., :3] *= p[..., 3:]; p = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); p[..., :3] /= np.maximum(p[..., 3:], 1e-4); p = (p.clip(0, 1)*255+.5).astype(np.uint8); return np.dstack([p[..., 2::-1], p[..., 3]])

if __name__ == '__main__':
    os.makedirs('out', exist_ok=True); A, F, T, t = build(); cv2.imwrite('out/logo.png', shrink(over(over(F, A), T))); print('logo', W//2, H//2)
    # A small one for the menus, without the empty margin.
    small = shrink(over(over(F, A), T), .15); y, x = np.where(small[..., 3] > 2); cv2.imwrite('out/logo_small.png', small[y.min():y.max()+1, x.min():x.max()+1])
    for n, a in (('animal', A), ('fight', F), ('two', T)):
        p = shrink(a); y, x = np.where(p[..., 3] > 2); x0, y0, x1, y1 = [int(v) for v in (x.min()//4*4, y.min()//4*4, x.max()//4*4+4, y.max()//4*4+4)]
        cv2.imwrite(f'out/{n}.png', p[y0:y1, x0:x1]); print(f'{n} Rect2({x0}, {y0}, {x1-x0}, {y1-y0})')
        if n == 'two': cv2.imwrite('out/two_stroke.png', cv2.resize((t*255).astype(np.uint8), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)[y0:y1, x0:x1][::4, ::4])
    r = np.random.default_rng(4); f = np.pad(feather(300, 104, r, bars=.5, kind=1), ((4, 4), (44, 44), (0, 0)))
    # One that has fallen out: curled.
    y, x = np.mgrid[0:f.shape[0], 0:f.shape[1]].astype(np.float32); f[..., :3] *= f[..., 3:]; f = cv2.remap(f, x-70*(y/308-.5)**2*2+16, y, cv2.INTER_LINEAR); f[..., :3] /= np.maximum(f[..., 3:], 1e-4); cv2.imwrite('out/feather.png', shrink(f))
