"""What is particular about each stage: budgets, colours, where the ground is (metres) and what the hazard shows."""
import numpy as np
from stage_build import *
def item(n, pos, k, yaw=0, **q): return dict(file=f'mesh/{n}.npz', pos=list(pos), scale=k, yaw=yaw, **q)
def water(sc, name, y, near, far, glint='#ffffff', glints=.5, speed=1., reach=60., horizon=None):
    # Let the far color reach the horizon, keeping the front edge at z = 6
    # so a fighter recovering below the surface still shows in cutaway.
    fog = {} if horizon is None else dict(horizon=rgbv(horizon))
    sc.node(name, 'MeshInstance3D', position=vec(0, y, -124), cast_shadow=0, mesh=sc.make('PlaneMesh', 'Plane_'+name, size=vec(480, 260)), material_override=paint(sc, 'Material_'+name, 'water', near_color=rgbv(near), far_color=rgbv(far), glint=rgbv(glint), glints=glints, speed=speed, reach=reach, **fog))
def section(sc, name, at, size, front, back, near, deep, glint, **p):
    """The water under a sheet, cut open: a face to look through at z = front, and the dark behind it at z = back. `at` is the middle of its surface (x, y)."""
    (x, y), (w, h) = at, size
    sheet(sc, name+'Back', (x, y-h/2, back), size, sc.make('StandardMaterial3D', f'Material_{name}Back', shading_mode=0, albedo_color=rgbv(deep)))
    sheet(sc, name+'Front', (x, y-h/2, front), size, paint(sc, f'Material_{name}Front', 'water_section', near_color=rgbv(near), deep_color=rgbv(deep), glint=rgbv(glint), surface=y, **p))
def hazard(sc, script, paths, **p): sc.node('Hazard', 'Node3D', paths=tuple(paths), script=sc.res(script, 'Script'), **{k: (path(v) if isinstance(v, str) else '['+', '.join(path(q) for q in v)+']') for k, v in paths.items()}, **p)
def slab(half, top=0., depth=2.0, under=(.78, 2.0)): return [(-half, half, top-depth, top), (-half*under[0], half*under[0], top-depth-under[1], top-depth)]
pair = lambda x, y=0: [(-x, y, -1), (x, y, 1)]
SPECS = {}
#region Serengeti
SE_ACACIA = (('Branch','soft',3.25,2.85,4.5,.3,None), ('Perch','soft',6.25,5.15,2.0,.3,None))

def herd(light):
    V, N, F, C = lowres('g_se_gnu', 420); g = np.random.default_rng(4); parts, uv = [], []; H = dict(col=hexc('#c8603a').tolist(), f=.42, low=.62, y0=-4, y1=1)
    for i in range(15): x, z, k = -28+i*4+g.uniform(-1,1), -24-g.uniform(0,9), 2.5; P, NN = place(V, N, (x,-3.9,z), k, 0); parts.append((P-[0,-3.9,0], NN, rgba(light(P, NN, C, H)), F)); uv.append(np.tile([x, g.uniform()], (len(P), 1)))
    m = merge('herd', parts); m['U'] = np.vstack(uv); return m
def runner(light): V, N, F, C = lowres('g_se_gnu', 900); P = V*1.5; return dict(name='runner', P=P, N=N, U=np.zeros((len(P), 2)), C=rgba(light(P, N, C)), F=F)
def se_acacia(sc):
    # Reuse the textured trunk and canopy; the shader places the two halves of the
    # foreground leaf mesh just under the collision surfaces.
    sc.node('acacia', None, 'Set', scale=vec(1,.62,1))
    bark = sc.make('StandardMaterial3D', 'BranchBark', albedo_color=col('#7a4b32'), roughness=1.)
    for name, _, _, _, width, height, _ in SE_ACACIA:
        lower = name == 'Branch'
        bough = sc.make('CylinderMesh', name+'Bough', height=width, top_radius=.1, bottom_radius=.27 if lower else .19, radial_segments=8, rings=0)
        sc.node('Bough', 'MeshInstance3D', name, position=vec(0,height/2-.18,-.38), rotation=vec(0,0,np.pi/2 if lower else -np.pi/2), scale=vec(1,1,2.8), mesh=bough, material_override=bark)

    # Tapered wood joins each playable bough to the trunk behind the fighting plane.
    for name, root, tip, radius in (
        ('BranchJoin', (4.7,1.9,-2.16), (4.1,2.63,-.42), .23),
        ('PerchJoin', (5.1,2.1,-2.17), (6.22,4.97,-.4), .25),
    ):
        axis = unit(np.subtract(tip, root)); right = unit(np.cross(axis, [0,0,1])); back = np.cross(right, axis)
        basis = np.column_stack((right, axis, back))
        transform = ', '.join(num(v) for v in [*basis.flat, *((np.array(root)+tip)/2)])
        mesh = sc.make('CylinderMesh', name+'Mesh', height=num(np.linalg.norm(np.subtract(tip, root))), top_radius=.11, bottom_radius=radius, radial_segments=8, rings=0)
        sc.node(name, 'MeshInstance3D', transform=f'Transform3D({transform})', mesh=mesh, material_override=bark)

