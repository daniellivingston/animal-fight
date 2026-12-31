"""Builds the stages (all but the Amazon) from their concept scenes: meshes with the light and haze painted in, baked textures for what
is fought on, the painted sky, and the Godot scene. Run: python stage_build.py <name> ... [scene]  ("scene": .tscn only)"""
import os, sys, json, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import bake as B, glbout, scenes, export
from stage_amazon import merge, rgba, tri, ndown, place
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = export.ROOT
hexc = lambda h: np.array([int(h[i:i+2], 16) for i in (1,3,5)])/255; L = lambda h: hexc(h)**2.2; srgb = lambda c: np.clip(c, 0, 1)**(1/2.2); unit = lambda v: np.array(v, float)/np.linalg.norm(v)

class Light:
    """The concept's lights, as vertex paint: sky, sun, backlight, then the haze (thicker further down)."""
    def __init__(s, cap, gain=1.):
        l = cap['lights']; s.sun = unit(l[0][1]); s.suncol = np.array(l[0][5 if len(l[0]) > 6 else 4])*l[0][3]/3.; s.back = unit(l[1][1]); s.backcol = np.array(l[1][4])*l[1][3]/1800; s.amb = np.array(cap['ambient'][0])*cap['ambient'][1]; s.gain = gain
    def __call__(s, p, n, c, haze=None, wrap=.35):
        d = np.clip((n @ s.sun+wrap)/(1+wrap), 0, 1)[:, None]; b = np.clip(n @ s.back, 0, 1)[:, None]; c = c*(s.amb*(.55+.75*(.5+.5*n[:, 1:2]))+s.suncol*d*1.05+s.backcol*b*.5)*s.gain
        if haze: q = (haze['low']+(haze['f']-haze['low'])*np.clip((p[:, 1]-haze['y0'])/(haze['y1']-haze['y0']), 0, 1))[:, None]; c = np.clip(c, 0, 1)*(1-q)+np.array(haze['col'])**2.2*q
        return srgb(c)
def load(n): d = np.load(f'mesh/{n}.npz'); return d['V'], d['N'], d['F'], d['C']
def lowres(n, tris):
    f = f'mesh/{n}_low{tris}.npz'
    if not os.path.exists(f):
        d = np.load(f'mesh/{n}.npz'); m = B.low(f'mesh/{n}.npz', f'mesh/{n}_low.npz', tris); V, F = m['P0'], m['I0']; fn = np.cross(V[F[:,1]]-V[F[:,0]], V[F[:,2]]-V[F[:,0]]); N = np.zeros_like(V); [np.add.at(N, F[:, i], fn) for i in range(3)]; _, i = B.cKDTree(d['V']).query(V, k=6, workers=-1); np.savez(f, V=V, N=B.nz(N), F=F, C=d['C'][i].mean(1))
    d = np.load(f); return d['V'], d['N'], d['F'], d['C']
def facets(m):
    """Every triangle with its own flat normal: cut rock and ice."""
    V, N, F, C = m; P = V[F]; n = B.nz(np.cross(P[:, 1]-P[:, 0], P[:, 2]-P[:, 0])); return P.reshape(-1, 3), np.repeat(n, 3, 0), np.arange(len(F)*3).reshape(-1, 3), np.repeat(C[F].mean(1), 3, 0)
def thin(m, keep, grow, seed=0):
    """Fewer, larger leaves for far away (every leaf is one quad)."""
    V, N, F, C = m; g = np.random.default_rng(seed); q = g.permutation(len(F))[:int(len(F)*keep)]; P = V[F[q]]; P = P.mean(1, keepdims=True)+(P-P.mean(1, keepdims=True))*grow; return P.reshape(-1, 3), N[F[q]].reshape(-1, 3), np.arange(len(q)*4).reshape(-1, 4), C[F[q]].reshape(-1, 3)
def texture(n, tris, S, out):
    """The hero sculpt as a game mesh with its paint and relief baked into textures."""
    f = f'mesh/{n}_tex{tris}_{S}.npz'; nn = n.replace('g_', '').split('_', 1)[1]
    if not os.path.exists(f) or not os.path.exists(f'{out}/{nn}_albedo.png'):
        d = np.load(f'mesh/{n}.npz'); m = B.low(f'mesh/{n}.npz', f'mesh/{n}_low.npz', tris); m['T'] = B.tangents(m); im, nm, ok = B.bake(m, d, S); B.png(srgb(im*1.12), f'{out}/{nn}_albedo.png'); B.png(ndown(nm)*.5+.5 if S > 1024 else nm*.5+.5, f'{out}/{nn}_normal.png'); np.savez(f, **{k: m[k] for k in 'PNUTF'})
    return dict(np.load(f)), nn
