// The rings of a bark: arcs that run from the left edge of the quad to the right.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0, 0.97, 0.86, 1.0);
uniform vec4 edge_color : source_color = vec4(0.22, 0.36, 0.62, 1.0);
uniform float progress = 0.0;
uniform float half_angle = 0.62;

void fragment() {
	vec2 p = vec2(UV.x, 0.5 - UV.y);
	float r = length(p);
	float a = abs(atan(p.y, p.x)) / half_angle;
	// Three arcs, one behind the other, each thickest in the middle. The first arrives halfway through.
	float alpha = 0.0;
	float light = 0.0;
	for (int i = 0; i < 3; i++) {
		float at = progress * 1.9 - 0.17 * float(i);
		float gone = smoothstep(0.62 + 0.1 * float(i), 1.0, at);
		float thick = (0.052 - 0.010 * float(i)) * sqrt(max(1.0 - a * a, 0.0)) * (1.0 - gone) * smoothstep(0.05, 0.16, at);
		float away = abs(r - at);
		alpha = max(alpha, smoothstep(thick, thick - 0.006, away) * step(0.004, thick));
		light = max(light, smoothstep(thick * 0.62, thick * 0.62 - 0.006, away) * step(0.004, thick));
	}
	ALBEDO = mix(edge_color.rgb, color.rgb, light);
	ALPHA = color.a * alpha * step(r, 1.0);
}