def se_hazard(sc):
    se_acacia(sc)
    sc.node('herd', None, 'Set', position=vec(0,-3.9,0), custom_aabb='AABB(-40, -2, -40, 80, 8, 40)')
    gnu = [sc.make('ShaderMaterial', f'Gnu_{i}', shader=sc.res('stages/serengeti/gnu.gdshader', 'Shader'), shader_parameter__speed=0., shader_parameter__hip=.95, shader_parameter__swing=.7) for i in range(6)]
    hazard(sc, 'stages/serengeti/stampede_hazard.gd', dict(model='../Set/runner', animals=[f'Gnu{i+1}' for i in range(6)], dust_left='DustLeft', dust_right='DustRight', dust_packs=['DustLeadingPack', 'DustTrailingPack']))
    for i in range(6): sc.node(f'Gnu{i+1}', 'MeshInstance3D', 'Hazard', material_override=gnu[i], cast_shadow=0, custom_aabb='AABB(-3, -3, -2, 6, 8, 4)')
    dust = dict(life=1.3, throw=vec(0,1.6,0), spread=vec(1.6,1.2,.6), gravity=-.3, size=1.0, growth=2.4, color_a=rgbv('#f0b070'), color_b=rgbv('#c07a48'), opacity=.7)
    spray(sc, 'DustLeft', (-8.6,-.4,.2), 60, box=vec(1.6,.3,1.2), **dust); spray(sc, 'DustRight', (8.6,-.4,.2), 60, box=vec(1.6,.3,1.2), **dust)
    for name in ('DustLeadingPack', 'DustTrailingPack'):
        spray(sc, name, (0,.1,.28), 48, box=vec(2.5,.08,.85), **{**dust, 'life': .55, 'throw': vec(0,1.35,0), 'spread': vec(.4,.6,.5), 'size': .85, 'growth': 1.6, 'color_a': rgbv('#ffd6a0'), 'opacity': .85})

SPECS['serengeti'] = dict(title='Serengeti kopje', danger='Stampede', glimpse=0.73, swap=dict(se_deck='g_se_deck'), skip=('se_gnu','se_plain'), hero=dict(g_se_deck=(5000,2048), se_ledge=(1300,1024), se_acacia=(1600,1024)),
    far=dict(se_can=('leaves',(.24,1.9),.8), se_grass=('grass',None,1.), se_acacia=('back',420,0), se_dust=('clouds',260,.5)), ambient=('#a07090', .95), sun=1.3, rim=.9, more=(herd, runner, lambda l: specks('motes', 90, (-14,-1,-7), (14,9,3), .03,.085)),
    looks=dict(leaves=dict(shader='stages/serengeti/forked_leaves.gdshader', **{name.lower(): vec(x,y,w) for name,_,x,y,w,_,_ in SE_ACACIA}),
        herd=dict(shader='stages/serengeti/gnu.gdshader', speed=5.5, stretch=60., hip=1.6, swing=1.2), motes=dict(shader='motes', tint=rgbv('#ffd080'))),
    play=dict(blast=(25,-15,22), camera=(17,-8,13), solid=slab(8.52, 0, 2.4), ledges=pair(8.52), spawns=[(-4.5,0),(4.0,0)], pieces=[('Rock','soft',-6.2,2.6,3.24,.3,None), *SE_ACACIA], respawn=8), hazard=se_hazard)
#endregion
#region Arctic
AR_BRAKES = [(-3.9, -.06, 2.3, .12), (1.6, -.06, 2.3, .12)]
def ar_hazard(sc):
    water(sc, 'Sea', -5.2, '#24307a', '#9a84d0', '#d8d0ff', .5, .6)
    water_in = paint(sc, 'Material_pool', 'water', near_color=rgbv('#0f2a6a'), far_color=rgbv('#0f2a6a'), glint=rgbv('#a8d8ff'), glints=.7, speed=1.5)
    sc.node('Pool', 'MeshInstance3D', position=vec(0,-.55,0), cast_shadow=0, mesh=sc.make('PlaneMesh', 'Plane_Pool', size=vec(3.02,3.1)), material_override=water_in)
    sheet(sc, 'Cracks', (0,.012,0), (3.6,3.0), paint(sc, 'Material_cracks', 'crack'), orientation=1)
    snow = 'stages/arctic/packed_snow.gdshader'
    brakes = paint(sc, 'Material_brakes', snow)
    for side, (x, _, w, _) in zip(('West', 'East'), AR_BRAKES):
        sheet(sc, 'SnowBrakes'+side, (x+w/2,.035,0), (w,2.95), brakes, orientation=1)
    sheet(sc, 'Refreezing', (0,.045,0), (3.92,2.95), paint(sc, 'Material_refreezing', snow, refreezing='true', strength=0.), orientation=1)
    # Ice-blue marks on the shelf's front lip frame the inner ferry stops.
    docks = sc.make('StandardMaterial3D', 'Material_docks', albedo_color=rgbv('#5ca9be'), roughness=.85)
    for side, x in (('West',-8.72), ('East',8.72)):
        for i, z in enumerate((-.9,.9)):
            sc.node('Dock'+side+str(i+1), 'MeshInstance3D', position=vec(x,.025,z), cast_shadow=0,
                mesh=sc.make('PrismMesh', 'Dock_'+side+str(i+1), size=vec(.24,.12,.46)), material_override=docks)
    hazard(sc, 'stages/arctic/ice_hazard.gd', dict(slab='../Slab', floe_left='../FloeLeft', floe_right='../FloeRight', splash='Splash', chips='Chips', cracks='../Cracks', frost='../Refreezing', frost_mist='FrostMist', snow='../Set/snow'))
    spray(sc, 'Splash', (0,-.4,.2), 70, box=vec(1.3,.1,.8), throw=vec(0,7.5,0), spread=vec(2,2,1), size=.34, life=.9, gravity=16., color_a=rgbv('#e8f4ff'), color_b=rgbv('#7fb0f0'))
    spray(sc, 'Chips', (0,.05,.3), 50, soft=0., box=vec(1.6,.05,1), throw=vec(0,2.6,0), spread=vec(1.4,1.2,.5), size=.16, life=.7, color_a=rgbv('#ffffff'), color_b=rgbv('#a0c8f4'))
    spray(sc, 'FrostMist', (0,.10,.3), 48, box=vec(1.45,.04,1), throw=vec(0,1.5,0), spread=vec(.45,.5,.4),
        size=.44, life=.8, growth=1.5, gravity=.6, opacity=.8, color_a=rgbv('#f1ffff'), color_b=rgbv('#65c9ff'))
    section(sc, 'SeaCutaway', (0,-5.2), (480,40), 6., -10., '#24307a', '#1c2053', '#535c98',
            reach=7., line=.09, opacity=.52, deep_opacity=.65, speed=.6)
