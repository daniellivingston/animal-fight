"""blender -b -P render.py -- job.json"""
import bpy, json, sys, numpy as np, math
from mathutils import Vector, Matrix
job = json.load(open(sys.argv[sys.argv.index('--')+1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = job.get('samples', 32); sc.cycles.use_denoising = True
sc.cycles.max_bounces = 4; sc.render.threads_mode = 'FIXED'; sc.render.threads = job.get('threads', 4)
sc.view_settings.view_transform = job.get('view', 'Standard'); sc.view_settings.look = 'None'
sc.render.resolution_x, sc.render.resolution_y = job['size']; sc.render.film_transparent = job.get('transparent', True)
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
def b(p): return Vector((p[0], -p[2], p[1]))   # y-up -> z-up
def mat(name, rough=.8, spec=.25, sheen=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; p = nt.nodes.get('Principled BSDF')
    a = nt.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'Col'; nt.links.new(a.outputs['Color'], p.inputs['Base Color'])
    p.inputs['Roughness'].default_value = rough; p.inputs['Specular IOR Level'].default_value = spec
    p.inputs['Subsurface Weight'].default_value = 0; return m
fur, wet = mat('fur'), mat('wet', .12, .6)
def add(name, V, F, C, N=None, m=None, M=None):
    me = bpy.data.meshes.new(name); me.vertices.add(len(V)); me.vertices.foreach_set('co', V.astype(np.float32).ravel())
    me.loops.add(F.size); me.loops.foreach_set('vertex_index', F.ravel()); me.polygons.add(len(F))
    me.polygons.foreach_set('loop_start', np.arange(0, F.size, F.shape[1])); me.update(calc_edges=True)
    at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); at.data.foreach_set('color', np.c_[C, np.ones(len(C))].astype(np.float32).ravel())
    me.polygons.foreach_set('use_smooth', np.ones(len(F), bool))
    if N is not None: me.normals_split_custom_set_from_vertices(N.tolist())
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); me.materials.append(m or fur)
    if M is not None: ob.matrix_world = M
    return ob
def hazy(h, base):
    """Material fading to a flat haze colour, thicker toward the ground."""
    m = base.copy(); nt = m.node_tree; p = nt.nodes.get('Principled BSDF'); o = nt.nodes.get('Material Output'); mx = nt.nodes.new('ShaderNodeMixShader'); em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = (*[c**2.2 for c in h['col']], 1)
    ge = nt.nodes.new('ShaderNodeNewGeometry'); se = nt.nodes.new('ShaderNodeSeparateXYZ'); mr = nt.nodes.new('ShaderNodeMapRange'); nt.links.new(ge.outputs['Position'], se.inputs[0]); nt.links.new(se.outputs['Z'], mr.inputs['Value'])
    mr.inputs['From Min'].default_value = h.get('y0', -8); mr.inputs['From Max'].default_value = h.get('y1', 6); mr.inputs['To Min'].default_value = h.get('low', h['f']); mr.inputs['To Max'].default_value = h['f']
    nt.links.new(mr.outputs[0], mx.inputs[0]); nt.links.new(p.outputs[0], mx.inputs[1]); nt.links.new(em.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], o.inputs[0]); return m
def glow(e):
    m = fur.copy(); nt = m.node_tree; em = nt.nodes.new('ShaderNodeEmission'); a = [n for n in nt.nodes if n.type == 'ATTRIBUTE'][0]; nt.links.new(a.outputs['Color'], em.inputs[0]); em.inputs[1].default_value = e; nt.links.new(em.outputs[0], nt.nodes.get('Material Output').inputs[0]); return m
sw = lambda A: np.stack([A[:, 0], -A[:, 2], A[:, 1]], -1)
def sphere(n=48):
    u = np.linspace(0, math.pi, n); v = np.linspace(0, 2*math.pi, 2*n, endpoint=False); U, W = np.meshgrid(u, v, indexing='ij')
    P = np.stack([np.sin(U)*np.cos(W), np.sin(U)*np.sin(W), np.cos(U)], -1).reshape(-1, 3); F = []
    for i in range(n-1):
        for j in range(2*n): a = i*2*n+j; c = i*2*n+(j+1) % (2*n); F.append((a, a+2*n, c+2*n, c))
    return P, np.array(F)
SP, SF = sphere(90)
for it in job['meshes']:
    d = np.load(it['file']); a = math.radians(it.get('yaw', 0)); k = it.get('scale', 1); x, y, z = it.get('pos', (0, 0, 0))
    M = Matrix.Translation(b((x, y, z))) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Diagonal((k, k, k, 1))
    if it.get('flip'): M = Matrix.Translation(b((x, y, z))) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Diagonal((-k, k, k, 1))
    base = {'wet': wet, 'glow': glow(it.get('glow', 2))}.get(it.get('mat'), fur); mm = hazy(it['haze'], base) if 'haze' in it else base
    add('m', sw(d['V']), d['F'], d['C']*np.array(it.get('tint', (1, 1, 1))), sw(d['N']), mm, M)
    for e in json.loads(str(d['eyes'])):
        c, l, up = (np.array(e[q]) for q in ('c', 'look', 'up')); P = SP.copy(); cs = P @ l; side = np.cross(up, l); side /= np.linalg.norm(side); up2 = np.cross(l, side)
        ph = np.sqrt(np.clip(1-cs**2, 0, 1)); ir = (cs > 0) & (ph < .78); col = np.tile(np.array(e['sclera'])**2.2, (len(P), 1))
        iris = np.array(e['iris'])**2.2; shade = np.clip(1.15-.9*(P @ up2), .35, 1.7); col[ir] = iris*shade[ir, None]
        rim = (cs > 0) & (ph >= .68) & (ph < .80); col[rim] = iris*.12
        if e['pupil'] == 'slit': pu = (cs > 0) & ((P @ side)**2/.12**2+(P @ up2)**2/.62**2 < 1)
        elif e['pupil'] == 'oval': pu = (cs > 0) & ((P @ side)**2/(e['psize']*.62)**2+(P @ up2)**2/e['psize']**2 < 1)
        elif e['pupil'] == 'bar': pu = (cs > 0) & ((P @ side)**2/.5**2+(P @ up2)**2/.2**2 < 1)
        else: pu = (cs > 0) & (ph < e['psize'])
        col[pu] = .004
        g = e.get('shine', 0); hl = np.hypot(P @ side*1.0-.26, P @ up2-.34) < (g or .15); hl |= np.hypot(P @ side+.26, P @ up2+.30) < g*.42; col[hl & (cs > 0)] = 1.0
        add('eye', sw(P*e['r']+c), SF[:, ::-1], col, None, wet, M)
def light(kind, pos, tgt, energy, color, size=2.0):
    L = bpy.data.lights.new(kind, kind); L.energy = energy; L.color = color
    if kind == 'AREA': L.size = size
    if kind == 'SUN': L.angle = math.radians(size)
    o = bpy.data.objects.new('l', L); sc.collection.objects.link(o); o.location = b(pos); o.rotation_euler = (b(tgt)-b(pos)).to_track_quat('-Z', 'Y').to_euler()
for l in job['lights']: light(*l)
for l in job.get('points', []): light('POINT', l[0], [0, 0, 0], l[1], l[2])
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']
amb = job.get('ambient', [[.35, .42, .55], .8]); bg.inputs[0].default_value = (*amb[0], 1); bg.inputs[1].default_value = amb[1]
if job.get('ground', True):
    s = 40; V = np.array([[-s, -s, 0], [s, -s, 0], [s, s, 0], [-s, s, 0]], float); g = add('g', V, np.array([[0, 1, 2, 3]]), np.ones((4, 3))*.5)
    g.is_shadow_catcher = True
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
c = job['cam']; co.location = b(c['pos']); co.rotation_euler = (b(c['at'])-b(c['pos'])).to_track_quat('-Z', 'Y').to_euler()
cam.sensor_fit = 'VERTICAL'; cam.angle = math.radians(c.get('fov', 28))
if 'ortho' in c: cam.type = 'ORTHO'; cam.ortho_scale = c['ortho']
sc.render.filepath = job['out']; bpy.ops.render.render(write_still=True)
