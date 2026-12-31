"""Writes a fighter's folder in fighters/roster/ from its moves, stats and baked model.   python export.py gorilla tiger"""
import sys, os, shutil, pickle, importlib, numpy as np
ROOT = os.environ.get('GAME', os.path.abspath('../..'))
from cast import FIGHTERS
import visuals
SLOTS = dict(Ground='jab forward_tilt up_tilt down_tilt dash_attack', Smash='forward_smash up_smash down_smash', Aerial='neutral_air forward_air back_air up_air down_air', Special='neutral_special side_special down_special up_special special_throw', Grab='grab dash_grab pummel forward_throw back_throw up_throw down_throw', Supply='refill')
fl = lambda x: f'{x:.4f}'.rstrip('0')+('0' if f'{x:.4f}'.rstrip('0').endswith('.') else '')
def val(v):
    if isinstance(v, bool): return str(v).lower()
    if isinstance(v, tuple): return f'Vector2i({v[0]}, {v[1]})' if all(isinstance(q, int) for q in v) else f'Vector2({v[0]:g}, {v[1]:g})'
    if isinstance(v, float): return fl(v)
    if isinstance(v, list) and isinstance(v[0], str): return f'Array[StringName]([{", ".join(chr(38)+chr(34)+q+chr(34) for q in v)}])'
    if isinstance(v, list): return f'PackedFloat32Array({", ".join(f"{q:g}" for q in v)})'
    if isinstance(v, np.ndarray): return f'Vector3({", ".join(f"{q:g}" for q in v)})'
    return f'"{v}"' if isinstance(v, str) else str(v)
FLOATS = set('damage base_knockback knockback_growth radius motion_steer set_knockback hitlag_multiplier jackpot grown gravity end_strength motion_aim_speed motion_end_speed low boost charge_power charge_speed carry_speed self_damage rage_speed rage_power weak counter_takes counter_power charge_reach drag bounce'.split()); VEC = {'offset','motion_velocity','velocity','motion_aim_default','wind'}
def props(d): return ''.join(f'{k} = {val(float(v) if k in FLOATS else tuple(map(float, v)) if k in VEC else v)}\n' for k, v in d.items())
def moveset(n, moves, power=1.):
    scenes = sorted({p['scene'] for m in moves.values() for p in m.get('projectiles', [])}); hurt = lambda h: {**h, **({'damage': round(h['damage']*power, 1)} if 'damage' in h and not h.get('exact_damage') else {})}
    o = ['[gd_resource type="Resource" script_class="Moveset" format=3]\n\n[ext_resource type="Script" path="res://combat/hitbox_data.gd" id="hitbox"]\n[ext_resource type="Script" path="res://combat/move_data.gd" id="move"]\n[ext_resource type="Script" path="res://fighters/moveset.gd" id="moveset"]\n'+('[ext_resource type="Script" path="res://combat/move_part.gd" id="part"]\n' if any('parts' in m for m in moves.values()) else '')+('[ext_resource type="Script" path="res://combat/move_motion.gd" id="motion"]\n' if any('motions' in m for m in moves.values()) else '')+('[ext_resource type="Script" path="res://combat/projectile_data.gd" id="projectile"]\n' if scenes else '')+''.join(f'[ext_resource type="PackedScene" path="res://fighters/roster/{n}/{s}.tscn" id="{s}"]\n' for s in scenes)]
    for slot, m in moves.items():
        m = dict(m); ids = []
        for i, h in enumerate(m.pop('hitboxes')): ids.append(f'{slot}_{i}'); o.append(f'\n[sub_resource type="Resource" id="{ids[-1]}"]\nscript = ExtResource("hitbox")\n'+props({**({'id': i} if i else {}), **hurt(h)}))
        shots = []
        for i, p in enumerate(m.pop('projectiles', [])):
            p = dict(p); s = f'{slot}_shot_{i}'; shots.append(s); o.append(f'\n[sub_resource type="Resource" id="{s}_hit"]\nscript = ExtResource("hitbox")\n'+props(hurt(p.pop('hit')))); sc = p.pop('scene'); o.append(f'\n[sub_resource type="Resource" id="{s}"]\nscript = ExtResource("projectile")\n'+props(p)+f'hit = SubResource("{s}_hit")\nscene = ExtResource("{sc}")\n')
        parts = [f'{slot}_part_{i}' for i in range(len(m.get('parts', [])))]
        for i, q in zip(parts, m.pop('parts', [])): o.append(f'\n[sub_resource type="Resource" id="{i}"]\nscript = ExtResource("part")\n'+props(q))
        extra = [f'{slot}_motion_{i}' for i in range(len(m.get('motions', [])))]
        for i, q in zip(extra, m.pop('motions', [])): o.append(f'\n[sub_resource type="Resource" id="{i}"]\nscript = ExtResource("motion")\n'+props(q))
        o.append(f'\n[sub_resource type="Resource" id="{slot}"]\nscript = ExtResource("move")\n'+props({k: m.pop(k) for k in ('display_name','total_frames')})+'hitboxes = Array[ExtResource("hitbox")](['+', '.join(f'SubResource("{i}")' for i in ids)+'])\n'+('projectiles = Array[ExtResource("projectile")](['+', '.join(f'SubResource("{s}")' for s in shots)+'])\n' if shots else '')+('parts = Array[ExtResource("part")](['+', '.join(f'SubResource("{s}")' for s in parts)+'])\n' if parts else '')+('more_motions = Array[ExtResource("motion")](['+', '.join(f'SubResource("{s}")' for s in extra)+'])\n' if extra else '')+props(m))
    return ''.join(o)+'\n[resource]\nscript = ExtResource("moveset")\n'+''.join(f'{s} = SubResource("{s}")\n' for g in SLOTS.values() for s in g.split() if s in moves)
