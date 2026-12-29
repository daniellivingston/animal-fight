"""Painterly pass: anisotropic Kuwahara-style smoothing, then a light bristle and canvas grain."""
import numpy as np, cv2
def kuwahara(img, r=4, sectors=8, q=6):
    """img float RGB(A premult). Sector-mean blended by inverse variance; sectors stretched along local edges."""
    g = cv2.cvtColor(img[..., :3].astype(np.float32), cv2.COLOR_RGB2GRAY); out = 0; ws = 0
    for i in range(sectors):
        a = 2*np.pi*i/sectors; n = 2*r+1; y, x = np.mgrid[-r:r+1, -r:r+1]; d = np.hypot(x, y); th = np.angle(np.exp(1j*(np.arctan2(y, x)-a)))
        k = (np.exp(-(d/(r*.7))**2)*np.exp(-(th/(np.pi/sectors*1.2))**2)*(d <= r)).astype(np.float32); k[r, r] = k.max()*.6; k /= k.sum()
        m = cv2.filter2D(img.astype(np.float32), -1, k, borderType=cv2.BORDER_REFLECT); gm = cv2.filter2D(g, -1, k, borderType=cv2.BORDER_REFLECT)
        v = np.maximum(cv2.filter2D(g*g, -1, k, borderType=cv2.BORDER_REFLECT)-gm*gm, 0); w = 1/(1+(255*np.sqrt(v)/2.2)**q*.02+1e-6); out = out+m*w[..., None]; ws = ws+w
    return out/ws[..., None]
def grain(shape, seed=0, s=1.0):
    r = np.random.default_rng(seed); n = r.normal(size=shape).astype(np.float32); m = np.zeros((25, 25), np.float32); cv2.line(m, (2, 20), (22, 4), 1, 1)
    a = cv2.filter2D(n, -1, m/m.sum()); b = cv2.GaussianBlur(n, (0, 0), .7); return a/a.std()*.5+b/b.std()*.25
def paint(img, r=4, amt=.011, seed=0):
    """img uint8 RGB(A) -> uint8, alpha kept."""
    f = img.astype(np.float32)/255; al = f[..., 3:] if f.shape[2] == 4 else None
    p = f[..., :3]*(al if al is not None else 1); st = np.concatenate([p, al], -1) if al is not None else p
    k = kuwahara(st, r); 
    if al is not None: a = np.clip(k[..., 3:], 0, 1); c = k[..., :3]/np.maximum(a, 1e-4)
    else: a, c = None, k
    c = np.clip(c, 0, 1); c = c+(c*c*(3-2*c)-c)*.45; g = c.mean(-1, keepdims=True); c = g+(c-g)*1.12
    c = np.clip(c*(1+amt*grain(c.shape[:2], seed)[..., None]*2), 0, 1); bl = cv2.GaussianBlur(c, (0, 0), 1.6); c = np.clip(c+(c-bl)*.7, 0, 1)
    return (np.clip(np.concatenate([c, a], -1) if a is not None else c, 0, 1)*255+.5).astype(np.uint8)
