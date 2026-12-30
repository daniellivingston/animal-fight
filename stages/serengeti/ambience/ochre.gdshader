shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 brush_position;

void vertex() {
	// In the grass mesh, alpha measures flex above a rooted stem. It isn't opacity.
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float breeze = 0.65 * sin(TIME * 1.6 + p.x * 0.75 + p.z * 0.3)
		+ 0.35 * sin(TIME * 2.7 + p.x * 1.4);
	brush_position = VERTEX;
	VERTEX.xz += vec2(0.085, 0.034) * breeze * COLOR.a;
}

void fragment() {
	// Scumble the granite flakes at the deck's back edge, leaving the small birds flat-painted.
	vec3 p = brush_position;
	float granite = step(2.0, abs(p.z)) * (1.0 - smoothstep(4.0, 5.0, abs(p.z)));
	float brush = sin(18.0 * p.x + 5.0 * p.y + 4.0 * sin(9.0 * p.z + p.y));
	float wash = sin(4.6 * p.x - 9.0 * p.y) * sin(8.5 * p.z + p.x);
	vec3 c = clamp(COLOR.rgb + granite * (brush * 0.007 + wash * 0.023) * vec3(1.0, 0.85, 0.66),
		vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