SPECS['arctic'] = dict(title='Arctic ice shelf', danger='Cracking ice', glimpse=0.3, swap=dict(ar_deck='g_ar_deck'), skip=('ar_sea','ar_floe'), hero=dict(g_ar_deck=(5000,2048), g_ar_plug=(500,512), ar_floe2=(1400,1024)), extra=[item('g_ar_plug',(0,0,0),6), dict(file='/mesh/ar_floe2.npz', pos=[-12.7,-.9,0], scale=6, yaw=0), dict(file='/mesh/ar_floe2.npz', pos=[12.7,.5,0], scale=5.6, yaw=180)],
    far=dict(ar_berg=('back',1100,0), ar_mt=('back',None,0)), ambient=('#8f8fd0', .85), sun=.95, rim=1.0, tint=[.80,.80,.82], cut=('ar_berg',), shine=.5, rough=.55, sky=dict(aurora=.55), more=(lambda l: specks('snow', 420, (-20,-8,-10), (20,14,5), .03,.10),),
    looks=dict(snow=dict(shader='weather', tint=rgbv('#eef0ff'), fall=vec(-.5,-1.1,0))),
    play=dict(blast=(29,-15,22), camera=(20,-8,13), grip=.4, grip_patches=AR_BRAKES, solid=[(-9,-1.5,-2,0), (1.5,9,-2,0), (-1.5,1.5,-2,-1.0), (-7.4,7.4,-3.6,-2)], ledges=pair(9), spawns=[(-4.5,0),(4.5,0)],
        pieces=[('Slab','solid',0,0,3.0,2.65,'plug'), ('FloeLeft','soft',-12.7,-.9,3.5,.3,'floe2'), ('FloeRight','soft',12.7,.5,3.3,.3,'floe2__2')]), hazard=ar_hazard)
#endregion
#region Himalaya
HI_SHOULDER = (2.7, 5.7, -2.6, .75)
def hi_hazard(sc):
    # Fit a copy of the baked ice mesh to the top of this box in CrumbleHazard.
    sc.node('Shoulder', 'MeshInstance3D', 'Ground/Box2', layers=2,
            position=vec(0, (HI_SHOULDER[3]-HI_SHOULDER[2])/2, 0))
    hazard(sc, 'stages/himalaya/crumble_hazard.gd', dict(left='../LedgeWest', right='../LedgeEast',
        step_piece='../Switchback', shoulder='../Ground/Box2/Shoulder', fragment='Fragment', fragment_mesh='Fragment/Ice',
        claim_left='ClaimWest', claim_right='ClaimEast', crumbs='Crumbs', burst='Burst', frost='Frost', landing='Landing'))
    sc.node('Fragment', 'Node3D', 'Hazard', visible='false')
    sc.node('Ice', 'MeshInstance3D', 'Hazard/Fragment', layers=2)
    for name, x, y, side in (('ClaimWest', -7.5, 1.9, -1), ('ClaimEast', 7.7, 3.1, 1)):
        material = sc.make('ShaderMaterial', 'Frost_'+name, resource_local_to_scene='true',
            shader=sc.res('stages/himalaya/claim_frost.gdshader', 'Shader'), shader_parameter__side=side)
        sheet(sc, name, (x,y+.37,1.03), (3.48,1.2), material, 'Hazard')
    snowy = dict(color_a=rgbv('#ffffff'), color_b=rgbv('#b8c8ee'))
    spray(sc, 'Crumbs', (0,0,0), 60, soft=.3, box=vec(1.5,.15,.7), throw=vec(0,-.4,0), spread=vec(.4,.4,.3), size=.16, life=.9, **snowy); spray(sc, 'Burst', (0,0,0), 60, box=vec(1.5,.2,.7), throw=vec(0,1.2,0), spread=vec(2.4,1.6,1), size=.7, growth=1.8, life=.9, gravity=3., opacity=.85, **snowy)
    spray(sc, 'Frost', (0,0,0), 50, soft=0., box=vec(1.6,.3,.8), throw=vec(0,.5,0), spread=vec(.3,.3,.3), size=.12, life=.7, gravity=0., color_a=rgbv('#ffffff'), color_b=rgbv('#9fd8ff'))
    spray(sc, 'Landing', (0,0,0), 28, box=vec(.78,.06,.8), throw=vec(0,1.2,0), spread=vec(2,.7,.7), size=.19, growth=1.4, life=.48, gravity=3., **snowy)
SPECS['himalaya'] = dict(title='Himalayan ridge', danger='Crumbling ledges', glimpse=0.5, swap=dict(hi_deck='g_hi_deck'), hero=dict(g_hi_deck=(4500,2048), hi_l=(1400,1024)), far=dict(hi_p1=('back',None,0), hi_p2=('back',None,0), hi_cloud=('clouds',900,.9), hi_flags=('flags',None,1.)), gain=.92,
    ambient=('#8fa8dc', .85), sun=1.05, rim=.7, tint=[.80,.80,.82], more=(lambda l: specks('snow', 160, (-20,-8,-10), (20,14,5), .025,.08),), looks=dict(snow=dict(shader='weather', fall=vec(-1.2,-.7,0), opacity=.7)),
    play=dict(blast=(22.5,-15,21), camera=(16,-8,13),
        solid=[(-5.7,HI_SHOULDER[0],-2.6,0), HI_SHOULDER, (-3.99,3.99,-4.6,-2.6)],
        ledges=[(-5.7,0,-1),(HI_SHOULDER[1],HI_SHOULDER[3],1)], spawns=[(-3.5,0),(3.5,HI_SHOULDER[3])],
        pieces=[('LedgeWest','soft',-7.5,1.9,3.12,.3,'l'), ('LedgeEast','soft',7.7,3.1,3.12,.3,'l__2'),
                ('Switchback','soft',0,0,1.8,.3,None)]), hazard=hi_hazard)
