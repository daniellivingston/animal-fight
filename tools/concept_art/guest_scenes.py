"""Pictures of the guests: portraits, a size line-up with the cast, and each signature move on a real stage. python guest_scenes.py <job>"""
import sys, os, json; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.environ.get('GAME_ART', os.path.join(HERE, '../game_art')))
import numpy as np, cv2, scenes; os.chdir(HERE)
from PIL import Image
from kit import *
import final; from sculpt import rot, noise3
SIZE = dict(sammy=.95, sammy_bark=.95, toast=.92, gnocci=.96, mog=1.16, huss=.98, huss_up=.98); scale = lambda n: SIZE[n] if n in SIZE else final.k(n)
AMB = [[.46,.50,.60],1.05]
def portrait(n, yaw=36, cy=None, r=None, out=None, size=900):
    V = np.load(f'mesh/{n}.npz')['V']; a = np.radians(yaw); X = V[:,0]*np.cos(a)-V[:,2]*np.sin(a); lo, hi = V[:,1].min(), V[:,1].max(); cx = (X.max()+X.min())/2; cy = cy or (lo+hi)/2; r = r or max(X.max()-X.min(), hi-lo)*.545+.05; d = 9
    p = f'out/{out or "p_"+n}.png'; shoot([dict(file=os.path.abspath(f'mesh/{n}.npz'))], p, yaw, 7, [cx*np.cos(a), cy, -cx*np.sin(a)], d, (size,size), 2*np.degrees(np.arctan(r/d)), 26, ambient=AMB, threads=2); Image.fromarray(final.paint(np.array(Image.open(p)),3)).save(p)
def lineup(*_):
    m, x, pos = [], 0, []
    for n in ('huss','toast','gorilla','sammy','tiger','gnocci','mog'):
        yaw = 24 if n != 'mog' else 62; V = np.load(f'mesh/{n}.npz')['V']*scale(n); a = np.radians(yaw); X = V[:,0]*np.cos(a)-V[:,2]*np.sin(a); x += .14-X.min(); pos.append(dict(n=n, x=float(x+(X.min()+X.max())/2))); m.append(dict(file=os.path.abspath(f'mesh/{n}.npz'), pos=[x,0,0], scale=scale(n), yaw=-yaw)); x += X.max()
    W, H = x+.14, 3.0; w = 2200; h = int(w*H/W); p = 'out/gline.png'; shoot(m, p, 0, 4, (W/2,H/2-.18,0), 40, (w,h), 10, 22, ambient=AMB, threads=3, ortho=H); Image.fromarray(final.paint(np.array(Image.open(p)),2)).save(p); json.dump(dict(W=W, H=H, pos=pos), open('out/gline.json','w'))
def turned(n, r, name, flip=False):
    """A copy of a sculpt turned in the air round its middle."""
    d = dict(np.load(f'mesh/{n}.npz')); R = rot(*r); c = np.array([0, (d['V'][:,1].min()+d['V'][:,1].max())/2, 0]); e = json.loads(str(d['eyes']))
    for q in e: q['c'] = ((np.array(q['c'])-c) @ R.T).tolist(); q['look'] = (R @ q['look']).tolist(); q['up'] = (R @ q['up']).tolist()
    np.savez(f'mesh/{name}.npz', V=((d['V']-c) @ R.T).astype(np.float32), F=d['F'], N=(d['N'] @ R.T).astype(np.float32), C=d['C'], eyes=json.dumps(e)); return name
def fly(n, pos, r, yaw=0): t = turned(n, r, f't_{n}'); return put(t, pos, scale(n), yaw)
def stand(n, x, y=0, z=0, yaw=-24, flip=False): return put(n, (x,y,z), scale(n), yaw if not flip else -yaw, **(dict(flip=True) if flip else {}))
def crescents(name, at, d, rs, span=34, w=.10, col='#fff3cf', wob=0):
    """Sound, drawn: bands in the picture plane that swell in the middle."""
    V, F, C, k = [], [], [], 0; a0 = np.arctan2(d[1], d[0])
    for j, r in enumerate(rs):
        t = np.linspace(-1, 1, 25); a = a0+np.radians(span)*t; ww = w*(1-.10*j)*(1-t*t)**.7+.004
        for i in range(25): e = np.array([np.cos(a[i]), np.sin(a[i]), 0]); V += [at+e*(r-ww[i]/2), at+e*(r+ww[i]/2)]; C += [L(col)*(1.1-.10*j)]*2; F += [[k+i*2, k+i*2+1, k+i*2+3, k+i*2+2]] if i < 24 else []
        k += 50
    return store(name, V, F, C, np.tile([0,0,1.], (len(V), 1)))
