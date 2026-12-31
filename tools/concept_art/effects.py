"""The painted bits that fly about in a fight: stars, dust, shards, crates, and what circles every animal's head.
python effects.py render [name...]  -> out/fx_<name>.png
python effects.py ship ROOT         -> match/effects/effect_atlas.webp; prints the table of effect_sprites.gd
python effects.py crate ROOT        -> ui/journey/art/: the crate a new teammate comes in
Tinted ones are grey: dark stays ink, middle grey takes the colour, light becomes white."""
import sys, os, subprocess, numpy as np; from PIL import Image, ImageDraw, ImageFont, ImageFilter
from sculpt import *; from shoot import shoot; from paintfx import paint
AMB = [[.50,.54,.62],1.1]; G = dict(fur='#b8b8b8', light='#f4f4f4', dark='#5a5a5a')
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../ui/theme/fonts/lilita_one.woff2')
rng = lambda s: np.random.default_rng(s)
def go(s, h=.010, pattern=None, **k): return s.build(h).paint(pattern=pattern, **{**dict(dab=.07, dab_n=.18, clump=.03, clump_h=.0, chisel=.15, furry=()), **k})
def shine(col, at=(.35,.75,.55), a=.93, b=.98): return lambda s, V, N, C: mixc(C, hexc(col), smooth(a, b, N @ nz(at)))
nz = lambda v: np.array(v, float)/np.linalg.norm(v)
def mixc(C, c, w): return C*(1-w[:, None])+np.asarray(c)*w[:, None]
# --- what circles their heads
def gorilla():
    s = Sculpt(dict(fur='#f6c927', tip='#4a3218', green='#a7a83a')); p = [(.44*np.cos(a), .44*np.sin(a)+.22, 0, r) for a, r in zip(np.radians(np.linspace(200, 335, 9)), (.05,.10,.135,.15,.155,.15,.13,.095,.05))]
    s.chain(p, k=.05); s.cone(p[0][:3], (p[0][0]-.05,p[0][1]+.10,0), .045,.04, k=.03, col='green'); s.ell(p[-1][:3], (.05,.045,.045), k=.02, col='tip'); return go(s, pattern=lambda s, V, N, C: mixc(C, hexc('#d79a18'), smooth(.0,-.7,N[:,1])*.7))
def tiger():
    s = Sculpt(dict(fur='#3f8fe0', body='#2a1d1a', edge='#1c2c50')); f = ((0,0,1),.22)
    for x in (1,-1): s.chain([(x*.05,.05,0,.05),(x*.24,.20,0,.18),(x*.32,.28,0,.09)], k=.03, flat=f); s.chain([(x*.05,-.02,0,.05),(x*.18,-.20,0,.14)], k=.03, flat=f); s.cone((x*.02,.18,.04),(x*.10,.38,.04),.014,.022, k=.01, col='body')
    s.chain([(0,.20,.03,.05),(0,.0,.03,.055),(0,-.22,.03,.03)], k=.03, col='body')
    def p(s, V, N, C): d = np.min([np.hypot(np.abs(V[:,0])-a, V[:,1]-b)/r for a, b, r in ((.25,.20,.22),(.18,-.18,.17))], 0); C = mixc(C, s.pal['edge'], smooth(.98,1.12,d)*(np.abs(V[:,0]) > .10)); return mixc(C, hexc('#d6f0ff'), smooth(.45,.22,d)*.9)
    return go(s, .008, p)
def puma():
    s = Sculpt(dict(fur='#f7ecc0')); s.ell((0,0,0),(.42,.42,.20)); s.ell((.20,.10,0),(.36,.36,.40), k=.03, op='cut'); return go(s, pattern=lambda s, V, N, C: mixc(C, hexc('#d9b765'), smooth(.12,.02,np.min([np.hypot(V[:,0]-a, V[:,1]-b) for a, b in ((-.28,.10),(-.22,-.20),(-.02,-.34))], 0)-.02)*.6))
