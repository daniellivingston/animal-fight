shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Shafts of light on one big quad, fanning out from the sun's corner.

uniform vec3 tint : source_color = vec3(1.0, 0.91, 0.66);
uniform float strength = 0.22;
// Where the shafts come from, in the quad's UV.
uniform vec2 origin = vec2(0.24, -0.35);

void fragment() {
	vec2 d = (UV - origin) * vec2(1.6, 1.0);
	float angle = atan(d.x, d.y);
	float t = TIME * 0.05;
	float shafts = 0.5 + 0.5 * sin(angle * 19.0 + t * 1.7);
	shafts *= 0.55 + 0.45 * sin(angle * 43.0 - t * 2.3 + 1.0);
	shafts = smoothstep(0.35, 0.95, shafts);
	float across = smoothstep(-0.75, -0.2, angle) * (1.0 - smoothstep(0.75, 1.15, angle));
	float along = smoothstep(0.25, 0.55, length(d)) * (1.0 - smoothstep(0.75, 1.45, length(d)));
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x) * smoothstep(1.0, 0.75, UV.y);
	ALBEDO = tint;
	ALPHA = strength * shafts * across * along * edge;
}