def streaks(name, items, col):
    """Tapered trails: (tip, tail, width)."""
    V, F, C, k = [], [], [], 0
    for a, b, w in items:
        a, b = np.array(a, float), np.array(b, float); d = (a-b)/np.linalg.norm(a-b); n = np.cross([0,0,1], d); V += [a+n*w, a-n*w, b-n*w*.05, b+n*w*.05]; F += [[k, k+1, k+2, k+3]]; C += [L(col)]*4; k += 4
    return store(name, V, F, C, np.tile([0,0,1.], (len(V), 1)))
def swoosh(name, c, r, a0, a1, w, col, z=0):
    t = np.linspace(0, 1, 30); a = np.radians(a0+(a1-a0)*t); ww = w*np.sin(np.pi*np.clip(t*.92+.04, 0, 1))**.8*t**.5; V, F = [], []
    for i in range(30): e = np.array([np.cos(a[i])*r[0], np.sin(a[i])*r[1], 0]); n = e/np.linalg.norm(e); V += [np.array(c)+e-n*ww[i]/2+[0,0,z], np.array(c)+e+n*ww[i]/2+[0,0,z]]; F += [[i*2, i*2+1, i*2+3, i*2+2]] if i < 29 else []
    return store(name, V, F, [L(col)]*60, np.tile([0,0,1.], (60, 1)))
def burst(name, n, a, b, col, seed=1, z=0):
    """A jagged comic-book star."""
    g = np.random.default_rng(seed); t = np.linspace(0, 2*np.pi, n*2, endpoint=False); R = np.where(np.arange(n*2) % 2, a, b)*g.uniform(.85, 1.15, n*2); V = np.vstack([[0,0,z], np.c_[R*np.cos(t), R*np.sin(t), 0*t+z]]); return store(name, V, [[0, 1+i, 1+(i+1) % (n*2)] for i in range(n*2)], [L(col)]*len(V), np.tile([0,0,1.], (len(V), 1)))
def pat(name, r):
    from guests import Guest; s = Guest(dict(b='#ffe26a')); s.tag = 'b'
    with s.frame((0,0,0), r): s.box((0,0,0),(.17,.075,.14), k=.01, col='b', rd=.03)
    s.build(.012).paint(furry=(), dab_v=.03, chisel=.2, tip_v=0).save(f'mesh/{name}.npz'); return name
def scene(stage, extra, out, c, size=(1600,900), samp=18, skip=(), **over):
    k = scenes.capture(stage); k['items'] = [i for i in k['items'] if not any(q in i['file'] for q in skip)]; os.chdir(HERE); st = sys.modules['stages']; st.sky = sky; o = f'out/{out}.png'; shoot(k['items']+extra, o, c['yaw'], c['elev'], c['at'], c['dist'], size, c['fov'], samp, k['lights']+over.pop('lights', []), ground=False, ambient=k['ambient'], threads=2, points=k['points']); finish(np.array(Image.open(o)), k['bg'](size), o.replace('.png','.jpg'), r=3, **{**k['fx'], **over})
glow = lambda n, g=1.6, pos=(0,0,0): put(n, pos, mat='glow', glow=g)
def bark(**k):
    crescents('fx_bark', np.array([-4.55,.98,.3]), (1,.10,0), (.62,1.0,1.42,1.9), 31, .15)
    scene('outback', [stand('sammy_bark',-5.3,yaw=-16), glow('fx_bark',1.3), fly('kangaroo',(-.55,1.75,-.5),(0,-25,50)), fly('wolverine',(-1.75,.42,.4),(0,-150,-34))], 'g_bark', cam(8.6,-3.2,1.22,4,30), skip=('ou_log',), **k)
