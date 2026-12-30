shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	float t = TIME * 6.5 + MODEL_MATRIX[3].x;
	// The nose stays still. The body and its broken wake trail the tailbeat.
	float bend = 1.0 - smoothstep(-0.24, 0.17, VERTEX.x);
	VERTEX.z += sin(t + VERTEX.x * 8.0) * bend * 0.075;
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = COLOR.a * (0.90 + 0.10 * sin(TIME * 2.1));
}
