shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ribbons of warm vapor curl upward after the opaque water jet collapses.
uniform float age = 0.0;
uniform float strength = 0.0;

void fragment() {
	float y = 1.0 - UV.y;
	float vapor = 0.0;
	float highlight = 0.0;
	for (int ribbon = 0; ribbon < 3; ribbon++) {
		float i = float(ribbon);
		float flow = y - age * (0.53 + i * 0.055);
		float center = 0.24 + i * 0.26 + 0.1 * sin(flow * 15.0 + i * 2.0);
		float distance = abs(UV.x - center);
		float billow = smoothstep(-0.45, 0.72, sin(flow * 22.0 + i * 2.0));
		float edge = 1.0 - smoothstep(0.023, 0.13, distance);
		float core = 1.0 - smoothstep(0.014, 0.043, distance);
		vapor += edge * (0.19 + 0.32 * billow) + core * billow * 0.27;
		highlight += core * billow;
	}
	float fade = (0.53 + 0.47 * smoothstep(0.0, 0.08, y)) * (1.0 - smoothstep(0.79, 1.0, y));
	vec3 c = mix(vec3(0.46, 0.37, 0.69), vec3(1.0, 0.89, 0.97), min(highlight, 1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = min(vapor, 0.83) * fade * strength;
}
