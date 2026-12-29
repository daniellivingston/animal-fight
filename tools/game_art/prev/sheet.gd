extends Node3D
## Reads job.json: {glb, albedo, normal, cols, cell:[w,h], yaw, shots:[{anim, frame, boxes:[[x,y,r,grab]]}], out}
func _ready() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(job.glb, st)
	var mat := StandardMaterial3D.new(); mat.albedo_texture = _tex(job.albedo); mat.normal_enabled = true; mat.normal_texture = _tex(job.normal); mat.roughness = 0.85; mat.metallic_specular = 0.25; mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	var cols := int(job.cols); var cw: float = job.cell[0]; var ch: float = job.cell[1]; var shots: Array = job.shots; var rows := ceili(shots.size() / float(cols))
	for i in shots.size():
		var s: Dictionary = shots[i]; var n := doc.generate_scene(st, 60) as Node3D; add_child(n)
		n.position = Vector3((i % cols) * cw, -(i / cols) * ch, 0); n.rotation.y = -deg_to_rad(job.yaw)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = mat; m.extra_cull_margin = 10
		var p := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		p.play(s.anim); p.seek(s.frame / 60.0, true); p.pause()
		for b: Array in s.get("boxes", []):
			var mi := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = b[2] / 10.0; sp.height = b[2] / 5.0; mi.mesh = sp; var bm := StandardMaterial3D.new(); bm.transparency = 1; bm.shading_mode = 0; bm.no_depth_test = true; bm.albedo_color = Color(0.2, 0.6, 1, 0.28) if b[3] else Color(1, 0.1, 0.1, 0.28); mi.material_override = bm; add_child(mi); mi.position = n.position + Vector3(b[0] / 10.0, b[1] / 10.0, 0)
		var g := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(cw * 0.96, 0.01, 1.6); g.mesh = q; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.45, 0.5, 0.42); g.material_override = gm; add_child(g); g.position = n.position + Vector3(0, -0.005, 0)
		var l := Label3D.new(); l.text = "%s %d" % [s.anim, s.frame]; l.font_size = 40; l.pixel_size = 0.0055; l.no_depth_test = true; add_child(l); l.position = n.position + Vector3(-cw * 0.2, ch - 0.55, 0.9)
	for l: Array in [[Vector3(-45, 35, 0), 1.25, Color(1, 0.92, 0.78), true], [Vector3(-25, 205, 0), 0.9, Color(0.5, 0.75, 1), false], [Vector3(-15, 160, 0), 0.5, Color(1, 0.8, 0.5), false]]:
		var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_energy = l[1]; d.light_color = l[2]; d.shadow_enabled = l[3]; add_child(d)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.62, 0.68, 0.58); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.6, 0.7, 0.8); e.environment.ambient_light_energy = 0.75; add_child(e)
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; var W := cols * cw; var H := rows * ch; cam.size = maxf(H, W * 1200.0 / 1920.0); cam.position = Vector3((cols - 1) * cw / 2.0, -(rows - 1) * ch / 2.0 + ch / 2.0 - 0.15, 20); cam.rotation_degrees.x = 0; cam.far = 60; cam.make_current()
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(job.out); get_tree().quit()
func _tex(p: String) -> Texture2D: var i := Image.load_from_file(p); i.generate_mipmaps(); return ImageTexture.create_from_image(i)