#endregion
#region Outback
def ou_hazard(sc):
    water(sc, 'River', -7.8, '#1f8f94', '#8fd0c0', '#f0ffe8', .5, 1.2, 40.); torrent = paint(sc, 'Material_flood', 'torrent', deep=rgbv('#127a80'), light=rgbv('#4fc4b8'), foam=rgbv('#f0fff4'), speed=1.2, streaks=4., level=0.)
    sheet(sc, 'Flood', (0,-5.7,1.0), (3.86,13.0), torrent)
    hazard(sc, 'stages/outback/flood_hazard.gd', dict(water='../Flood', spray='Spray', bubbles='Bubbles', current='Current', log_bridge='../Log')); wet = dict(color_a=rgbv('#f0fff8'), color_b=rgbv('#7fd8cc'))
    spray(sc, 'Spray', (0,.3,1), 90, box=vec(1.8,.1,.6), throw=vec(0,3.6,0), spread=vec(1.4,1.6,.6), size=.4, life=.8, gravity=11., **wet); spray(sc, 'Bubbles', (0,-6.2,1.1), 60, box=vec(1.7,.2,.4), throw=vec(0,3.4,0), spread=vec(.8,1.4,.3), size=.4, life=.7, gravity=9., **wet)
    spray(sc, 'Current', (0,-1.15,1.65), 36, box=vec(.12,.09,.06), spread=vec(.35,.22,.1), size=.22, growth=.55, life=.62, gravity=1.1, **wet)
    stone = sc.make('StandardMaterial3D', 'Material_SmugglersShelf', albedo_color=col('#e8bf8f'), albedo_texture=sc.res('stages/outback/art/a_albedo.png', 'Texture2D'), roughness=.95)
    wedge = sc.make('PrismMesh', 'Mesh_SmugglersShelf', size=vec(1.65,.62,3), left_to_right=.64)
    sc.node('Sandstone', 'MeshInstance3D', 'SmugglersShelf', position=vec(0,-.16,0), rotation=vec(0,0,np.pi), layers=2, mesh=wedge, material_override=stone)
CL = [(-9.37,-1.93),(1.93,9.37)]
SPECS['outback'] = dict(title='Outback gorge', danger='Flash flood', glimpse=0.14, swap=dict(ou_a='g_ou_a', ou_b='g_ou_b'), skip=('ou_water',), hero=dict(g_ou_a=(3200,1024), g_ou_b=(3200,1024), ou_log=(1200,1024), ou_gum=(1300,1024)), far=dict(ou_wall=('back',1800,0), ou_leaf=('leaves',None,.8), ou_spin=('grass',None,1.)), ambient=('#8fa8b8', .9), sun=1.2, rim=.5, cut=('ou_wall',),
    extra=[item('ou_wall',(-5.7,-8.2,-.6),4.6,8), item('ou_wall',(5.7,-8.2,-.6),4.6,-12)], more=(lambda l: specks('motes', 40, (-14,-1,-7), (14,9,3), .03,.07),), looks=dict(motes=dict(shader='motes', tint=rgbv('#ffe0b0'))),
    play=dict(blast=(26,-15,22), camera=(18,-9,13), solid=[(a,b,-15,0) for a, b in CL], ledges=[(-9.37,0,-1),(-1.93,0,1),(1.93,0,-1),(9.37,0,1)], spawns=[(-5.6,0),(5.6,0)], pieces=[('Log','soft',0,2.5,4.8,.3,'log'), ('SmugglersShelf','soft',-1.115,-1.85,1.65,.3,None)]), hazard=ou_hazard)
#endregion
#region Yellowstone
# Half widths and depths (m), shared by the collision and the deck sculpt.
YE_BOWL = ((1.56, .27), (1.16, .56))


def ye_ground():
    (lip, step_depth), (floor, floor_depth) = YE_BOWL
    base = -1.9
    return [(-7.8, -lip, base, 0), (lip, 7.8, base, 0),
            (-lip, -floor, base, -step_depth), (floor, lip, base, -step_depth),
            (-floor, floor, base, -floor_depth), (-6.084, 6.084, -3.9, base)]


def ye_hazard(sc):
    jet = paint(sc, 'Material_jet', 'torrent', deep=rgbv('#7fc4dc'), light=rgbv('#e8f8ff'), foam=rgbv('#ffffff'), speed=4., streaks=3., jet=1., level=.5, opacity=.95)
    hazard(sc, 'stages/yellowstone/geyser_hazard.gd', dict(jet='Jet', bubbles='Bubbles', drops='Drops', steam='Steam', aftersteam='Aftersteam'), position=vec(0,-YE_BOWL[-1][1],0))
    sheet(sc, 'Jet', (0,4.3,-.1), (2.9,8.6), jet, 'Hazard')
    spray(sc, 'Bubbles', (0,.05,.1), 50, box=vec(.9,.05,.7), throw=vec(0,1.6,0), spread=vec(.5,.8,.3), size=.2, life=.5, color_a=rgbv('#e8ffff'), color_b=rgbv('#5fd0d0')); spray(sc, 'Drops', (0,7.0,0), 80, box=vec(.8,.4,.4), throw=vec(0,2.5,0), spread=vec(3.2,1.5,.8), size=.24, life=1.3, gravity=11., color_a=rgbv('#ffffff'), color_b=rgbv('#a0dcf0'))
    spray(sc, 'Steam', (0,1.5,-.8), 50, box=vec(.8,1.2,.4), throw=vec(.3,2.2,0), spread=vec(.8,1,.3), size=1.3, growth=2.2, life=1.6, gravity=-.5, opacity=.4, color_a=rgbv('#ffffff'), color_b=rgbv('#dfe4f2'))
    sheet(sc, 'Aftersteam', (0,3.6,-.25), (3.12,7.2), paint(sc, 'Material_aftersteam', 'stages/yellowstone/aftersteam.gdshader'), 'Hazard')
