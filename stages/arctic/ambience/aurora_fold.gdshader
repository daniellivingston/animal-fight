shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

void fragment() {
	vec2 p = UV;
	float t = TIME * 0.068;
	float pleats = 0.64 + 0.18 * sin(p.x * 169.0 + 4.0 * sin(p.x * 19.0 - t));
	pleats += 0.09 * sin(p.x * 281.0 - t * 1.3);
	float hem = 0.19 + 0.039 * sin(p.x * 33.0 + t) + 0.025 * sin(p.x * 66.0 - t * 0.9);
	float height = p.y - hem;
	float fringe = smoothstep(-0.07, 0.04, height) * (1.0 - smoothstep(0.07, 0.66, height));
	float edge = smoothstep(0.02, 0.22, p.x) * (1.0 - smoothstep(0.79, 0.98, p.x));
	vec3 c = mix(vec3(0.53, 0.80, 0.75), vec3(0.50, 0.44, 0.71), smoothstep(0.0, 0.65, height));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = 0.40 * fringe * edge * pleats;
}