IMPORT = '''[remap]

importer="scene"
type="PackedScene"

[params]

meshes/ensure_tangents=true
meshes/generate_lods=false
meshes/create_shadow_meshes=true
skins/use_named_skins=true
animation/import=true
animation/fps=60
animation/trimming=false
animation/remove_immutable_tracks=false
'''
TEXTURE = '''[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=1
compress/lossy_quality=0.9
mipmaps/generate=true
detect_3d/compress_to=0
'''
STATIC = IMPORT.replace('meshes/create_shadow_meshes=true', 'meshes/create_shadow_meshes=false').replace('animation/import=true', 'animation/import=false')
VINE = 'res://fighters/effects/vine.tres'; PAINT = 'res://fighters/effects/painted_prop.tres'; gd = lambda v: f'Color({", ".join(f"{c:g}" for c in v)})' if len(v) == 4 else f'Color({", ".join(f"{c:g}" for c in v)}, 1)'
def scene(ext, sub, nodes): return '[gd_scene format=3]\n\n'+''.join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for i, (t, p) in ext.items())+''.join(sub)+''.join('\n'+q for q in nodes)
LIDS = dict(gnocci=(.17,.16,.19), sammy=(.68,.62,.57)) # where white and black fur meet at the eye, an average would be grey; Sammy's open mouth is so close that it would colour them red
def face(n):
    """Where the eyes sit on the head bone in meters, and the colours of the fur around each (from above, turning to its side), for FighterEyes."""
    m = pickle.load(open(f'mesh/{n}.pkl', 'rb')); r = pickle.load(open(f'mesh/{n}_rig.pkl', 'rb')); V, C = np.asarray(m['V']), np.asarray(m['C'])[:, :3]; out = []; fur = []
    for e in m['eyes']:
        c = np.array(e['c']); look = np.array(e['look'], float); look /= np.linalg.norm(look); up = np.array([0,1.,0])-look*look[1]; up /= np.linalg.norm(up); side = np.cross(up, look); out += [*((c-np.array(r['J'][e['bone']]))*r['k']), e['r']*r['k'], *e['look']]
        for a in np.arange(8)*np.pi/4: near = C[np.argsort(np.linalg.norm(V-c-e['r']*(1.8*(np.cos(a)*up+np.sin(a)*side)+.3*look), axis=1))[:40]]; fur.append(np.median(near, 0))
    if n in LIDS: fur = [LIDS[n]]*len(fur)
    return f'eyes = PackedFloat32Array({", ".join(f"{v:.4g}" for v in out)})\nlids = PackedColorArray({", ".join(f"{v:.3g}" for c in fur for v in (*c, 1))})\n'
