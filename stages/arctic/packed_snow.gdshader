shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform bool refreezing = false;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

float fleck(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 center = abs(UV * 2.0 - 1.0);
	float edge = max(center.x, center.y * (0.96 + 0.04 * sin(UV.x * 26.0)));
	float grain = fleck(floor(UV * vec2(40.0, 32.0)));
	float streak = 0.5 + 0.5 * sin(UV.y * 25.0 + sin(UV.x * 8.0) * 0.7);
	vec3 c = mix(vec3(0.64, 0.76, 0.86), vec3(0.96, 0.98, 1.0), 0.32 * grain + 0.56 * streak);
	float coverage = 1.0 - smoothstep(0.87, 1.0, edge);
	if (refreezing) {
		float rim = smoothstep(0.52, 0.87, center.x);
		float glitter = smoothstep(0.8, 1.0, grain) * streak;
		c = mix(vec3(0.26, 0.74, 0.95), vec3(0.90, 1.0, 1.0), max(rim * 0.7, glitter));
		coverage *= (0.16 + 0.84 * strength) * max(rim, glitter * 0.7);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = coverage;
}