def rhino():
    s = Sculpt(dict(fur='#7a5a40', belly='#e8cf9c', beak='#e0452c', ring='#f5d23a', dark='#1c1412')); s.ell((-.04,-.04,0),(.27,.21,.18),(0,0,16), k=.08); s.ell((.17,.18,0),(.145,.135,.13), k=.06); s.ell((.03,-.10,.03),(.18,.14,.15), k=.06, col='belly'); s.cone((-.24,-.10,0),(-.48,-.18,0),.07,.035, k=.05, flat=((0,1,0),.5))
    s.chain([(.28,.18,0,.05),(.42,.15,0,.015)], k=.02, col='beak'); s.ell((.20,.21,.11),(.055,.055,.03), k=.01, col='ring'); s.ell((.205,.212,.135),(.030,.030,.02), k=.004, col='dark'); s.chain([(-.02,.02,.17,.10),(-.26,-.08,.13,.04)], k=.03, flat=((0,0,1),.4))
    for x in (-.02,.08): s.cone((x,-.22,.04),(x+.01,-.38,.04),.02,.018, k=.01, col='beak')
    return go(s, .008)
def croc():
    s = Sculpt(dict(fur='#d8402c', face='#f7eed4', dark='#241a18', brass='#e8b83c')); s.ell((0,0,0),(.35,.35,.13), k=.02); s.ell((0,0,.07),(.265,.265,.09), k=.004, col='face')
    for x in (1,-1): s.ell((x*.24,.33,0),(.13,.09,.10),(0,0,-x*38), k=.02, col='brass'); s.cone((x*.20,-.30,0),(x*.28,-.42,0),.045,.035, k=.02, col='brass')
    s.cone((0,.36,0),(0,.44,0),.03,.045, k=.01, col='brass'); s.cone((0,0,.165),(.02,.17,.165),.026,.020, k=.004, col='dark'); s.cone((0,0,.165),(.13,-.06,.165),.028,.022, k=.004, col='dark'); s.ell((0,0,.165),(.04,.04,.02), k=.004, col='dark'); return go(s, .008)
def wolverine():
    s = Sculpt(dict(fur='#d8f0ff')); 
    for i in range(6):
        a = np.radians(60*i+30); d = np.array([np.cos(a), np.sin(a), 0]); n = np.array([-d[1], d[0], 0]); s.cone((0,0,0), d*.42, .050,.040, k=.02)
        for t, l in ((.20,.12),(.31,.09)): [s.cone(d*t, d*(t+l*.7)+n*q*l, .032,.026, k=.015) for q in (1,-1)]
    return go(s, .007, lambda s, V, N, C: mixc(C, hexc('#6fb4ea'), smooth(.02,.0,np.hypot(V[:,0],V[:,1])-.07)*.7+smooth(.1,-.6,N[:,1])*.6))
def grizzly():
    s = Sculpt(dict(fur='#d8432f', head='#5f7d4b', fin='#a32d24', dark='#1c1512', eye='#f0d860')); s.chain([(-.32,0,0,.05),(-.10,.01,0,.135),(.10,.01,0,.14),(.24,0,0,.10)], k=.05, flat=((0,0,1),.62)); s.chain([(.22,.005,0,.105),(.34,-.005,0,.070),(.42,-.02,0,.03)], k=.04, flat=((0,0,1),.66), col='head')
    for y, l in ((.18,-.50),(-.16,-.48)): s.chain([(-.30,0,0,.05),(-.40,y*.6,0,.06),(l,y,0,.02)], k=.03, flat=((0,0,1),.3), col='fin')
    s.chain([(.06,.12,0,.055),(-.04,.21,0,.035),(-.12,.20,0,.014)], k=.03, flat=((0,0,1),.3), col='fin'); s.ell((.29,.035,.06),(.032,.032,.02), k=.004, col='eye'); s.ell((.295,.035,.078),(.017,.017,.012), k=.002, col='dark')
    return go(s, .008, lambda s, V, N, C: mixc(C, hexc('#f2d9c0'), smooth(-.1,-.75,N[:,1])*np.clip(s.reg['fur'],0,1)*.9))
def chimp():
    s = Sculpt(dict(fur='#9a5e2c', cap='#dcb67e', dark='#3a2012')); s.ell((0,-.04,0),(.30,.33,.30), k=.02); s.cone((0,-.22,0),(0,-.42,0),.14,.02, k=.06); s.ell((0,.20,0),(.27,.17,.27), k=.02, col='cap'); s.cone((0,.34,0),(.05,.45,0),.035,.03, k=.02, col='dark')
    return go(s, .009, lambda s, V, N, C: mixc(C, s.pal['dark'], smooth(.35,.95,np.cos(np.arctan2(V[:,2],V[:,0])*9))*np.clip(s.reg['fur'],0,1)*.5))
