"""Pictures of the fighters for the menus, in the look of the concept art.
python portraits.py render [name...]  -> out/h_<name>.png, a close-up of the head
python portraits.py ship ROOT [name...] -> <name>_head.webp and <name>_hero.webp in the game's fighters/roster/<name>/ (heroes come from final.py portrait)"""
import sys, os, json, numpy as np; from PIL import Image; from shoot import shoot; from paintfx import paint
AMB = [[.42,.47,.58],1.0]
# Framed around the eyes: half height of the picture, then how far its centre is moved (forward, up).
R = dict(gorilla=(.54,-.06,-.04), tiger=(.42,.02,-.08), puma=(.36,.0,-.06), rhino=(.74,1.0,-.16), croc=(.62,.24,-.08), wolverine=(.36,.02,-.06), grizzly=(.46,.02,-.08),
    chimp=(.36,-.02,-.05), kangaroo=(.42,-.08,.05), cassowary=(.36,.04,.04), eagle=(.36,.02,-.08), cobra=(.38,.02,-.08), sammy=(.50,-.02,-.06), toast=(.50,-.04,-.02), gnocci=(.52,-.02,.04), huss=(.56,.02,-.02))
def head(n, yaw=36, size=512):
    eyes = json.loads(str(np.load(f'mesh/{n}.npz')['eyes'])); c = np.mean([e['c'] for e in eyes], 0); r, f, u = R[n]; d = 7; p = f'out/h_{n}.png'
    at = [float(c[0]+f), float(c[1]+u), float(c[2])]
    shoot([dict(file=os.path.abspath(f'mesh/{n}.npz'))], p, yaw, 5, at, d, (size,size), 2*np.degrees(np.arctan(r/d)), 26, ambient=AMB, threads=2, ground=False)
    Image.fromarray(paint(np.array(Image.open(p)),3)).save(p)
# Lossy with mipmaps, because the menus show them at any size.
IMPORT = '''[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=1
compress/lossy_quality=0.85
mipmaps/generate=true
process/fix_alpha_border=true
detect_3d/compress_to=0
'''
def ship(root, names=()):
    for n in names or R:
        d = f'{root}/fighters/roster/{n}/{n}'
        Image.open(f'out/h_{n}.png').resize((384,384), Image.LANCZOS).save(d+'_head.webp', quality=92, method=6)
        im = Image.open(f'out/p_{n}.png'); a = np.array(im)[..., 3] > 200; y, x = np.where(a); m = 14
        # The body and a little of its shadow, standing on the lower edge.
        im = im.crop((max(x.min()-m, 0), max(y.min()-m, 0), min(x.max()+m, im.width), min(y.max()+m, im.height))); k = min(720/max(im.size), 1)
        # The shadow fades out before the picture ends.
        A = np.array(im).astype(np.float32); h, w = A.shape[:2]; X, Y = np.meshgrid(np.arange(w), np.arange(h)); e = np.minimum(np.minimum(X, w-1-X)/70, (h-1-Y)/12).clip(0, 1)
        A[..., 3] *= np.where(A[..., 3] > 200, 1, e*e*(3-2*e)); im = Image.fromarray(A.astype(np.uint8))
        im.resize((round(im.width*k), round(im.height*k)), Image.LANCZOS).save(d+'_hero.webp', quality=92, method=6)
        for e in ('_head', '_hero'):
            if not os.path.exists(d+e+'.webp.import'): open(d+e+'.webp.import', 'w').write(IMPORT)
        print(n, im.size)
if __name__ == '__main__':
    if sys.argv[1] == 'ship': ship(sys.argv[2], sys.argv[3:])
    else:
        for n in sys.argv[2:] or R: head(n)
