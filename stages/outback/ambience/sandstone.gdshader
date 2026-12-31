shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 paint_position;

void vertex() {
	paint_position = VERTEX;
}

void fragment() {
	// Built-up paint on the cliff cuts. Bird, bark and foliage vertices carry no strata weight.
	vec3 p = paint_position;
	float bed = p.y + 0.035 * p.x + sin(p.x * 1.7 + p.z * 0.9) * 0.029;
	float seam = sin(18.0 * bed + 0.65 * sin(p.x * 0.8 - p.z));
	float iron = smoothstep(0.52, 0.91, seam) * (0.63 + 0.37 * sin(p.x * 3.2 + p.y * 0.7));
	float chalk = smoothstep(0.55, 0.86, -seam) * (0.64 + 0.36 * sin(p.z * 3.8 + p.x * 1.4));
	float wash = sin(p.y * 5.9 + p.x * 1.1) * sin(p.x * 1.4 + p.z * 3.1);
	vec3 c = clamp(COLOR.rgb + COLOR.a * (chalk * vec3(0.032, 0.026, 0.014)
		- iron * vec3(0.046, 0.043, 0.030) + wash * vec3(0.018, 0.016, 0.009)), vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
