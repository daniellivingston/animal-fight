"""Writes the clips of moods.py into the models that are in the game already, without sculpting and baking them again.
python clips.py              all fighters
python clips.py tiger toast  only these
A model has its whole skeleton in it, but not its scale. That's found by making the flourish again until it's the one in
the model, which also proves that the skeleton was read correctly."""
import sys, os, json, struct, pickle, importlib, numpy as np
import moods
from cast import FIGHTERS
ROOT = os.environ.get('GAME', os.path.abspath('../..'))
TYPES = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}; WIDE = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
def read(path):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]; return json.loads(raw[20:20+n]), raw[28+n:]
def array(g, data, i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; return np.frombuffer(data, TYPES[a['componentType']], a['count']*WIDE[a['type']], v['byteOffset']).reshape(a['count'], -1)
def skeleton(g):
    """Names, parents and joints in meters."""
    joints = g['skins'][0]['joints']; names = [g['nodes'][i]['name'] for i in joints]; parent = {b: None for b in names}
    for i in joints: parent.update({g['nodes'][c]['name']: g['nodes'][i]['name'] for c in g['nodes'][i].get('children', [])})
    at = {}
    def place(b): at[b] = at.get(b, np.array(g['nodes'][names.index(b)].get('translation', (0,0,0)), float)+(place(parent[b]) if parent[b] else 0)); return at[b]
    [place(b) for b in names]; return names, parent, at
def rig(n, g, data):
    """The rig of a model in the game, with its moves."""
    names, parent, at = skeleton(g); os.makedirs('mesh', exist_ok=True); save = lambda k: pickle.dump(dict(names=names, J={b: at[b]/k for b in names}, parent=parent, k=k), open(f'mesh/{n}_rig.pkl', 'wb'))
    clip = next(a for a in g['animations'] if a['name'] == 'flourish'); r = None; there = []
    for c in clip['channels']:
        s = clip['samplers'][c['sampler']]; there.append((names[c['target']['node']], c['target']['path'], np.round(array(g, data, s['input'])[:, 0]*60).astype(int), array(g, data, s['output'])))
    def off(k):
        """How far the flourish at this scale is from the one in the model."""
        r.k = k; r.J = {b: at[b]/k for b in names}; r.anim('flourish', *moods.of(r)['flourish']); sol = r.anims['flourish']; e = 0.
        for b, what, frames, v in there:
            p = r.parent[b]
            for f, q in zip(frames, v):
                R, X = sol[f]
                if what == 'translation': e = max(e, np.abs((R[p].T @ (X[b]-X[p]) if p else X[b])*k-q).max())
                else: m = (R[p].T if p else np.eye(3)) @ R[b]; x, y, z, w = q; e = max(e, np.abs(m[:, 0]-(1-2*(y*y+z*z), 2*(x*y+z*w), 2*(x*z-y*w))).max(), np.abs(m[:, 1]-(2*(x*y-z*w), 1-2*(x*x+z*z), 2*(y*z+x*w))).max())
        return e
    try: k = pickle.load(open(f'mesh/{n}_rig.pkl', 'rb'))['k']                         # found before
    except FileNotFoundError: k = 0
    save(k or FIGHTERS[n]['stats']['height']/10/2.); r = importlib.import_module(n+'_moves').animate()
    if not k:
        ks = np.geomspace(.25, 1.6, 24)
        for _ in range(8): i = int(np.argmin([off(k) for k in ks])); ks = np.linspace(ks[max(i-1, 0)], ks[min(i+1, len(ks)-1)], 7)
        k = float(ks[3])
    e = off(k); print(n, 'scale', round(k, 5), 'off by', round(float(e), 5)); assert e < .008, f'{n}: this is not the skeleton its moves are for'
    save(k); return r
def write(path, g, data, clips, r):
    """The same model with clips in place of those with their names."""
    buf = bytearray(); views, acc, old = [], [], {}
    def put(b, view, a):
        while len(buf) % 4: buf.append(0)
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(b), **view)); buf.extend(b); acc.append(dict(bufferView=len(views)-1, **a)); return len(acc)-1
    def keep(i):
        if i not in old: a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; old[i] = put(data[v['byteOffset']:v['byteOffset']+v['byteLength']], {q: v[q] for q in ('target',) if q in v}, {q: x for q, x in a.items() if q != 'bufferView'})
        return old[i]
    def add(a, typ, comp, target=None, mm=False): return put(a.tobytes(), {}, dict(componentType=comp, count=len(a), type=typ, **(dict(min=np.atleast_1d(a.min(0)).astype(float).tolist(), max=np.atleast_1d(a.max(0)).astype(float).tolist()) if mm else {})))
    for m in g['meshes']:
        for p in m['primitives']: p['attributes'] = {q: keep(i) for q, i in p['attributes'].items()}; p['indices'] = keep(p['indices'])
    for s in g['skins']: s['inverseBindMatrices'] = keep(s['inverseBindMatrices'])
    g['animations'] = [a for a in g['animations'] if a['name'] not in clips]
    for a in g['animations']:
        for s in a['samplers']: s['input'], s['output'] = keep(s['input']), keep(s['output'])
    g['animations'] += [r.clip(name, r.anims[name], add) for name in clips]
    while len(buf) % 4: buf.append(0)
    g.update(buffers=[dict(byteLength=len(buf))], bufferViews=views, accessors=acc); js = json.dumps(g, separators=(',', ':')).encode(); js += b' '*(-len(js) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(js)+len(buf))+struct.pack('<II', len(js), 0x4E4F534A)+js+struct.pack('<II', len(buf), 0x004E4942)+bytes(buf)); print(path, len(g['animations']), 'animations', (28+len(js)+len(buf))//1024, 'KB')
if __name__ == '__main__':
    for n in sys.argv[1:] or FIGHTERS:
        path = f'{ROOT}/fighters/roster/{n}/{n}.glb'; g, data = read(path); r = rig(n, g, data); moods.add(r); write(path, g, data, list(moods.of(r)), r)