def butter(**k):
    m = [stand('toast',-2.75,.18,yaw=-14)]; path = [(-1.35,.92,20),(-.45,1.04,70),(.45,1.06,130)]
    m += [put(pat(f'fx_pat{i}',(20+q,30,-14+q)),(x,y,.1)) for i, (x,y,q) in enumerate(path)]; m += [glow(streaks('fx_streak', [((x-.2,y+dy,.05),(x-.72-.1*j,y+dy-.02,.05),.026) for x, y, _ in path for j, dy in enumerate((.07,0,-.07))], '#ffe680'),1.4)]
    scene('himalaya', m+[fly('gorilla',(1.75,.92,0),(0,205,20))], 'g_butter', cam(8.4,-.55,1.25,4,30), **k)
def six(**k):
    m = [stand('huss',-.9,yaw=-4), glow(swoosh('fx_s7',(-.45,.80,.30),(.62,.80),-62,28,.15,'#fff6df'),1.3)]
    m += [glow(burst('fx_hit',9,.16,.42,'#fff2b0',4),1.6,(.62,1.18,.5))]
    scene('serengeti', m+[fly('croc',(1.62,1.62,0),(0,195,-42))], 'g_six', cam(7.2,.25,1.12,4,30), **k)
def mog(**k):
    W, H = k.get('size', (1600,900)); m = [stand('mog',0,yaw=-90+6), glow(burst('fx_star',26,2.0,4.6,'#8f8f8f',7),.62,(0,1.35,-2.2)), fly('tiger',(-2.75,2.25,.6),(20,-30,48)), fly('chimp',(2.55,2.60,.5),(0,200,-55)), fly('croc',(-3.05,.62,.9),(0,-20,-155)), fly('puma',(2.75,.95,.8),(0,170,48))]
    scene('tokyo', m, 'g_mog', cam(8.9,0,1.42,3,30), skip=('to_scaf','to_beam','to_s2','to_b1'), rain=0, motes=0, bloom=.3, **k); im = np.asarray(Image.open('out/g_mog.jpg')).astype(np.float32)/255; a = np.asarray(Image.open('out/g_mog.png'))[..., 3]/255.
    hsv = cv2.cvtColor(im, cv2.COLOR_RGB2HSV); X, Y = np.meshgrid(np.arange(W), np.arange(H)); cx, cy = W*.5, H*.47; dx, dy = (X-cx)/H, (Y-cy)/H; r = np.hypot(dx, dy); gold = smooth(28,36,hsv[...,0])*smooth(58,50,hsv[...,0])*smooth(.50,.65,hsv[...,1])*smooth(.35,.5,hsv[...,2])*smooth(.16,.13,np.abs(dx))*smooth(.02,-.02,dy)*smooth(-.42,-.38,dy)
    g = im @ np.array([.30,.55,.15]); g = np.clip((g-.06)*1.35, 0, 1); g = g+(g*g*(3-2*g)-g)*.7
    rng = np.random.default_rng(3); n = 240; v = rng.uniform(0, 1, n)**3; s0 = rng.uniform(.52,.95,n); q = ((np.arctan2(dy, dx)+np.pi)/(2*np.pi)*n); i = q.astype(int) % n; f = np.abs(q-np.floor(q)-.5)*2; ln = v[i]*smooth(1,.2,f)*smooth(s0[i],s0[i]+.25,r)
    o = 1-(1-g)*(1-np.clip(ln*1.1, 0, 1)); o = o*(1-.45*smooth(.55,1.05,r)); o = o[..., None].repeat(3, 2); o = o*(1-gold[..., None])+im*1.1*gold[..., None]; Image.fromarray((np.clip(o, 0, 1)*255).astype(np.uint8)).save('out/g_mog.jpg', quality=93)
if __name__ == '__main__':
    q = dict(size=(960,540), samp=8) if 'draft' in sys.argv else {}
    f = sys.argv[1]; globals()[f](**q) if f in ('bark','butter','six','mog') else globals()[f](*sys.argv[2:3])
