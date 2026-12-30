shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;

void vertex() {
	vec3 view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	// Expand the back faces in view space so the stroke stays legible as the camera zooms.
	float width = clamp(0.0080 * -view_position.z / PROJECTION_MATRIX[1][1], 0.006, 0.08);
	view_position.xy += view_normal.xy * width;
	view_position.z -= 0.5 * width;
	POSITION = PROJECTION_MATRIX * vec4(view_position, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.0);
	// Draw with transparent effects so the outline doesn't appear in shadow maps.
	ALPHA = 1.0;
}
