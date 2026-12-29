"""blender -b -P lowpoly.py -- in.npz out.npz tris : decimate and unwrap."""
import bpy, sys, numpy as np, math
a = sys.argv[sys.argv.index('--')+1:]; d = np.load(a[0]); V, F = d['V'].astype(np.float32), d['F'].astype(np.int32); n = int(a[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new('m'); me.vertices.add(len(V)); me.vertices.foreach_set('co', V.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index', F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start', np.arange(0, F.size, 3)); me.update(calc_edges=True)
ob = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
if len(F) > n:
    m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = n/len(F); m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d')
me = ob.data; keep = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', keep)
s = ob.modifiers.new('s', 'SMOOTH'); s.factor = .5; s.iterations = int(a[4]) if len(a) > 4 else 14; bpy.ops.object.modifier_apply(modifier='s')      # unwrap a smoothed copy: fewer, larger islands
if len(a) > 5:                                                             # heads get more texels
    hx, hy, hk = map(float, a[5].split(',')); q = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', q); q = q.reshape(-1, 3); c = np.array([hx+.15, hy+.2, 0]); f = np.clip((q[:, 0]-hx)/.12, 0, 1)*np.clip((q[:, 1]-hy)/.12, 0, 1); q += (q-c)*(f*(hk-1))[:, None]; me.vertices.foreach_set('co', q.ravel().astype(np.float32)); me.update()
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris()
bpy.ops.uv.smart_project(angle_limit=math.radians(float(a[3]) if len(a) > 3 else 62), island_margin=.004, area_weight=.6, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.004, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
me = ob.data; me.vertices.foreach_set('co', keep); P = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', P); I = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', I); U = np.empty(len(me.loops)*2, np.float32); me.uv_layers.active.data.foreach_get('uv', U)
np.savez(a[1], P=P.reshape(-1, 3), I=I.reshape(-1, 3), U=U.reshape(-1, 3, 2)); print('LOW', len(I), 'tris', len(P)//3, 'verts')