def kangaroo():
    s = Sculpt(dict(fur='#cf2f26', cuff='#f6ecd8', thumb='#b8261f')); s.ell((.07,.13,-.02),(.29,.25,.20), k=.05); s.ell((.02,-.06,-.02),(.22,.20,.17), k=.10); s.chain([(-.08,-.14,.06,.085),(-.25,.02,.08,.095),(-.24,.13,.08,.085)], k=.008, col='thumb')
    s.box((.02,-.33,-.01),(.20,.075,.13), k=.004, col='cuff', rd=.04); return go(s, .008, shine('#ffd9cc', (.1,.72,.68), .955, .985))
def cassowary():
    s = Sculpt(dict(fur='#2f6fe0', leaf='#4f8f36', stem='#5a4326')); s.ell((-.17,-.10,0),(.22,.21,.20), k=.01); s.ell((.19,-.14,.05),(.20,.19,.19), k=.01)
    s.chain([(-.17,.10,0,.022),(-.02,.30,0,.026),(.17,.04,.03,.022)], k=.01, col='stem'); s.chain([(0,.30,0,.03),(.20,.38,.02,.085),(.40,.34,.02,.02)], k=.02, col='leaf', flat=((0,0,1),.3)); return go(s, .008, shine('#d6ecff', (-.35,.7,.62), .95, .985))
def eagle():
    s = Sculpt(dict(fur='#8a5a2c', quill='#f2e6cc')); s.chain([(-.30,-.28,0,.04),(-.10,-.10,0,.125),(.14,.12,0,.125),(.36,.36,0,.03)], k=.04, flat=((0,0,1),.22)); s.chain([(-.44,-.42,.02,.018),(-.10,-.10,.035,.020),(.32,.32,.03,.010)], k=.008, col='quill')
    for t in (-.12,.12): s.cone((t+.10,t-.10,0),(t+.02,t-.02,0),.022,.004, k=.01, op='cut')
    def p(s, V, N, C): u = (V[:,0]+V[:,1])*.7; f = np.clip(s.reg['fur'],0,1); C = mixc(C, hexc('#e0a94e'), smooth(.05,-.12,u)*f); return mixc(C, hexc('#40281a'), smooth(.22,.32,u)*f)
    return go(s, .007, p)
def cobra():
    s = Sculpt(dict(fur='#f3ead2')); s.ell((0,-.05,0),(.29,.33,.28), k=.05); s.ell((0,.12,0),(.22,.28,.21), k=.10); r = rng(3); D = [nz((*r.uniform(-1,1,2), r.uniform(.2,1))) for _ in range(16)]
    def p(s, V, N, C): d = V/np.linalg.norm(V, axis=1, keepdims=True); return mixc(C, hexc('#a98a5a'), sum(smooth(.988,.994,d @ q) for q in D).clip(0,1)*.85)
    return go(s, .009, p)
def sammy():
    s = Sculpt(dict(fur='#cfe23a')); s.ell((0,0,0),(.36,.36,.36)); 
    def p(s, V, N, C): x, y, z = (V/np.linalg.norm(V, axis=1, keepdims=True) @ rot(35,30,20)).T; a = np.arctan2(y, x); return mixc(C, hexc('#fbfbef'), smooth(.15,.10,np.abs(z-.52*np.cos(2*a))))
    return go(s, pattern=p, dab_n=.3)
def toast():
    s = Sculpt(dict(fur='#ffd84a')); s.frame(r=(24,-34,8)); s.box((0,0,0),(.34,.15,.27), rd=.06); return go(s, .009, lambda s, V, N, C: mixc(C, hexc('#fff3b8'), smooth(.55,.95,N[:,1])*.8))
def gnocci():
    s = Sculpt(dict(fur='#6b3c1e')); s.frame(r=(0,0,52)); s.ell((0,0,0),(.42,.29,.24), k=.02); Q = rot(0,0,52)
    def p(s, V, N, C): u = V @ Q; C = mixc(C, hexc('#c98a55'), smooth(.90,.98,N @ nz((-.35,.70,.62)))*.9); return mixc(C, hexc('#22100a'), smooth(.055,.030,np.abs(u[:,1]-.055*np.sin(u[:,0]*8))))
    return go(s, .008, p, dab_n=.12)
