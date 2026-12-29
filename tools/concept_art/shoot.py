"""python shoot.py name out yaw height ty W H samples"""
import json, subprocess, sys, math, os
B = os.environ.get('BLENDER', 'blender')
KEY = [['SUN',[3,6,4],[0,0,0],3.1,[1,.91,.78],5],['AREA',[-4,3.6,-3.5],[0,1,0],560,[.5,.75,1],2.5],['AREA',[-3,2,5],[0,1,0],70,[.55,.65,1],4]]
def shoot(meshes, out, yaw=35, elev=6, at=(0,.95,0), dist=8, size=(900,900), fov=22, samples=24, lights=None, **kw):
    a, e = math.radians(yaw), math.radians(elev)
    pos = [at[0]+dist*math.sin(a)*math.cos(e), at[1]+dist*math.sin(e), at[2]+dist*math.cos(a)*math.cos(e)]
    job = dict(meshes=meshes, out=os.path.abspath(out), size=size, samples=samples, lights=lights or KEY, cam=dict(pos=pos, at=list(at), fov=fov, **({'ortho': kw.pop('ortho')} if 'ortho' in kw else {})), **kw)
    p = out+'.json'; json.dump(job, open(p, 'w'), default=float); r = subprocess.run([B,'-b','--python-exit-code','1','-P','render.py','--',p], capture_output=True, text=True)
    if r.returncode: print(r.stdout[-1500:], r.stderr[-1500:]); raise SystemExit(1)
if __name__ == '__main__':
    from PIL import Image
    n = sys.argv[1]; yaw = float(sys.argv[2]) if len(sys.argv) > 2 else 38
    shoot([dict(file=os.path.abspath(f'mesh/{n}.npz'))], f'out/{n}_{int(yaw)}.png', yaw, ambient=[[.35,.42,.55],.8], **json.loads(sys.argv[3] if len(sys.argv) > 3 else '{}'))
    import numpy as np; from paintfx import paint; i = Image.fromarray(paint(np.array(Image.open(f'out/{n}_{int(yaw)}.png')), 3)); b = Image.new('RGBA', i.size, (150,160,140,255)); b.alpha_composite(i); b.convert('RGB').save(f'out/{n}_{int(yaw)}.jpg', quality=92)