SPECS['yellowstone'] = dict(title='Yellowstone geysers', danger='Geyser', glimpse=0.5, swap=dict(ye_deck='g_ye_deck'), hero=dict(g_ye_deck=(5000,2048), ye_pl=(1300,1024)), far=dict(ye_steam=('clouds',2600,.8), ye_pine=('back',420,0), ye_mt=('back',None,0), ye_low=('back',None,0)), ambient=('#98a4c8', .9), sun=1.15, rim=.8,
    sky=dict(lower_haze=rgbv('#c0cecb')),
    play=dict(blast=(24,-15,22), camera=(16,-8,13.5), solid=ye_ground(), ledges=pair(7.8), spawns=[(-4.5,0),(4.5,0)], pieces=[('West','soft',-4.6,2.4,4.0,.3,None), ('East','soft',4.6,2.4,4.0,.3,None), ('Top','soft',0,4.9,3.7,.3,None)], respawn=8.5), hazard=ye_hazard)
#endregion
#region Angkor
# Name, sculpt, top centre (x, y, z), and collision width. The last two slabs
# start below the pavers so they don't form a step when the lift is at rest.
AN_GATE_PARTS = [
    ('LintelWest', 'g_an_gate_west', (-2.55, 3.36, -.25), 3.0),
    ('LintelEast', 'g_an_gate_east', (4.03, 2.02, -.35), 3.30),
    ('CounterweightLeft', 'g_an_step', (-3.84, -.57, .1), 1.96),
    ('CounterweightRight', 'g_an_step', (3.84, -.57, .1), 1.96),
]


def an_gate_parts(out):
    """Ship the new stonework separately. Sculpt g_an_gate_west, g_an_gate_east and g_an_step first."""
    meshes = []
    for name, sculpt, (x, y, z), width in AN_GATE_PARTS:
        V, N, F, C = lowres(sculpt, 950 if 'Lintel' in name else 540)
        scale = np.array([width / np.ptp(V[:, 0]), 6., 6.])
        origin = np.array([(V[:, 0].min() + V[:, 0].max()) * .5, V[:, 1].max(), 0.])
        meshes.append(dict(name=name, P=(V - origin) * scale + [x, y, z], N=B.nz(N / scale), F=F, C=rgba(srgb(C))))
    glbout.write(f'{out}/gate_parts.glb', meshes)


def an_hazard(sc):
    # New stonework has the same world-space mesh origins as the pavers,
    # for StagePiece.place().
    sc.node('GateParts', instance=sc.res('stages/angkor/art/gate_parts.glb', 'PackedScene'))
    stonework = sc.make('StandardMaterial3D', 'Material_stonework', vertex_color_use_as_albedo='true', vertex_color_is_srgb='true',
                        metallic_specular=.2, roughness=.95)
    for name, _, (x, y, _), width in AN_GATE_PARTS:
        sc.node(name, None, 'GateParts', layers=2, material_override=stonework)
        sc.node(name, 'StaticBody3D', paths=('visual',), position=vec(x, y-.15, 0),
                script=sc.res('stages/soft_platform.gd', 'Script'), visual=path(f'../GateParts/{name}'))
        sc.node('Shape', 'CollisionShape3D', name, shape=sc.make('BoxShape3D', f'Box_{name}', size=vec(width,.3,3)))
    water(sc, 'Water', -3.2, '#1a5450', '#5fb39c', '#d8fff0', .45, .5, 50., horizon='#408985')
    pool = paint(sc, 'Material_pool', 'water', near_color=rgbv('#2a7468'), far_color=rgbv('#2a7468'), glint=rgbv('#bff0dc'), glints=.6)
    for n, x in (('PoolLeft',-3.84),('PoolRight',3.84)): sc.node(n, 'MeshInstance3D', position=vec(x,-.45,0), cast_shadow=0, mesh=sc.make('PlaneMesh', 'Plane_'+n, size=vec(2.6,3.0)), material_override=pool)
    section(sc, 'Depths', (0,-3.2), (240,40), 6., -3., '#1a5450', '#0c3036', '#8fd8c0', speed=.5)
    # Just inside the stones' faces, for when one has sunk.
    for n, x in (('DepthsLeft',-3.84),('DepthsRight',3.84)): section(sc, n, (x,-.45), (2.6,.5), 1.5, -1.5, '#236459', '#123f3e', '#bff0dc', reach=.6, line=.035, opacity=.66, deep_opacity=.8)
    sheet(sc, 'GodRays', (0,4,-5), (44,26), sc.make('ShaderMaterial', 'Material_rays', shader=sc.res(SH+'god_rays.gdshader', 'Shader'), shader_parameter__tint=rgbv('#bff0dc'), shader_parameter__strength=.2, shader_parameter__origin=vec(.32,-.25)))
    hazard(sc, 'stages/angkor/sinking_hazard.gd', dict(stone_left='../StoneLeft', stone_right='../StoneRight',
        step_left='../CounterweightLeft', step_right='../CounterweightRight',
        water_left=['../PoolLeft', '../DepthsLeftFront', '../DepthsLeftBack'], water_right=['../PoolRight', '../DepthsRightFront', '../DepthsRightBack'],
        bubbles_left='BubblesLeft', bubbles_right='BubblesRight', dust_left='DustLeft', dust_right='DustRight'))
    for n, x in (('BubblesLeft',-3.84),('BubblesRight',3.84)): spray(sc, n, (x,.02,.5), 50, box=vec(1.25,.03,1.0), throw=vec(0,1.3,0), spread=vec(.3,.6,.3), size=.18, life=.6, gravity=6., color_a=rgbv('#e0fff0'), color_b=rgbv('#6fc0a0'))
    for n, x in (('DustLeft',-3.84),('DustRight',3.84)):
        spray(sc, n, (x,.05,1.08), 44, soft=.45, box=vec(.84,.03,.12), throw=vec(0,2.0,0),
              spread=vec(.3,.65,.3), size=.13, life=.6, gravity=2.4, color_a=rgbv('#fff0ab'), color_b=rgbv('#c49352'))