def specks(name, n, lo, hi, a, b, seed=1):
    g = np.random.default_rng(seed); P = np.repeat(g.uniform(lo, hi, (n, 3)), 4, 0); return dict(name=name, P=P, N=np.tile([0,0,1.], (n*4, 1)), U=np.tile([[0,0],[1,0],[1,1],[0,1.]], (n, 1)), C=np.c_[np.repeat(g.uniform(a, b, n)*10, 4), np.repeat(g.uniform(0, 1, (n, 3)), 4, 0)], F=np.array([(i*4,i*4+1,i*4+2) for i in range(n)]+[(i*4,i*4+2,i*4+3) for i in range(n)]))
base = lambda i: os.path.basename(i['file'])[:-4]

class Scene:
    """Just enough of the .tscn format."""
    def __init__(s): s.ext, s.sub, s.nodes, s.ids = [], [], [], {}
    def res(s, path, kind):
        if path not in s.ids: s.ids[path] = f'r{len(s.ids)+1}'; s.ext.append(f'[ext_resource type="{kind}" path="res://{path}" id="{s.ids[path]}"]')
        return f'ExtResource("{s.ids[path]}")'
    def make(s, kind, name, **p): s.sub.append(f'[sub_resource type="{kind}" id="{name}"]\n'+''.join(f'{k.replace("__", "/")} = {v}\n' for k, v in p.items())); return f'SubResource("{name}")'
    def node(s, name, kind=None, parent='.', paths=(), instance=None, **p):
        h = f'[node name="{name}"'+(f' type="{kind}"' if kind else '')+(f' parent="{parent}"' if parent else '')+(f' node_paths=PackedStringArray({", ".join(json.dumps(q) for q in paths)})' if paths else '')+(f' instance={instance}' if instance else '')+']'
        s.nodes.append(h+'\n'+''.join(f'{k} = {v}\n' for k, v in p.items()))
    def write(s, path, tail=''): open(path, 'w').write('[gd_scene format=3]\n\n'+'\n'.join(s.ext)+'\n\n'+'\n'.join(s.sub)+'\n'+'\n'.join(s.nodes)+tail)
num = lambda x: f'{float(x):.4g}'
vec = lambda *a: f'Vector{len(a)}({", ".join(num(q) for q in a)})'
col = lambda c, a=1: f'Color({", ".join(num(q) for q in (hexc(c) if isinstance(c, str) else c))}, {a})'
path = lambda q: f'NodePath("{q}")'
def rgbv(c): c = hexc(c) if isinstance(c, str) else c; return f'Color({num(c[0])}, {num(c[1])}, {num(c[2])}, 1)'

