shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// UV follows each pool; its surface stays level and only the soft sky sheen moves.
uniform bool vent = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = length(p * vec2(1.0, 0.96));
	edge += 0.041 * sin(6.0 * p.x + 4.9 * p.y) + 0.022 * sin(11.0 * p.y - 8.0 * p.x);
	vec3 deep = mix(vec3(0.29, 0.53, 0.55), vec3(0.22, 0.57, 0.60), float(vent));
	vec3 shelf = mix(vec3(0.46, 0.66, 0.65), vec3(0.40, 0.71, 0.69), float(vent));
	vec3 c = mix(deep, shelf, smoothstep(0.25, 0.92, edge));
	float stria = sin(26.0 * p.y + 1.8 * sin(p.x * 4.0 + p.y * 3.0));
	float sweep = sin(8.5 * p.y - TIME * 0.48 + sin(p.x * 3.0));
	float scatter = smoothstep(-0.5, 0.85, sin(p.x * 5.0 - p.y * 7.0 + TIME * 0.16));
	float sheen = smoothstep(0.22, 0.95, stria * 0.6 + sweep * 0.4) * scatter;
	c = mix(c, vec3(0.71, 0.81, 0.77), sheen * 0.28);
	float shore = smoothstep(0.87, 0.95, edge) * (1.0 - smoothstep(0.95, 1.0, edge));
	c = mix(c, vec3(0.74, 0.76, 0.62), shore * 0.78);
	if (vent) {
		ALPHA = 0.83 * (1.0 - smoothstep(0.92, 1.01, edge));
	} else {
		ALPHA = 1.0;
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
