shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 paint;

void vertex() {
	float along = fract(TIME * 0.033 + 0.39);
	float phase = INSTANCE_CUSTOM.x * 7.0;
	float flight = TIME * 1.32 + phase;
	float flap = (0.35 + 0.65 * smoothstep(0.0, 0.76, sin(flight))) * sin(flight * 4.2);
	VERTEX.y += pow(abs(VERTEX.z), 1.3) * flap;
	float bank = 0.48 + 0.17 * sin(flight * 0.37);
	VERTEX.yz = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * VERTEX.yz;
	VERTEX *= smoothstep(0.0, 0.05, along) * (1.0 - smoothstep(0.95, 1.0, along));
	// The flock crosses the treeline well behind the fighters, with no abrupt turns.
	VERTEX.x += mix(-41.0, 41.0, along) / INSTANCE_CUSTOM.y;
	VERTEX.y += 0.58 * sin(TAU * along * 2.0 + phase * 0.11) + 0.15 * sin(flight);
	paint = mix(COLOR.rgb, vec3(0.53, 0.58, 0.65), 0.38);
}

void fragment() {
	vec3 c = paint;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
