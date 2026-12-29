"""Writes a fighter's folder in fighters/roster/ from its moves, stats and baked model.   python export.py gorilla tiger"""
import sys, os, shutil, importlib
ROOT = os.environ.get('GAME', os.path.abspath('../..')); PROFILE = dict(gorilla='heavy', tiger='rushdown')
FIGHTERS = dict(
    gorilla=dict(name='Silver Lining', color=(.42,.62,.72), about="Gorilla. Grappler: long arms, armfuls of throws and an overhead smash that ends stocks. Heavy, but slow to start and easy to juggle.",
        stats=dict(weight=118., height=19.5, radius=7.5, crouch_height_ratio=.78, walk_speed=1.1, walk_acceleration=.12, initial_dash_speed=1.9, dash_frames=13, run_speed=1.75, run_acceleration=.09, run_turn_frames=17, traction=.11, full_hop_height=34., short_hop_height=16.2, air_jump_height=34., jump_initial_x=.3, jump_max_x=1.4, air_speed=1.1, air_acceleration_additional=.05, air_friction=.01, gravity=.1, fall_speed=1.65, hard_landing_frames=5, shield_radius=13.5, spot_dodge_intangible=(3,18), spot_dodge_frames=27, forward_roll_intangible=(4,16), forward_roll_frames=31, back_roll_intangible=(5,17), back_roll_frames=36, roll_distance=31., air_dodge_intangible=(4,31), air_dodge_frames=49, air_dodge_speed=2.35)),
    tiger=dict(name='Symmetry', color=(.96,.52,.12), about="Tiger. Rushdown: the fastest feet here and quick, low-commitment swipes. Lives in your face. Long and low, so a big target from the side; recovers mostly upward.",
        stats=dict(weight=100., height=14., radius=6.5, body_length=23., crouch_height_ratio=.74, walk_speed=1.35, walk_acceleration=.16, initial_dash_speed=2.2, dash_frames=11, run_speed=2.35, run_acceleration=.12, run_turn_frames=15, traction=.12, full_hop_height=35., short_hop_height=17., air_jump_height=35., air_speed=1.15, air_acceleration_additional=.065, gravity=.11, fall_speed=1.75, shield_radius=13.5, roll_distance=30., air_dodge_frames=50)))
SLOTS = dict(Ground='jab forward_tilt up_tilt down_tilt dash_attack', Smash='forward_smash up_smash down_smash', Aerial='neutral_air forward_air back_air up_air down_air', Special='up_special', Grab='grab dash_grab pummel forward_throw back_throw up_throw down_throw')
fl = lambda x: f'{x:.4f}'.rstrip('0')+('0' if f'{x:.4f}'.rstrip('0').endswith('.') else '')
def val(v):
    if isinstance(v, bool): return str(v).lower()
    if isinstance(v, tuple): return f'Vector2i({v[0]}, {v[1]})' if all(isinstance(q, int) for q in v) else f'Vector2({v[0]:g}, {v[1]:g})'
    if isinstance(v, float): return fl(v)
    return f'"{v}"' if isinstance(v, str) else str(v)