def model(n, f, w):
    """The fighter's scene: its rigged body, then a node for everything visuals.py lists. Writes the scenes of its projectiles and copies the props, too."""
    P = f'res://fighters/roster/{n}/'; D = f'{ROOT}/fighters/roster/{n}'; vis, shots = visuals.of(n)
    def prop(g):
        shutil.copy(f'glb/props/{g}.glb', D); os.path.exists(f'{D}/{g}.glb.import') or w(f'{g}.glb.import', STATIC); return ('PackedScene', f'{P}{g}.glb')
    for s in shots:
        s = dict(s); name = s.pop('name'); g = s.pop('glb', None); shade, quad, pars = s.pop('shader', None), s.pop('quad', None), s.pop('set', {}); more = ''.join(f'{k} = {f"Vector3{v}" if k == "tumble" else gd(v) if k == "drop_color" else val(v)}\n' for k, v in s.items())
        if shade: w(f'{name}.tscn', scene(dict(script=('Script','res://combat/projectile_model.gd'), paint=('Shader',f'res://fighters/effects/{shade}.gdshader')), [f'\n[sub_resource type="ShaderMaterial" id="paint"]\nshader = ExtResource("paint")\n'+''.join(f'shader_parameter/{k} = {gd(q) if isinstance(q, tuple) else q}\n' for k, q in pars.items()), f'\n[sub_resource type="QuadMesh" id="quad"]\nsize = Vector2({quad[0]}, {quad[1]})\n'], [f'[node name="{name.title()}" type="Node3D"]\nscript = ExtResource("script")\n'+more, '[node name="Model" type="MeshInstance3D" parent="."]\nmesh = SubResource("quad")\nmaterial_override = SubResource("paint")\n'])); continue
        w(f'{name}.tscn', scene(dict(script=('Script','res://combat/projectile_model.gd'), model=prop(g), paint=('Material',PAINT)), [], [f'[node name="{name.title()}" type="Node3D"]\nscript = ExtResource("script")\nmaterial = ExtResource("paint")\n'+more, f'[node name="Model" parent="." instance=ExtResource("model")]\n']))
    ext = dict(script=('Script','res://fighters/keyframed_fighter_model.gd'), model=('PackedScene',f'{P}{n}.glb'), material=('Material',f'{P}{n}_material.tres')); sub = []; extra = ''.join(f'{k} = {v}\n' for k, v in f.get('model', {}).items())+face(n)
    nodes = [f'[node name="{n.title()}Model" type="Node3D"]\nscript = ExtResource("script")\nmaterial = ExtResource("material")\n'+extra, '[node name="Pivot" type="Node3D" parent="."]\nunique_name_in_owner = true\n', f'[node name="{n}" parent="Pivot" instance=ExtResource("model")]\n']
    if vis: ext['visual'] = ('Script','res://fighters/move_visual.gd')
    if any('vine' in v for v in vis): ext['vine_visual'] = ('Script','res://fighters/vine_visual.gd')
    for v in vis:
        a, b = v['frames']; rows = [v['at'](i) for i in range(a, b+1)]; rows = rows[:1] if len(set(rows)) == 1 else rows; name = v['name']; o = f'[node name="{name}" type="Node3D" parent="."]\nscript = ExtResource("{"vine_visual" if "vine" in v else "visual"}")\nslot = &"{v["slot"]}"\nfirst_frame = {a}\nlast_frame = {b}\npath = PackedFloat32Array('+', '.join(f'{x:.3g}' if abs(x) < 10 else f'{x:.1f}' for r in rows for x in r).replace('-0.0,','0,')+')\n'
        o += ''.join(f'{k} = {val(v[k])}\n' for k in ('stays','turns','on_body','aims','replaces_body') if k in v); child = ''
        def paint(key, d): ext[d] = ('Shader', f'res://fighters/effects/{d}.gdshader'); sub.append(f'\n[sub_resource type="ShaderMaterial" id="{name}"]\nshader = ExtResource("{d}")\n'+''.join(f'shader_parameter/{k} = {gd(q) if isinstance(q, tuple) else q}\n' for k, q in v.get('set', {}).items())); return f'{key} = SubResource("{name}")\n'
        if 'screen' in v: o += paint('screen_material', v['screen'])
        if 'glb' in v: ext[v['glb']] = prop(v['glb']); p, res = ('vine_paint', VINE) if 'vine' in v else ('paint', PAINT); ext[p] = ('Material', res); o += f'material = ExtResource("{p}")\n'+props(v.get('vine', {})); child = f'[node name="{v["glb"]}" parent="{name}" instance=ExtResource("{v["glb"]}")]\n'
        if 'model' in v:
            m = v['model']; body(m, D, w, P, f); ext[m] = ('PackedScene', f'{P}{m}.glb'); ext[m+'_paint'] = ('Material', f'{P}{m}_material.tres'); o += f'material = ExtResource("{m}_paint")\n'; child = f'[node name="{m}" parent="{name}" instance=ExtResource("{m}")]\n'
        if 'shader' in v:
            q = v['quad']; mat = paint('material_override', v['shader']); sub.append(f'\n[sub_resource type="QuadMesh" id="{name}Quad"]\nsize = Vector2({q[0]}, {q[1]})\n'+(f'center_offset = Vector3({q[0]/2:g}, 0, 0)\n' if v.get('left') else '')); child = f'[node name="Quad" type="MeshInstance3D" parent="{name}"]\nmesh = SubResource("{name}Quad")\n'+mat
        nodes += [o]+([child] if child else [])
    return scene(ext, sub, nodes)
