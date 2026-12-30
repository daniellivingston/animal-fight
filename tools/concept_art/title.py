"""The two animals of the title screen, and all its pictures in the game.
python title.py render        -> out/h_tiger.png and out/h_eagle.png, lit from behind (needs mesh/tiger.npz and mesh/eagle.npz)
python title.py ship ../..    -> ui/title/art/: these two, the parts of the logo (run logo.py first) and the picture for loading, and ui/common/logo.webp, the small one"""
import sys, os, re, json, numpy as np; from PIL import Image
EASE = lambda p, q, v: (lambda t: t*t*(3-2*t))(np.clip((v-p)/(q-p), 0, 1))
WARM, COOL = [1, .50, .16], [.62, .80, 1]
# yaw, half height of the picture, how far its centre is moved from the eyes (right, up); lights: from behind and the other side, their colours, the weak one in front
HEADS = dict(tiger=dict(yaw=46, r=.66, right=-.12, up=0, rims=(520, 200), colours=(WARM, COOL), key=[1, .82, .66], ambient=.05),
             eagle=dict(yaw=44, r=.60, right=-.05, up=-.12, rims=(520, 120), colours=(COOL, [1, .62, .30]), key=[.85, .92, 1], ambient=.06))

def render(n, size=1400):
    from shoot import shoot; from paintfx import paint
    o = HEADS[n]; eyes = json.loads(str(np.load(f'mesh/{n}.npz')['eyes'])); c = np.mean([e['c'] for e in eyes], 0); a = np.radians(o['yaw'])
    right = np.array([np.cos(a), 0, -np.sin(a)]); front = np.array([np.sin(a), 0, np.cos(a)]); at = c+right*o['right']+np.array([0, o['up'], 0])
    p = lambda x, y, z: (at+x*right+np.array([0, y, 0])+z*front).tolist(); at_ = at.tolist(); f = f'out/h_{n}.png'
    lights = [['AREA', p(-2.2, 2.0, -1.8), at_, o['rims'][0], o['colours'][0], 1.2], ['AREA', p(2.6, .8, -1.4), at_, o['rims'][1], o['colours'][1], 1.0], ['AREA', p(1.8, 1.6, 2.6), at_, 9, o['key'], 1.4]]
    shoot([dict(file=os.path.abspath(f'mesh/{n}.npz'))], f, o['yaw'], 2, at_, 7, (size, size), 2*np.degrees(np.arctan(o['r']/7)), 20, lights=lights, ambient=[[.30, .36, .50], o['ambient']], threads=2, ground=False)
    i = Image.fromarray(paint(np.array(Image.open(f)), 5)); (i if n == 'tiger' else i.transpose(Image.FLIP_LEFT_RIGHT)).save(f)

def finish(n, eye, r=.033):
    """The eagle in steel, but for its eye. Both sink into the dark towards the body."""
    a = np.array(Image.open(f'out/h_{n}.png')).astype(np.float32)/255; h, w = a.shape[:2]; Y, X = np.mgrid[0:h, 0:w]/np.array([h, w]).reshape(2, 1, 1); c = a[..., :3]
    iris = np.exp(-(((X-eye[0])/r)**2+((Y-eye[1])/r)**2)**2)[..., None]
    if n == 'eagle': g = (c@np.array([.35, .5, .15]))[..., None]*np.array([.86, .97, 1.13]); k = .66*(1-iris); c = c*(1-k)+g*k
    a[..., :3] = c*(1+iris*.5); a[..., 3] *= (EASE(0, .28, X) if n == 'tiger' else EASE(1, .74, X))*EASE(.86, .56, Y)*EASE(0, .10, Y); return Image.fromarray((a.clip(0, 1)*255+.5).astype(np.uint8))

def ship(root):
    from portraits import IMPORT
    d = f'{root}/ui/title/art/'; os.makedirs(d, exist_ok=True); s = open(f'{root}/ui/title/title_screen.gd').read()
    numbers = lambda name, kind: [float(v) for v in re.search(rf'{name} := {kind}\((.*?)\)', s)[1].split(',')]
    def put(i, name, text, **how):
        i.save(d+name, **how)
        if not os.path.exists(d+name+'.import'): open(d+name+'.import', 'w').write(text)
    soft = IMPORT.replace('0.85', '0.9'); heads = {n: finish(n, numbers(f'_{n.upper()}_EYE', 'Vector2')) for n in HEADS}
    for n, i in heads.items(): put(i, n+'.webp', soft, quality=92, method=6)
    for n in ('animal', 'fight', 'two', 'feather'): put(Image.open(f'out/{n}.png'), n+'.webp', soft, quality=94, method=6)
    put(Image.open('out/logo_small.png'), '../../common/logo.webp', soft, quality=94, method=6)
    put(Image.open('out/two_stroke.png').convert('L'), 'two_stroke.png', IMPORT.replace('compress/mode=1', 'compress/mode=0').replace('mipmaps/generate=true', 'mipmaps/generate=false'), optimize=True)
    # While the game loads: only the eyes, where the title screen has them.
    W, H = 1280, 720; a = np.zeros((H*2, W*2, 3), np.float32)+np.array([.008, .008, .011])
    for n, i in heads.items():
        x, y, w = [int(v*2) for v in numbers(f'_{n.upper()}', 'Rect2')[:3]]; e = numbers(f'_{n.upper()}_EYE', 'Vector2'); i = np.array(i.resize((w, w), Image.LANCZOS)).astype(np.float32)/255
        Y, X = np.mgrid[0:w, 0:w]/w; m = (np.exp(-((((X-e[0])**2+(Y-e[1])**2)/.021**2)**2))*i[..., 3])[..., None]; r = slice(max(-y, 0), min(w, H*2-y)), slice(max(-x, 0), min(w, W*2-x))
        t = a[r[0].start+y:r[0].stop+y, r[1].start+x:r[1].stop+x]; t[:] = t*(1-m[r])+(i[..., :3]*1.25*m).clip(0, 1)[r]
    put(Image.fromarray((a.clip(0, 1)*255+.5).astype(np.uint8)).resize((W, H), Image.LANCZOS), 'splash.png', IMPORT, optimize=True)
if __name__ == '__main__':
    if sys.argv[1] == 'ship': ship(sys.argv[2])
    else:
        for n in sys.argv[2:] or HEADS: render(n)