def build(name, S):
    """Meshes and textures into glb/<name>/."""
    out = f'glb/{name}'; os.makedirs(out, exist_ok=True); cap = scenes.capture(name); light = Light(cap, S.get('gain', 1.)); nodes, groups = [], {}
    for k, i in enumerate([*cap['items'], *S.get('extra', ())]):
        n = S.get('swap', {}).get(base(i), base(i)); at, k_, yaw, haze = i['pos'], i['scale'], i['yaw'], i.get('haze')
        if n in S.get('skip', ()): continue
        if n in S['hero'] and not haze:
            tris, size = S['hero'][n]; m, nn = texture(n, tris, size, out); P, N = place(m['P'], m['N'], at, k_, yaw); T = m['T'].copy(); T[:, :3] = place(T[:, :3], T[:, :3], (0,0,0), 1, yaw)[1]
            same = sum(q['name'].split('__')[0] == nn for q in nodes); nodes.append(dict(name=nn if not same else f'{nn}__{same+1}', P=P, N=N, U=m['U'], T=T, F=m['F'])); continue
        group, tris, loose = S['far'].get(n, ('back', None, 0)); V, N, F, C = load(n) if tris is None or isinstance(tris, tuple) else lowres(n, tris)
        if isinstance(tris, tuple) and haze: V, N, F, C = thin((V, N, F, C), *tris)
        if haze and n in S.get('mist', {}): w = S['mist'][n]; haze = {**haze, 'f': haze['f']+(1-haze['f'])*w, 'low': haze['low']+(1-haze['low'])*w}
        if n in S.get('cut', ()): V, N, F, C = facets((V, N, F, C))
        C = C*S.get('boost', {}).get(n, 1.); P, NN = place(V, N, at, k_, yaw); a = 1-loose*(np.clip((V[:, 1]-V[:, 1].min())/(np.ptp(V[:, 1])+1e-6), 0, 1) if group == 'grass' else 1.); c = srgb(np.clip(C*i.get('glow', 1), 0, 1)) if i.get('mat') == 'glow' else light(P, NN, C, haze, .6 if group in ('leaves','grass') else .35)
        groups.setdefault(group, []).append((P, NN, rgba(c, a), tri(F)))
    nodes += [merge(g, p) for g, p in groups.items()]; nodes += [f(light) for f in S.get('more', ())]
    glbout.write(f'{out}/{name}.glb', nodes, None); W = 960; st = scenes.picture(name, (W, W*9//16)); Image.fromarray((np.clip(st, 0, 1)*255+.5).astype(np.uint8)).save(f'{out}/sky.png', optimize=True)
    for f in S.get('files', ()): f(out)
    print(name, sum(len(q['F']) for q in nodes), 'tris', {q['name']: len(q['F']) for q in nodes}); json.dump([q['name'] for q in nodes], open(f'{out}/nodes.json', 'w'))
def ship(name):
    dst = f'{ROOT}/stages/{name}/art'; os.makedirs(dst, exist_ok=True)
    for f in os.listdir(f'glb/{name}'):
        if f.endswith('.json'): continue
        src, to = f'glb/{name}/{f}', f'{dst}/{f}'; open(to, 'wb').write(open(src, 'rb').read())
        if not os.path.exists(to+'.import'): open(to+'.import', 'w').write(export.TEXTURE if f.endswith('.png') else export.STATIC)

SH = 'stages/shared/'
def paint(sc, name, shader, **p): return sc.make('ShaderMaterial', name, shader=sc.res(shader if '/' in shader else SH+shader+'.gdshader', 'Shader'), **{'shader_parameter__'+k: v for k, v in p.items()})
def direction(v): d = -unit(v); return vec(np.arcsin(d[1]), np.arctan2(-d[0], -d[2]), 0)
def spray(sc, name, at, count, parent='Hazard', soft=1., **p):
    q = dict(life=1., box=vec(1,.1,.6), throw=vec(0,4,0), spread=vec(1.5,1.5,.5), gravity=9., size=.25, growth=1., color_a=rgbv('#ffffff'), color_b=rgbv('#cccccc'), opacity=1.); q.update(p)
    sc.node(name, 'MeshInstance3D', parent, position=vec(*at), material_override=paint(sc, 'Spray_'+name, 'spray', softness=soft, **q), script=sc.res(SH+'spray.gd', 'Script'), count=count)
def sheet(sc, name, at, size, material, parent='.', **p): sc.node(name, 'MeshInstance3D', parent, position=vec(*at), material_override=material, cast_shadow=0, mesh=sc.make('QuadMesh', 'Quad_'+name, size=vec(*size), **p))
def scene(name, S):
    G = S['play']; sc = Scene(); stage = sc.res('stages/stage.gd', 'Script'); soft = sc.res('stages/soft_platform.gd', 'Script'); piece = sc.res('stages/stage_piece.gd', 'Script'); ledge = sc.res('stages/stage_ledge.gd', 'Script'); art = f'stages/{name}/art/'; cap = scenes.capture(name); l = cap['lights']
    names = json.load(open(f'glb/{name}/nodes.json')); mesh_nodes = {}
    bx, by, bt = G['blast']; cx, cy, ct = G['camera']; title = name.capitalize()
    patches = ', '.join(f'Rect2({", ".join(map(num, rect))})' for rect in G.get('grip_patches', ()))
    sc.node(title, 'Node3D', None, paths=('spawn_points','respawn_marker'), script=stage, blast_zone=f'Rect2({num(-bx)}, {num(by)}, {num(2*bx)}, {num(bt-by)})', camera_bounds=f'Rect2({num(-cx)}, {num(cy)}, {num(2*cx)}, {num(ct-cy)})', spawn_points='[NodePath("Spawns/P1"), NodePath("Spawns/P2")]', respawn_marker=path('Respawn'), **(dict(grip=G['grip']) if 'grip' in G else {}), **(dict(grip_patches=f'Array[Rect2]([{patches}])') if patches else {}), **(dict(water_level=G['water']) if 'water' in G else {}))
    sky = sc.make('Sky', 'Sky_1', sky_material=paint(sc, 'Material_sky', 'painted_sky', picture=sc.res(art+'sky.png', 'Texture2D'), across=50., bottom=-20., top=10., **S.get('sky', {})), radiance_size=0)
    sc.node('WorldEnvironment', 'WorldEnvironment', environment=sc.make('Environment', 'Environment_1', background_mode=2, sky=sky, ambient_light_source=2, ambient_light_color=col(S['ambient'][0]), ambient_light_energy=S['ambient'][1], reflected_light_source=1))
    sc.node('Sun', 'DirectionalLight3D', rotation=direction(l[0][1]), light_color=col(np.sqrt(np.clip(np.array(l[0][5 if len(l[0]) > 6 else 4]), 0, 1))), light_energy=S['sun'], shadow_enabled='true', directional_shadow_mode=0, directional_shadow_max_distance=45.)
    sc.node('Backlight', 'DirectionalLight3D', rotation=direction(l[1][1]), light_color=col(np.sqrt(np.clip(np.array(l[1][4]), 0, 1))), light_energy=S['rim'], light_cull_mask=1)
    sc.node('Ground', 'StaticBody3D')
    for i, b in enumerate(G['solid']): sc.node(f'Box{i+1}', 'CollisionShape3D', 'Ground', position=vec((b[0]+b[1])/2, (b[2]+b[3])/2, 0), shape=sc.make('BoxShape3D', f'Solid_{i+1}', size=vec(b[1]-b[0], b[3]-b[2], 6)))
    for i, (x, y, side) in enumerate(G['ledges']): sc.node(f'Ledge{i+1}', 'Marker3D', 'Ground', position=vec(x, y, 0), script=ledge, side=side)
    for n, kind, x, y, w, h, mesh in G['pieces']:
        sc.node(n, 'StaticBody3D', position=vec(x, y-h/2, 0), paths=('visual',) if mesh else (), script=piece if kind == 'solid' else soft, **(dict(visual=path(f'../Set/{mesh}')) if mesh else {})); sc.node('Shape', 'CollisionShape3D', n, shape=sc.make('BoxShape3D', 'Box_'+n, size=vec(w, h, 3 if kind == 'soft' else 6)))
    sc.node('Spawns', 'Node3D'); [sc.node(f'P{i+1}', 'Marker3D', 'Spawns', position=vec(x, y, 0)) for i, (x, y) in enumerate(G['spawns'])]; sc.node('Respawn', 'Marker3D', position=vec(0, G.get('respawn', 7), 0))
    sc.node('Set', instance=sc.res(f'{art}{name}.glb', 'PackedScene')); lit = {}
    looks = dict(back=dict(sway=0.), leaves=dict(sway=.3), grass=dict(sway=.8, speed=1.4), clouds=dict(sway=.5, speed=.25), flags=dict(sway=.25, speed=2.6)); looks.update(S.get('looks', {}))
    for n in names:
        b = n.split('__')[0]
        props = dict(visible='false') if n in S.get('hide', ()) else {}
        if n in S.get('mesh_offsets', {}): props['position'] = vec(*S['mesh_offsets'][n])
        if os.path.exists(f'glb/{name}/{b}_albedo.png'):
            if b not in lit: lit[b] = sc.make('StandardMaterial3D', 'Material_'+b, albedo_color=col(S.get('tint', [.9,.9,.9])), albedo_texture=sc.res(f'{art}{b}_albedo.png', 'Texture2D'), metallic_specular=S.get('shine', .2), roughness=S.get('rough', .95), normal_enabled='true', normal_texture=sc.res(f'{art}{b}_normal.png', 'Texture2D'))
            sc.node(n, None, 'Set', layers=2, material_override=lit[b], **props)
        else:
            q = dict(looks.get(n, {})); shader = q.pop('shader', 'foliage'); sc.node(n, None, 'Set', material_override=paint(sc, 'Material_'+n, shader, **q), cast_shadow=0, **props)
    S['hazard'](sc)
    sc.node('Ambience', instance=sc.res(f'stages/{name}/ambience/ambience.tscn', 'PackedScene'))
    sc.write(f'{ROOT}/stages/{name}/{name}.tscn', '\n[editable path="Set"]\n')
    open(f'{ROOT}/stages/{name}/{name}.tres', 'w').write(f'''[gd_resource type="Resource" script_class="StageData" format=3]

[ext_resource type="Script" path="res://stages/stage_data.gd" id="script"]
[ext_resource type="Texture2D" path="res://stages/{name}/{name}_picture.webp" id="picture"]

[resource]
script = ExtResource("script")
display_name = "{S["title"]}"
scene_path = "res://stages/{name}/{name}.tscn"
hazard_name = "{S["danger"]}"
picture = ExtResource("picture")
glimpse = {S["glimpse"]}
''')
if __name__ == '__main__':
    from stage_specs import SPECS
    only = 'scene' in sys.argv
    for n in sys.argv[1:]:
        if n == 'scene': continue
        if not only: build(n, SPECS[n]); ship(n)
        scene(n, SPECS[n])