def body(n, d, w, P, f):
    """A baked body: mesh with its clips, textures and material."""
    for e in ('.glb','_albedo.png','_normal.png'): shutil.copy(f'glb/{n}/{n}{e}', d)
    for e in ('_albedo.png','_normal.png'):
        if not os.path.exists(f'{d}/{n}{e}.import'): w(f'{n}{e}.import', TEXTURE)
    if not os.path.exists(f'{d}/{n}.glb.import'): w(f'{n}.glb.import', IMPORT)
    rim = f.get('rim', (.35,.4)); w(f'{n}_material.tres', f'[gd_resource type="StandardMaterial3D" format=3]\n\n[ext_resource type="Texture2D" path="{P}{n}_albedo.png" id="albedo"]\n[ext_resource type="Texture2D" path="{P}{n}_normal.png" id="normal"]\n\n[resource]\ndiffuse_mode = 2\nalbedo_texture = ExtResource("albedo")\nmetallic_specular = 0.25\nroughness = 0.85\nnormal_enabled = true\nnormal_texture = ExtResource("normal")\nrim_enabled = true\nrim = {rim[0]:g}\nrim_tint = {rim[1]:g}\n')
def data(n, f, w):
    """The fighter's own file. Its pictures come from tools/concept_art/portraits.py."""
    P = f'res://fighters/roster/{n}/{n}'
    w(f'{n}.tres', f'[gd_resource type="Resource" script_class="FighterData" format=3]\n\n[ext_resource type="PackedScene" path="{P}_model.tscn" id="model"]\n[ext_resource type="Resource" path="{P}_moveset.tres" id="moveset"]\n[ext_resource type="Script" path="res://fighters/fighter_data.gd" id="data"]\n[ext_resource type="Script" path="res://fighters/fighter_stats.gd" id="stats"]\n[ext_resource type="Resource" path="res://ai/profiles/{f["cpu"]}.tres" id="cpu_profile"]\n[ext_resource type="Texture2D" path="{P}_head.webp" id="head"]\n[ext_resource type="Texture2D" path="{P}_hero.webp" id="hero"]\n\n[sub_resource type="Resource" id="fighter_stats"]\nscript = ExtResource("stats")\n'+props(f['stats']).replace('Vector2(','Vector2i(')+f'\n[resource]\nscript = ExtResource("data")\ndisplay_name = "{f["name"]}"\nspecies = "{f["species"]}"\ndescription = "{f["about"]}"\nlatin_name = "{f["latin"]}"\nhome = "{f["home"]}"\nwild_note = "{f["wild"]}"\ncolor = Color({", ".join(f"{c:g}" for c in f["color"])}, 1)\nwin_line = "{f["win"]}"\ntrinket = &"{f["trinket"]}"\n{f"show_off_move = &{chr(34)}{f['show_off']}{chr(34)}" + chr(10) if "show_off" in f else ""}head = ExtResource("head")\nhero = ExtResource("hero")\n{"" if f.get("mirrors", True) else "hero_mirrors = false"+chr(10)}model_scene = ExtResource("model")\nstats = SubResource("fighter_stats")\nmoveset = ExtResource("moveset")\ncpu_profile = ExtResource("cpu_profile")\n')
if __name__ == '__main__' and sys.argv[1] == 'data':
    for n in sys.argv[2:] or FIGHTERS: data(n, FIGHTERS[n], lambda name, t: open(f'{ROOT}/fighters/roster/{n}/{name}', 'w').write(t))
    sys.exit()
for n in sys.argv[1:] if __name__ == '__main__' else []:
    f = FIGHTERS[n]; d = f'{ROOT}/fighters/roster/{n}'; os.makedirs(d, exist_ok=True); w = lambda name, t: open(f'{d}/{name}', 'w').write(t); P = f'res://fighters/roster/{n}/{n}'
    body(n, d, w, f'res://fighters/roster/{n}/', f)
    w(f'{n}_moveset.tres', moveset(n, importlib.import_module(n+'_moves').moves(), f.get('power', 1.)))
    w(f'{n}_model.tscn', model(n, f, w))
    data(n, f, w)
    print('wrote', d)
