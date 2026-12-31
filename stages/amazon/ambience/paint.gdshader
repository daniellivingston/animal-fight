shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	// UV.x is zero on the plants and body, and one on the hinged wings.
	float phase = TIME * 3.0 + MODEL_MATRIX[3].x;
	float flap = 0.30 + sin(phase * 8.0) * (0.54 + 0.28 * sin(phase));
	VERTEX.y += UV.x * abs(VERTEX.z) * sin(flap);
	VERTEX.z *= mix(1.0, cos(flap), UV.x);
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