def huss():
    s = Sculpt(dict(fur='#eef3fa', side='#5b93e6')); a = np.radians(np.linspace(0, 360, 13)); s.chain([(-.24+.145*np.cos(t), -.14+.15*np.sin(t), 0, .062) for t in a], k=.02); s.chain([(-.385,-.13,0,.062),(-.36,.08,0,.062),(-.27,.24,0,.060),(-.15,.33,0,.055)], k=.02)
    s.chain([(.05,.30,0,.062),(.40,.30,0,.062),(.30,.05,0,.062),(.19,-.29,0,.062)], k=.015); n = list(s.ops); s.tag = 'b'
    for o in n: s.ops.insert(0, {**o, 'a': o['a']+np.array([.035,-.03,-.10]), 'b': o['b']+np.array([.035,-.03,-.10]), 'col': 'side'})
    return go(s, .007)
ITEMS = 'gorilla tiger puma rhino croc wolverine grizzly chimp kangaroo cassowary eagle cobra sammy toast gnocci huss'.split()
# --- the rest, in grey
def star():
    s = Sculpt(G); p = [np.array([np.cos(a), np.sin(a), 0])*r for i in range(10) for a, r in [(np.radians(90+36*i), .42 if i % 2 == 0 else .21)]]
    for i in range(0, 10, 2): s.cone((0,0,0), p[i]*.93, .17,.045, k=.09, flat=((0,0,1),.75))
    return go(s, .008, dab_n=.10)
def twinkle():
    s = Sculpt(G)
    for i in range(4): a = np.radians(90*i); s.cone((0,0,0), (.45*np.cos(a), .45*np.sin(a), 0), .10,.012, k=.05, flat=((0,0,1),.8))
    return go(s, .007, dab_n=.10)
def drop(): s = Sculpt(G); s.ell((0,-.12,0),(.23,.23,.21), k=.05); s.cone((0,-.06,0),(.0,.42,0),.17,.015, k=.10); return go(s, .008, dab_n=.10)
def balloon(): s = Sculpt(G); s.ell((0,.06,0),(.33,.38,.33), k=.05); s.cone((0,-.24,0),(0,-.37,0),.12,.035, k=.10); s.cone((0,-.40,0),(0,-.43,0),.02,.06, k=.02); return go(s, .009, lambda s, V, N, C: mixc(C, hexc('#ffffff'), smooth(.965,.985,N @ nz((-.45,.62,.64)))), dab_n=.06)
def heart(): s = Sculpt(G); [s.chain([(x*.17,.13,0,.18),(0,-.32,0,.04)], k=.08) for x in (1,-1)]; return go(s, .008, dab_n=.10)
def shard(seed):
    r = rng(seed); s = Sculpt(G); s.frame(r=(18,-22,r.uniform(0,90))); s.box((0,0,0),(.36,.30,.05), k=.01, rd=.012)
    for i in range(4): a = np.radians(90*i+r.uniform(15,75)); s.box((.46*np.cos(a),.46*np.sin(a),0),(.26,.60,.3),(0,0,np.degrees(a)), k=.004, op='cut', rd=.004)
    return go(s, .007, dab_n=.10, chisel=0)
def puff(seed):
    r = rng(seed); s = Sculpt(G); s.ell((0,-.02,0),(.27,.25,.24), k=.02)
    for i in range(9): a = np.radians(40*i+r.uniform(-12,12)); q = r.uniform(.13,.18); s.ell((.24*np.cos(a), .20*np.sin(a), r.uniform(-.05,.14)), (q,q,q), k=.025)
    return go(s, .009, dab_n=.10, chisel=0)
SHAPES = dict(star=star, twinkle=twinkle, drop=drop, balloon=balloon, heart=heart, shard_a=lambda: shard(2), shard_b=lambda: shard(7), puff_a=lambda: puff(1), puff_b=lambda: puff(5))
def render(n):
    s = (SHAPES.get(n) or globals()[n])(); s.save(f'mesh/fx_{n}.npz'); p = f'out/fx_{n}.png'
    shoot([dict(file=os.path.abspath(f'mesh/fx_{n}.npz'))], p, 0, 4, (0,0,0), 7, (320,320), 2*np.degrees(np.arctan(.54/7)), 20, ambient=AMB, threads=1, ground=False); Image.fromarray(paint(np.array(Image.open(p)), 3)).save(p)