SPECS['angkor'] = dict(title='Flooded Angkor', danger='Sinking stones', glimpse=0.42, swap=dict(an_deck='g_an_deck', an_lily='g_an_pads'), skip=('an_water', 'an_gate'), hide=('gate',), hero=dict(g_an_deck=(6500,2048), g_an_stone=(500,512)), extra=[item('g_an_stone',(-3.84,0,0),6), item('g_an_stone',(3.84,0,0),6)],
    far=dict(an_tower=('back',3000,0), am_tree=('back',700,0), an_can=('leaves',(.55,1.35),.8), g_an_pads=('back',None,0)), ambient=('#6fa8a4', .95), sun=1.15, rim=.7, more=(lambda l: specks('motes', 110, (-14,-2,-8), (14,9,3), .04,.11),), looks=dict(motes=dict(shader='motes', tint=rgbv('#ffd860'))), files=(an_gate_parts,),
    play=dict(blast=(24,-15,22), camera=(16,-8,13), water=-3.2, solid=[(-7.68,-5.12,-2.6,0), (-2.56,2.56,-2.6,0), (5.12,7.68,-2.6,0), (-5.12,-2.56,-2.6,-.9), (2.56,5.12,-2.6,-.9), (-7.4,7.4,-3.8,-2.6)], ledges=pair(7.68), spawns=[(-6.2,0),(6.2,0)],
        pieces=[('StoneLeft','solid',-3.84,0,2.56,.9,'stone'), ('StoneRight','solid',3.84,0,2.56,.9,'stone__2')]), hazard=an_hazard)
#endregion
#region Tokyo
TOKYO_EAST_ROOF = .85
def neon(text, color, size):
    def f(out):
        w, h = 256, 460; im = Image.new('RGB', (w, h), '#1c1030'); m = Image.new('L', (w, h), 0); d = ImageDraw.Draw(m); font = ImageFont.truetype('/usr/share/fonts/truetype/fonts-japanese-gothic.ttf', size)
        for i, r in enumerate(text): d.text((w/2, h*(.27+.46*i)), r, 255, font=font, anchor='mm', stroke_width=5)
        c = np.array(hexc(color)); a = np.asarray(m, float)[..., None]/255; g = np.asarray(m.filter(ImageFilter.GaussianBlur(20)), float)[..., None]/255; core = np.asarray(m.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(1.5)), float)[..., None]/255
        q = np.asarray(im, float)/255; q = 1-(1-q)*(1-c*g*.8); q = q*(1-a)+c*a; q = q*(1-core*.55)+core*.55; q[:6] = q[-6:] = q[:, :6] = q[:, -6:] = c*.8; Image.fromarray((np.clip(q, 0, 1)*255).astype(np.uint8)).save(f'{out}/sign_{"right" if color == "#ff2f86" else "left"}.png', optimize=True)
    return f
def to_hazard(sc):
    for n, at, size, yaw in (('SignRight',(10.7,3.3,-1.45),(3.0,5.4),-8), ('SignLeft',(-7.0,4.4,-3.0),(2.4,4.3),14)): sc.node(n, 'MeshInstance3D', position=vec(*at), rotation=vec(0, np.radians(yaw), 0), cast_shadow=0, mesh=sc.make('QuadMesh', 'Quad_'+n, size=vec(*size)), material_override=paint(sc, 'Material_'+n, 'neon', picture=sc.res(f'stages/tokyo/art/sign_{n[4:].lower()}.png', 'Texture2D')))
    for n, at, c in (('GlowRight',(9.0,4.5,2.0),'#ff3a90'), ('GlowLeft',(-8.0,5.0,1.5),'#2fd8ff')): sc.node(n, 'OmniLight3D', position=vec(*at), light_color=col(c), light_energy=5.0, omni_range=11.)
    hazard(sc, 'stages/tokyo/neon_hazard.gd', dict(beam='../Beam', sign_left='../SignLeft', sign_right='../SignRight', arc='Arc', sparks='Sparks'))
    sheet(sc, 'Arc', (0,0,.6), (8.2,4.0), paint(sc, 'Material_arc', 'stages/tokyo/arc.gdshader'), 'Hazard', center_offset=vec(5.4,4.1,0)); spray(sc, 'Sparks', (8.6,5.2,-1), 60, soft=0., box=vec(.7,1.2,.2), throw=vec(0,.8,0), spread=vec(2.4,2,.6), size=.13, life=.6, gravity=12., color_a=rgbv('#ffffff'), color_b=rgbv('#ffd060'))
    # Painted bars on the inner roofs show where the crane comes within reach.
    stripes = sc.make('BoxMesh', 'DockStripe', size=vec(.14,.024,1.2))
    paintwork = sc.make('StandardMaterial3D', 'DockPaint', albedo_color=col('#f7bb58'), roughness=.85, emission_enabled='true', emission=col('#dc6f30'), emission_energy_multiplier=.28)
    for side, roof_y, name in ((-1,-1.,'West'), (1,TOKYO_EAST_ROOF,'East')):
        for i in range(4):
            sc.node(f'{name}DockStripe{i+1}', 'MeshInstance3D', position=vec(side*(8.66+i*.22),roof_y+.047,.28), layers=2, cast_shadow=0, mesh=stripes, material_override=paintwork)
