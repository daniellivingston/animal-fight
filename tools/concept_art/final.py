import sys, os, json, numpy as np; from PIL import Image; from shoot import shoot; from paintfx import paint
T = dict(gorilla=19.5, tiger=14, chimp=17.5, puma=13, grizzly=23, eagle=21, croc=11.5, rhino=18.5, kangaroo=22, cobra=17, wolverine=10.5, cassowary=21)      # in-game height of the drawn pose, Smash units
def k(n): V = np.load(f'mesh/{n}.npz')['V']; return float(T[n]/10/(V[:,1].max()-max(0,V[:,1].min())*(n == 'eagle')))
AMB = [[.42,.47,.58],1.0]
def portrait(n):
    V = np.load(f'mesh/{n}.npz')['V']; lo, hi = V.min(0), V.max(0); yaw = 36; a = np.radians(yaw); X = V[:,0]*np.cos(a)-V[:,2]*np.sin(a); cx = (X.max()+X.min())/2; cy = (lo[1]+hi[1])/2; r = max((X.max()-X.min()), (hi[1]-lo[1]))*(.64 if n in ("croc","rhino") else .56)+.06; d = 9
    at = [cx*np.cos(a), cy, -cx*np.sin(a)]; p = f'out/p_{n}.png'; shoot([dict(file=os.path.abspath(f'mesh/{n}.npz'))], p, yaw, 7, at, d, (880,880), 2*np.degrees(np.arctan(r/d)), 26, ambient=AMB, threads=2); Image.fromarray(paint(np.array(Image.open(p)),3)).save(p)
def turn(n):
    for yaw in (-20, 60, 205):
        p = f'out/t_{n}_{yaw}.png'; shoot([dict(file=os.path.abspath(f'mesh/{n}.npz'))], p, yaw if yaw != -20 else 20, 6, (0,.86,0), 9, (820,640), 19.5 if n == 'tiger' else 15.5, 18, ambient=AMB, threads=2); Image.fromarray(paint(np.array(Image.open(p)),3)).save(p)
def lineup(i):
    rows = (['wolverine','puma','tiger','chimp','gorilla','rhino'],['croc','cobra','eagle','cassowary','kangaroo','grizzly'])[i]; m = []; x = 0; pos = []
    for n in rows:
        V = np.load(f'mesh/{n}.npz')['V']*k(n); a = np.radians(24); X = V[:,0]*np.cos(a)-V[:,2]*np.sin(a); x += .16-X.min(); pos.append(dict(n=n, x=float(x+(X.min()+X.max())/2))); m.append(dict(file=os.path.abspath(f'mesh/{n}.npz'), pos=[x,0,0], scale=k(n), yaw=-24)); x += X.max()
    W = x+.16; H = 2.9; w = 2000; h = int(w*H/W); d = 40; p = f'out/line{i}.png'; job = dict(ortho=H); shoot(m, p, 0, 4, (W/2,H/2-.22,0), d, (w,h), 10, 22, ambient=AMB, threads=2, ortho=H); Image.fromarray(paint(np.array(Image.open(p)),2)).save(p); json.dump(dict(W=W, H=H, pos=pos), open(f'out/line{i}.json','w'), default=float)
if __name__ == '__main__': globals()[sys.argv[1]](int(sys.argv[2]) if sys.argv[2].isdigit() else sys.argv[2])