# --- flat ones: distance to an outline in a square from -1 to 1
def wob(a, seed, n=5, amt=.03): r = rng(seed); return sum(amt/(i+1)**.5*np.sin((i+2)*a+r.uniform(0,6.3)) for i in range(n))
def flat(w, h, f, ss=3):
    """f(x, y) -> grey 0..1, alpha 0..1"""
    y, x = np.mgrid[0:h*ss, 0:w*ss]; k = 2/(min(w, h)*ss); g, a = f((x-(w*ss-1)/2)*k, -(y-(h*ss-1)/2)*k); im = Image.fromarray((np.dstack([g, g, g, a])*255).clip(0, 255).astype(np.uint8), 'RGBA'); im = Image.fromarray(paint(np.array(im), 4)); return im.resize((w, h), Image.LANCZOS)
edge = lambda d, w=.012: np.clip(.5-d/w, 0, 1)
def spikes(seed, n, lo, hi, ink=.055):
    r = rng(seed); t = np.sort((np.arange(n)+r.uniform(-.28,.28,n))/n*2*np.pi); L = r.uniform(lo, hi, n)
    def f(x, y):
        a = np.arctan2(y, x) % (2*np.pi); d = np.hypot(x, y); R = 0
        for q, l in zip(t, L): R = np.maximum(R, l*(1-np.abs((a-q+np.pi) % (2*np.pi)-np.pi)/(np.pi/n*2.3)))
        R = np.maximum(R, lo*.70)+.012*np.sin(9*a+3); g = np.full_like(d, .04); g = np.where(d < R-ink*(1+R), .52, g); g = np.where(d < R*.80-ink, .74, g); g = np.where(d < R*.60-ink*.6, 1., g); return g, edge(d-R)
    return f
def ring(x, y): a = np.arctan2(y, x); d = np.hypot(x, y); w = .062+.026*np.sin(a*3+1)+.010*np.sin(a*7); m = np.abs(d-.86-wob(a, 3, amt=.012)); return np.where(m < w-.024, np.where(m < w*.45-.01, 1., .60), .04), edge(m-w)
def splat(x, y):
    a = np.arctan2(y, x); d = np.hypot(x, y); r = rng(9); R = .46+wob(a, 4, 6, .05); D = d-R
    for i in range(13): t = 2*np.pi*(i+r.uniform(-.3,.3))/13; l = r.uniform(.62,.90); u = x*np.cos(t)+y*np.sin(t); v = -x*np.sin(t)+y*np.cos(t); q = r.uniform(.045,.10); D = np.minimum(D, np.where((u > 0) & (u < l), np.abs(v)-q*(.45+.75*(u/l)**3), 9)); D = np.minimum(D, np.hypot(u-l, v)-q*1.25)
    g = np.where(D < -.045, .54, .04); g = np.where((D < -.075) & (np.hypot(x+.16, y-.20) < .22), .82, g); return g, edge(D)
def crack(x, y):
    r = rng(12); D = np.full_like(x, 9.); d = np.hypot(x, y)
    for i in range(11):
        t = 2*np.pi*(i+r.uniform(-.25,.25))/11; p = np.zeros(2); l = 0
        while l < r.uniform(.62,.95):
            t2 = t+r.uniform(-.5,.5); q = p+.17*np.array([np.cos(t2), np.sin(t2)]); e = q-p; h = np.clip(((x-p[0])*e[0]+(y-p[1])*e[1])/(e @ e), 0, 1); D = np.minimum(D, np.hypot(x-p[0]-h*e[0], y-p[1]-h*e[1])-.020*(1-l*.75)); p = q; l = np.hypot(*p)
    for R in (.22, .47): a = np.arctan2(y, x); D = np.minimum(D, np.abs(d-R-.035*np.sin(a*11+R*9))-.007)
    return np.ones_like(x), edge(D, .02)*np.clip(1.25-d, 0, 1)*.95