SPECS['tokyo'] = dict(title='Tokyo rooftops', danger='Neon sign', glimpse=0.6, skip=('to_b1','to_s1','to_s2'), hero=dict(to_deck=(4000,2048), to_side=(2600,1024), to_scaf=(900,512), to_beam=(500,512), to_tank=(1100,512)), files=(neon('猛獣','#ff2f86',170), neon('拉麺','#2fe0ff',170)),
    far=dict(to_c1=('back',None,0), to_c2=('back',None,0), to_c1_w=('windows',None,0), to_c2_w=('windows',None,0)), ambient=('#7c70b8', 1.25), sun=1.15, rim=.9, shine=.6, rough=.35, more=(lambda l: specks('rain', 420, (-22,-9,-10), (22,14,5), .012,.022),), looks=dict(rain=dict(shader='weather', tint=rgbv('#b0c8ff'), fall=vec(-3.0,-17.0,0), stretch=22., sway=0., opacity=.4), windows=dict(sway=0.)),
    mesh_offsets={'side__2': (0,TOKYO_EAST_ROOF+1,0)},
    play=dict(blast=(29,-15,22), camera=(19,-9,13.5), solid=[(-5.5,5.5,-15,0), (-12.5,-8.5,-15,-1), (8.5,12.5,-15,TOKYO_EAST_ROOF)], ledges=[(-12.5,-1,-1),(-8.5,-1,1),(-5.5,0,-1),(5.5,0,1),(8.5,TOKYO_EAST_ROOF,-1),(12.5,TOKYO_EAST_ROOF,1)], spawns=[(-4.2,0),(4.2,0)],
        pieces=[('ScaffoldWest','soft',-3.4,2.8,3.46,.3,None), ('ScaffoldEast','soft',3.4,2.8,3.46,.3,None), ('Beam','soft',0,5.1,4.3,.3,'beam')], respawn=8.5), hazard=to_hazard)
#endregion
#region Fenway
FE_MOUTH, FE_EYES, FE_WALL = (-7.8, 3.6), ((-10.7, 6.75), (-4.9, 6.75)), -13.3
def fe_signs(out):
    """Everything there is to read in the park."""
    face = f'{ROOT}/ui/theme/fonts/lilita_one.woff2'; green, cream, yellow, red = '#22583d', '#f8efd4', '#ffd34a', '#d8362e'
    def board(w, h, bg): im = Image.new('RGBA', (w, h), bg); return im, ImageDraw.Draw(im)
    def text(d, at, words, size, c=cream, anchor='mm'): d.text(at, words, c, font=ImageFont.truetype(face, size), anchor=anchor)
    def save(im, n): im.save(f'{out}/{n}.png', optimize=True)
    im, d = board(1024, 124, green); d.rectangle((5,5,1018,118), outline=cream, width=5); text(d, (512,60), 'FENWAY BARK', 88); [text(d, (x,y), q, 26, yellow) for x, y, q in ((122,44,'EST. 1912'), (122,78,'(DOG YEARS)'), (902,44,'LEASH-FREE'), (902,78,'SINCE THEN'))]; save(im, 'name')
    # The scoreboard is the monster's mouth: two halves, and the number plates that hang behind them are its teeth.
    upper, d = board(1024, 124, green); d.rectangle((4,4,1019,119), outline='#3f8460', width=5); text(d, (26,62), 'CATS', 60, anchor='lm')
    for i, q in enumerate('000090000'): d.rectangle((214+i*56,24,260+i*56,100), fill='#163a29'); text(d, (237+i*56,61), q, 58, yellow if q == '9' else cream)
    for i, q in enumerate('BSO'): text(d, (762+i*86,61), q, 34); d.ellipse((780+i*86,38,828+i*86,86), fill='#163a29', outline='#3f8460', width=4)
    save(upper, 'board_upper')
    lower, d = board(1024, 124, green); d.rectangle((4,4,1019,119), outline='#3f8460', width=5); text(d, (26,62), 'DOGS', 60, anchor='lm')
    for i, q in enumerate(('1','0','K9','0','2','0','0','0','0')): d.rectangle((214+i*56,24,260+i*56,100), fill='#163a29'); text(d, (237+i*56,61), q, 58 if len(q) == 1 else 38, yellow if q == 'K9' else cream)
    text(d, (872,61), 'AT BAT: YOU', 40, yellow); save(lower, 'board_lower')
    for n, down in (('teeth_upper',1), ('teeth_lower',0)):
        im, d = board(1024, 124, (246,238,214,0))
        for i in range(11):
            x = 30+i*90; y = 26 if i % 3 else 8; box = (x,0,x+76,124-y) if down else (x,y,x+76,124); d.rectangle(box, fill='#f6eed6', outline='#b8a888', width=5); text(d, (x+38,(box[1]+box[3])/2), str((i*7+3) % 10), 66, '#4a3a34')
        save(im, n)
    im, d = board(512, 512, (0,0,0,0)); d.rectangle((16,92,496,500), fill='#f4e6d2', outline='#5a74a8', width=10); d.polygon(((256,128),(96,392),(416,392)), fill='#e8663c'); d.polygon(((186,222),(196,112),(250,150)), fill='#e8663c'); d.polygon(((326,222),(316,112),(262,150)), fill='#e8663c'); d.polygon(((256,232),(180,354),(332,354)), fill='#f29a5c'); [d.ellipse((x-9,268,x+9,292), fill='#5a2a24') for x in (238,274)]; text(d, (256,440), 'CATGO', 92, '#4a68a8'); save(im, 'catgo')
    im, d = board(512, 200, '#fff3d0'); d.rectangle((6,6,505,193), outline='#c89a28', width=8); text(d, (256,68), "PAWSKY'S POLE", 60, '#2a3a5a'); text(d, (256,140), 'PLEASE DO NOT MARK', 40, red); save(im, 'pole')
    im, d = board(1024, 130, '#fff3d6'); d.rectangle((0,0,1023,12), fill=red); d.rectangle((0,118,1023,129), fill=red); text(d, (512,65), 'SIT!  STAY!  SWING!  WHO IS A GOOD CROWD?', 48, '#2a4a86'); save(im, 'banner')