FLOATS = {'damage','base_knockback','knockback_growth','radius','motion_steer','set_knockback','hitlag_multiplier'}; VEC = {'offset','motion_velocity'}
def props(d): return ''.join(f'{k} = {val(float(v) if k in FLOATS else tuple(map(float, v)) if k in VEC else v)}\n' for k, v in d.items())
def moveset(n, moves):
    o = ['[gd_resource type="Resource" script_class="Moveset" format=3]\n\n[ext_resource type="Script" path="res://combat/hitbox_data.gd" id="hitbox"]\n[ext_resource type="Script" path="res://combat/move_data.gd" id="move"]\n[ext_resource type="Script" path="res://fighters/moveset.gd" id="moveset"]\n']
    for slot, m in moves.items():
        m = dict(m); ids = []
        for i, h in enumerate(m.pop('hitboxes')): ids.append(f'{slot}_{i}'); o.append(f'\n[sub_resource type="Resource" id="{ids[-1]}"]\nscript = ExtResource("hitbox")\n'+props({**({'id': i} if i else {}), **h}))
        o.append(f'\n[sub_resource type="Resource" id="{slot}"]\nscript = ExtResource("move")\n'+props({k: m.pop(k) for k in ('display_name','total_frames')})+'hitboxes = Array[ExtResource("hitbox")](['+', '.join(f'SubResource("{i}")' for i in ids)+'])\n'+props(m))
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
for n in sys.argv[1:] if __name__ == '__main__' else []:
    f = FIGHTERS[n]; d = f'{ROOT}/fighters/roster/{n}'; os.makedirs(d, exist_ok=True); w = lambda name, t: open(f'{d}/{name}', 'w').write(t); P = f'res://fighters/roster/{n}/{n}'
    for e in ('.glb','_albedo.png','_normal.png'): shutil.copy(f'glb/{n}/{n}{e}', d)
    for e in ('_albedo.png','_normal.png'):
        if not os.path.exists(f'{d}/{n}{e}.import'): w(f'{n}{e}.import', TEXTURE)
    if not os.path.exists(f'{d}/{n}.glb.import'): w(f'{n}.glb.import', IMPORT)
    w(f'{n}_moveset.tres', moveset(n, importlib.import_module(n+'_moves').moves()))
    w(f'{n}_material.tres', f'[gd_resource type="StandardMaterial3D" format=3]\n\n[ext_resource type="Texture2D" path="{P}_albedo.png" id="albedo"]\n[ext_resource type="Texture2D" path="{P}_normal.png" id="normal"]\n\n[resource]\ndiffuse_mode = 2\nalbedo_texture = ExtResource("albedo")\nmetallic_specular = 0.25\nroughness = 0.85\nnormal_enabled = true\nnormal_texture = ExtResource("normal")\nrim_enabled = true\nrim = 0.35\nrim_tint = 0.4\n')
    w(f'{n}_model.tscn', f'[gd_scene format=3]\n\n[ext_resource type="Script" path="res://fighters/keyframed_fighter_model.gd" id="script"]\n[ext_resource type="PackedScene" path="{P}.glb" id="model"]\n[ext_resource type="Material" path="{P}_material.tres" id="material"]\n\n[node name="{n.title()}Model" type="Node3D"]\nscript = ExtResource("script")\nmaterial = ExtResource("material")\n\n[node name="Pivot" type="Node3D" parent="."]\nunique_name_in_owner = true\n\n[node name="{n}" parent="Pivot" instance=ExtResource("model")]\n')
    w(f'{n}.tres', f'[gd_resource type="Resource" script_class="FighterData" format=3]\n\n[ext_resource type="PackedScene" path="{P}_model.tscn" id="model"]\n[ext_resource type="Resource" path="{P}_moveset.tres" id="moveset"]\n[ext_resource type="Script" path="res://fighters/fighter_data.gd" id="data"]\n[ext_resource type="Script" path="res://fighters/fighter_stats.gd" id="stats"]\n[ext_resource type="Resource" path="res://ai/profiles/{PROFILE[n]}.tres" id="cpu_profile"]\n\n[sub_resource type="Resource" id="fighter_stats"]\nscript = ExtResource("stats")\n'+props(f['stats']).replace('Vector2(','Vector2i(')+f'\n[resource]\nscript = ExtResource("data")\ndisplay_name = "{f["name"]}"\ndescription = "{f["about"]}"\ncolor = Color({", ".join(f"{c:g}" for c in f["color"])}, 1)\nmodel_scene = ExtResource("model")\nstats = SubResource("fighter_stats")\nmoveset = ExtResource("moveset")\ncpu_profile = ExtResource("cpu_profile")\n')
    print('wrote', d)
