// A sound too low to hear, running along the ground to both sides: flat arcs one inside the other.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(0.62, 0.86, 0.96, 1.0);
uniform vec4 color_two : source_color = vec4(0.10, 0.30, 0.62, 1.0);
uniform float progress = 0.0;
uniform float arcs = 3.0;
// Thickness of the first arc as a share of the way.
uniform float thickness = 0.085;

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	// Arcs bulge outward at the ground and lean back toward the top.
	float r = length(p * vec2(1.0, 0.62));
	float low = smoothstep(1.0, 0.25, p.y);
	float front = pow(progress, 0.7) * 1.35;
	float alpha = 0.0;
	float light = 0.0;
	for (float i = 0.0; i < arcs; i += 1.0) {
		float at = front - 0.15 * i;
		float gone = smoothstep(0.60, 1.0, at);
		float thick = thickness * (1.0 - 0.22 * i) * sqrt(low) * (1.0 - gone) * smoothstep(0.02, 0.14, at);
		float away = abs(r - at) + 0.006 * sin(p.y * 26.0 + i * 2.0);
		alpha = max(alpha, smoothstep(thick, thick - 0.010, away) * step(0.006, thick));
		light = max(light, smoothstep(thick * 0.58, thick * 0.58 - 0.010, away) * step(0.006, thick));
	}
	ALBEDO = mix(color_two.rgb, color.rgb, light);
	ALPHA = color.a * alpha * smoothstep(0.0, 0.05, 1.0 - p.y);
}