def fe_hazard(sc):
    art = 'stages/fenway/art/'; mine = lambda n, **p: paint(sc, 'Material_'+n, f'stages/fenway/{n}.gdshader', **p)
    def sign(n, picture, at, size, parent='.', alpha=False): sheet(sc, n, at, size, sc.make('StandardMaterial3D', 'Material_'+n, shading_mode=0, albedo_texture=sc.res(f'{art}{picture}.png', 'Texture2D'), **(dict(transparency=2) if alpha else {})), parent)
    sign('NameBoard', 'name', (0,-.90,1.70), (8.0,.97)); sign('Catgo', 'catgo', (12.5,13.2,-46), (8.0,8.0), alpha=True); sign('PoleSign', 'pole', (12.4,3.2,-9.3), (2.9,1.13))
    x, y = FE_MOUTH; sheet(sc, 'Mouth', (x,y,FE_WALL-.12), (9.0,2.7), mine('monster_mouth')); half = 1.17
    for n, s in (('JawUpper',1), ('JawLower',-1)):
        sc.node(n, 'Node3D', position=vec(x, y+s*half/2, FE_WALL)); part = 'upper' if s > 0 else 'lower'; sign('Board', 'board_'+part, (0,0,.06), (9.66,half), n) if s > 0 else sign('BoardLower', 'board_'+part, (0,0,.06), (9.66,half), n); sign('Teeth'+part.capitalize(), 'teeth_'+part, (0,-s*.62,-.03-.02*s), (8.9,1.08), n, True)
    lamp = sc.make('SphereMesh', 'Lamp', radius=.21, height=.42, radial_segments=12, rings=4)
    for i, c in enumerate(('#7dff6a','#ffd84a','#ff4a3a')): sc.node(f'Lamp{i+1}', 'MeshInstance3D', 'JawUpper', position=vec((804+i*86-512)/1024*9.66,0,.1), cast_shadow=0, mesh=lamp, material_override=sc.make('StandardMaterial3D', f'Material_Lamp{i+1}', shading_mode=0, albedo_color=col(c)))
    for n, (ex, ey), s in (('EyeLeft',FE_EYES[0],1), ('EyeRight',FE_EYES[1],-1)): sheet(sc, n, (ex,ey,FE_WALL), (3.3,2.5), paint(sc, 'Material_'+n, 'stages/fenway/monster_eye.gdshader', slant=float(s)))
    hazard(sc, 'stages/fenway/fly_ball_hazard.gd', dict(frank='../Frank', roll='../Roll', eye_left='../EyeLeft', eye_right='../EyeRight', jaw_upper='../JawUpper', jaw_lower='../JawLower', lamps=[f'../JawUpper/Lamp{i}' for i in (1,2,3)], ball='Ball', shadow='BallShadow', dust='Dust', fireworks=[f'Firework{i}' for i in range(1,6)], crowd='../Set/crowd'))
    sc.node('Ball', 'MeshInstance3D', 'Hazard', layers=2, mesh=sc.make('SphereMesh', 'Ball', radius=1.1, height=2.2, radial_segments=32, rings=16), material_override=mine('baseball')); sc.node('BallShadow', 'MeshInstance3D', 'Hazard', cast_shadow=0, mesh=sc.make('PlaneMesh', 'BallShadow', size=vec(2.5,2.5)), material_override=mine('ball_shadow'))
    spray(sc, 'Dust', (0,.1,.3), 40, box=vec(.8,.05,.7), throw=vec(0,1.3,0), spread=vec(2.8,.8,.7), size=.7, growth=2., life=.6, gravity=1., color_a=rgbv('#e8b888'), color_b=rgbv('#b87848'), opacity=.8)
    for i, (at, a, b) in enumerate((((-9,10.5,-20),'#ffe070','#ff8a3a'), ((4,11.5,-22),'#ff8a9a','#f04858'), ((-2,9.0,-20),'#b8f0ff','#5aa8ff'), ((10,10.0,-22),'#d8ff9a','#58c868'), ((-14,11.0,-20),'#ffd0f4','#c878e8'))): spray(sc, f'Firework{i+1}', at, 200, soft=.15, box=vec(.1,.1,.1), throw=vec(0,.6,0), spread=vec(7.,7.,2.), size=.85, growth=.4, life=1.2, gravity=3.2, color_a=rgbv(a), color_b=rgbv(b))
SPECS['fenway'] = dict(title='Fenway Bark', danger='Fly balls', glimpse=0.36, hero=dict(fw_deck=(11000,2048), fw_frank=(2000,1024), fw_roll=(2200,1024), fw_bat=(1300,512)), files=(fe_signs,),
    far=dict(fw_crowd=('crowd',None,0), fw_lights_w=('lamps',None,0)), ambient=('#a8b4c8', .95), sun=1.25, rim=.8, looks=dict(crowd=dict(shader='stages/fenway/crowd.gdshader'), lamps=dict(sway=0.)),
    play=dict(blast=(25,-15,22), camera=(17,-8,13.5), solid=[(-8.5,8.5,-1,0), (-8.2,8.2,-12,-1)], ledges=pair(8.5), spawns=[(-3.6,0),(3.6,0)],
        pieces=[('Frank','soft',-5.2,2.3,3.4,.3,'frank'), ('Roll','soft',5.0,3.3,3.4,.3,'roll'), ('Bat','soft',-.2,4.9,4.2,.3,'bat')], respawn=8.5), hazard=fe_hazard)
#endregion
