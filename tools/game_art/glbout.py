"""A small GLB writer for static and skinned meshes. mesh: dict(name, P, N, F, [T, U, C (rgba 0-1), J, W], [at=[(name, pos, yaw)]])"""
import json, struct, numpy as np
def write(path, meshes, skel=None):
    buf = bytearray(); views, acc, nodes, ms, skins = [], [], [], [], []
    def add(a, typ, comp, target=None, mm=False, norm=False):
        while len(buf) % 4: buf.append(0)
        b = np.ascontiguousarray(a).tobytes(); views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(b), **({'target': target} if target else {}))); buf.extend(b); e = dict(bufferView=len(views)-1, componentType=comp, count=len(a), type=typ, **({'normalized': True} if norm else {}))
        if mm: e.update(min=a.min(0).astype(float).tolist(), max=a.max(0).astype(float).tolist())
        acc.append(e); return len(acc)-1
    f4 = lambda a: np.asarray(a, np.float32); top = []
    if skel:                                                                     # skel: [(name, position)], a chain
        for i, (n, p) in enumerate(skel): q = np.array(p, float)-(np.array(skel[i-1][1], float) if i else 0); nodes.append(dict(name=n, translation=q.tolist(), **({'children': [i+1]} if i+1 < len(skel) else {})))
        ibm = np.tile(np.eye(4, dtype=np.float32), (len(skel), 1, 1)); ibm[:, 3, :3] = -f4([p for _, p in skel]); skins.append(dict(joints=list(range(len(skel))), skeleton=0, inverseBindMatrices=add(ibm, 'MAT4', 5126))); top.append(0)
    for m in meshes:
        at = dict(POSITION=add(f4(m['P']), 'VEC3', 5126, 34962, True), NORMAL=add(f4(m['N']), 'VEC3', 5126, 34962)); F = np.asarray(m['F']).reshape(-1)
        for k, s, t in (('T','TANGENT','VEC4'), ('U','TEXCOORD_0','VEC2')):
            if k in m: at[s] = add(f4(m[k]), t, 5126, 34962)
        if 'C' in m: at['COLOR_0'] = add((np.clip(m['C'], 0, 1)*255+.5).astype(np.uint8), 'VEC4', 5121, 34962, norm=True)
        if 'J' in m: at['JOINTS_0'] = add(np.asarray(m['J'], np.uint8), 'VEC4', 5121, 34962); at['WEIGHTS_0'] = add(f4(m['W']), 'VEC4', 5126, 34962)
        ix = add(F.astype(np.uint32), 'SCALAR', 5125, 34963) if len(m['P']) > 65535 else add(F.astype(np.uint16), 'SCALAR', 5123, 34963); ms.append(dict(name=m['name'], primitives=[dict(attributes=at, indices=ix, material=0)]))
        for n, p, yaw in m.get('at', [(m['name'], (0,0,0), 0)]): top.append(len(nodes)); nodes.append(dict(name=n, mesh=len(ms)-1, **({'skin': 0} if 'J' in m else dict(translation=list(map(float, p)), rotation=[0, float(np.sin(np.radians(yaw)/2)), 0, float(np.cos(np.radians(yaw)/2))]))))
    while len(buf) % 4: buf.append(0)
    g = dict(asset=dict(version='2.0', generator='animal-fight tools/fighters'), scene=0, scenes=[dict(nodes=top)], nodes=nodes, meshes=ms, materials=[dict(name='paint', pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=1))], buffers=[dict(byteLength=len(buf))], bufferViews=views, accessors=acc, **({'skins': skins} if skins else {}))
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' '*(-len(js) % 4); open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(js)+len(buf))+struct.pack('<II', len(js), 0x4E4F534A)+js+struct.pack('<II', len(buf), 0x004E4942)+bytes(buf)); print(path, [(m['name'], len(m['F'])*(1 if np.asarray(m['F']).ndim == 2 else 0)) for m in meshes], len(buf)//1024, 'KB')