def streak(x, y): u = x/4; w = .80*np.clip(1-np.abs(u*.98+.35)/1.33, 0, 1)**.7*np.where(u > -.35, 1, np.sqrt(np.clip((u+1)/.65, 0, 1))); d = np.abs(y+.05*np.sin(u*4))-w; return np.where(d < -.16, np.where(d < -.30, 1., .62), .10), edge(d, .05)
FLAT = dict(burst_a=(256,256,spikes(1,11,.70,.98)), burst_b=(256,256,spikes(6,14,.66,.98)), ring=(256,256,ring), splat=(256,256,splat), crack=(256,256,crack), streak=(192,48,streak))
# --- the crate: boards in front, boards behind, a lid, and splinters
def boards(w, h, rows, seed, dark=1., posts=True, paw=False, out=1):
    r = rng(seed); ss = 3; W, H = w*ss, h*ss; im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im); m = 5*ss; ink = (38,24,18,255); wood = np.array([206,150,88])*dark
    def plank(x0, y0, x1, y1, c):
        j = lambda: r.uniform(-1.6,1.6)*ss; q = [(x0+j(), y0+j()), (x1+j(), y0+j()), (x1+j(), y1+j()), (x0+j(), y1+j())]; d.polygon(q, fill=ink); g = 2.6*ss; q = [(q[0][0]+g, q[0][1]+g), (q[1][0]-g, q[1][1]+g), (q[2][0]-g, q[2][1]-g), (q[3][0]+g, q[3][1]-g)]; d.polygon(q, fill=tuple(np.clip(c, 0, 255).astype(int))+(255,))
        L = max(abs(x1-x0), abs(y1-y0)); hor = abs(x1-x0) > abs(y1-y0)
        for _ in range(int(6+L/(26*ss))):
            u = r.uniform(.05,.75); v = r.uniform(.22,.82); l = r.uniform(.10,.30); c2 = tuple(np.clip(c*r.choice([.80,.86,1.12]), 0, 255).astype(int))+(255,); a = (x0+(x1-x0)*u, y0+(y1-y0)*v, x0+(x1-x0)*min(u+l,.95), y0+(y1-y0)*v+j()*.4) if hor else (x0+(x1-x0)*v, y0+(y1-y0)*u, x0+(x1-x0)*v+j()*.4, y0+(y1-y0)*min(u+l,.95)); d.line(a, fill=c2, width=int(r.uniform(1.2,2.6)*ss))
        d.line([(q[0][0]+ss, q[0][1]+ss*1.2), (q[1][0]-ss, q[1][1]+ss*1.2)], fill=tuple(np.clip(c*1.25, 0, 255).astype(int))+(255,), width=int(1.6*ss))
    hh = (H-2*m)/rows
    for i in range(rows): plank(m+3*ss, m+hh*i+ss*.6, W-m-3*ss, m+hh*(i+1)-ss*.6, wood*r.uniform(.90,1.06))
    if paw:
        t = Image.new('L', (W, H)); q = ImageDraw.Draw(t); u = H*.40; dot = lambda x, y, rx, ry: q.ellipse((W/2+(x-rx)*u, H*.53+(y-ry)*u, W/2+(x+rx)*u, H*.53+(y+ry)*u), fill=255); dot(0, .34, .44, .32); dot(-.26, .50, .24, .22); dot(.26, .50, .24, .22); [dot(x, y, .175, .235) for x, y in ((-.62,-.10),(-.23,-.50),(.23,-.50),(.62,-.10))]; a = np.array(t.rotate(-9, Image.BICUBIC), float)/255
        n = rng(4).normal(size=(H//8+1, W//8+1)); n = np.array(Image.fromarray(n.astype(np.float32)).resize((W, H), Image.BICUBIC)); a *= np.clip(1.25-np.clip(n-.6, 0, 1)*1.6, 0, 1); I = np.array(im, float); I[..., :3] = I[..., :3]*(1-a[..., None]*.86)+np.array([150,28,22])*a[..., None]*.86; im = Image.fromarray(I.astype(np.uint8)); d = ImageDraw.Draw(im)
    if posts:
        for x in (m, W-m-30*ss): plank(x, m-ss, x+30*ss, H-m+ss, wood*1.05); [d.ellipse((x+15*ss-3*ss, y-3*ss, x+15*ss+3*ss, y+3*ss), fill=ink) for y in (m+hh*.5, H-m-hh*.5)]
    return Image.fromarray(paint(np.array(im), 4)).resize((w*out, h*out), Image.LANCZOS)
WOOD = dict(crate_front=(320,160,3,1,1.,True,True), crate_back=(320,160,3,2,.52,False,False), lid=(192,64,1,3,1.04,False,False), plank_a=(192,44,1,4,1.,False,False), plank_b=(192,44,1,5,.88,False,False))
PLACE = dict(burst_a=(0,0), burst_b=(256,0), ring=(512,0), splat=(768,0), puff_a=(0,256,256), puff_b=(256,256,256), crack=(512,256), crate_front=(0,512), crate_back=(320,512), lid=(640,512), plank_a=(640,578), plank_b=(640,624), streak=(832,512))
for i, n in enumerate('star twinkle drop shard_a shard_b balloon heart'.split()): PLACE[n] = (96*i, 672, 96)
for i, n in enumerate(ITEMS): PLACE[n] = (128*(i % 8), 768+128*(i//8), 128)
INK = {**{n: 3.2 for n in ITEMS}, 'puff_a': 0, 'puff_b': 0}
def tile(n, size):
    """The rendered picture with an ink line around it, and grey ones spread so that their body is middle grey."""
    im = Image.open(f'out/fx_{n}.png').convert('RGBA'); w = INK.get(n, 3.0); A = np.array(im, float)
    if n in SHAPES: a = A[..., 3] > 200; g = A[..., :3].mean(-1); m = np.median(g[a]); lo, hi = np.quantile(g[a], (.02, .985)); g = np.where(g < m, .20+.32*(g-lo)/(m-lo), .52+.48*((g-m)/(hi-m))**1.15).clip(.16, 1)*255; A[..., :3] = g[..., None]
    k = 320/size; pad = 3; A[..., :3] = np.where(A[..., 3:] > 8, A[..., :3], 0); al = Image.fromarray(A[..., 3].astype(np.uint8))
    if w:
        o = np.array(al.filter(ImageFilter.MaxFilter(int(w*k)//2*2+1)).filter(ImageFilter.GaussianBlur(k*.6)), float)/255; q = A[..., 3:]/255; c = A[..., :3]*q+np.array([30,20,18] if n in ITEMS else [12]*3)*(1-q); A = np.dstack([c, np.maximum(o, q[..., 0])*255])
    s = size-2*pad; im = Image.fromarray(A.clip(0, 255).astype(np.uint8), 'RGBA').resize((s, s), Image.LANCZOS); t = Image.new('RGBA', (size, size)); t.paste(im, (pad, pad)); return t
def ship(root):
    out = Image.new('RGBA', (1024, 1024)); rows = []
    for n, at in PLACE.items():
        im = flat(*FLAT[n]) if n in FLAT else boards(*WOOD[n]) if n in WOOD else tile(n, at[2]); out.paste(im, at[:2]); rows.append(f'\t&"{n}": Rect2({at[0]}, {at[1]}, {im.width}, {im.height}),')
    A = np.array(out); a = A[..., 3] > 0; out = Image.fromarray(A); d = f'{root}/match/effects'; os.makedirs(d, exist_ok=True); out.save(d+'/effect_atlas.webp', quality=94, method=6, exact=True)
    from portraits import IMPORT
    if not os.path.exists(d+'/effect_atlas.webp.import'): open(d+'/effect_atlas.webp.import', 'w').write(IMPORT)
    print('\n'.join(rows))
def crate(root):
    """The crate a new teammate comes in (RecruitScreen): closed, and seen from close up."""
    from portraits import IMPORT
    for n, (w, h, rows, seed, dark, posts, paw) in dict(crate=(380,236,4,11,1.,True,True), crate_lid=(424,46,1,12,1.10,False,False)).items():
        f = f'{root}/ui/journey/art/{n}.webp'; os.makedirs(os.path.dirname(f), exist_ok=True); boards(w, h, rows, seed, dark, posts, paw, 2).save(f, quality=92, method=6, exact=True)
        if not os.path.exists(f+'.import'): open(f+'.import', 'w').write(IMPORT)
if __name__ == '__main__':
    if sys.argv[1] in ('ship', 'crate'): globals()[sys.argv[1]](sys.argv[2])
    else: [render(n) for n in sys.argv[2:] or [*ITEMS, *SHAPES]]
