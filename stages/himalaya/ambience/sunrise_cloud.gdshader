shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec3 light = vec3(0.98, 0.84, 0.84);
uniform vec3 shade = vec3(0.70, 0.71, 0.85);
uniform float opacity : hint_range(0.0, 1.0) = 0.62;
uniform float phase = 0.0;

void vertex() {
	VERTEX.x += 0.63 * sin(TIME * 0.047 + phase);
}

// Long, stacked lenticular shapes with warm lips and violet folds underneath.
vec2 lens(vec2 p, vec2 center, vec2 radius) {
	vec2 q = (p - center) / radius;
	float d = length(q);
	float lip = (1.0 - smoothstep(0.03, 0.62, abs(q.y + 0.48))) * (1.0 - smoothstep(0.38, 0.91, d));
	return vec2(1.0 - smoothstep(0.68, 1.0, d), lip);
}

void fragment() {
	vec2 p = UV;
	p.y += 0.022 * sin(p.x * 27.0 + phase) + 0.011 * sin(p.x * 59.0 + phase);
	vec2 lower = lens(p, vec2(0.56, 0.64), vec2(0.435, 0.28));
	vec2 middle = lens(p, vec2(0.48, 0.49), vec2(0.475, 0.25));
	vec2 upper = lens(p, vec2(0.42, 0.32), vec2(0.335, 0.23));
	float thickness = max(upper.x, max(middle.x, lower.x * 0.77));
	float rim = max(upper.y, max(middle.y * 0.72, lower.y * 0.50));
	float brush = 0.025 * sin(p.x * 140.0 + p.y * 32.0 + phase) * sin(p.y * 57.0);
	float glaze = clamp(0.18 + rim * 0.59 + (1.0 - p.y) * 0.28 + brush, 0.0, 1.0);
	vec3 c = mix(shade, light, glaze);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = thickness * opacity;
}
