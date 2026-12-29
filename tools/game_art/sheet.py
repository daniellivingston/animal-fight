"""python sheet.py gorilla name out.png cols shots...   shot: anim:frame ; 'atk' expands to every attack's key frames"""
import sys, json, os, subprocess, importlib
n, out, cols = sys.argv[1], os.path.abspath(sys.argv[2]), int(sys.argv[3]); M = importlib.import_module(n+'_moves').moves(); shots = []; cell = [float(x) for x in os.environ.get('CELL', '4.0,2.6').split(',')]
for a in sys.argv[4:]:
    nm, _, fs = a.partition(':')
    for f in (fs.split(',') if fs else [str((M[nm]['hitboxes'][0]['start_frame']))]):
        s = dict(anim=nm, frame=int(f)); mv = M.get(nm); s['boxes'] = [[*h['offset'], h['radius'], h.get('grab', False)] for h in mv['hitboxes'] if 'offset' in h and h['start_frame'] <= int(f) <= h['end_frame']] if mv else []; shots.append(s)
g = os.path.abspath(f'glb/{n}/{n}'); job = dict(glb=g+'.glb', albedo=g+'_albedo.png', normal=g+'_normal.png', cols=cols, cell=cell, yaw=20, shots=shots, out=out); p = out+'.json'; json.dump(job, open(p, 'w'))
r = subprocess.run(['xvfb-run','-a',os.environ.get('GODOT', 'godot'),'--path','prev','--rendering-driver','opengl3','--resolution','1920x1200','--',p], capture_output=True, text=True, timeout=110)
if not os.path.exists(out) or 'ERROR' in r.stderr: print(r.stdout[-900:], r.stderr[-1500:])
