// Three claw cuts that open along their length and close again.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.20, 0.22, 0.34, 1.0);
uniform float progress = 0.0;
uniform float cuts = 3.0;
// How far the cuts lean, and how much they bow.
uniform float lean = 0.10;
uniform float bow = 0.16;

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	float opened = smoothstep(0.0, 0.25, progress);
	float closed = smoothstep(0.35, 1.0, progress);
	float alpha = 0.0;
	vec3 paint = edge_color.rgb;
	for (float i = 0.0; i < cuts; i += 1.0) {
		float shift = (i - (cuts - 1.0) * 0.5);
		float x = (at.x - 0.06 * shift - 0.5) / (0.42 - 0.05 * abs(shift)) * 0.5 + 0.5;
		float line = 0.5 + 0.20 * shift + lean * (at.x - 0.5) + bow * (0.25 - (at.x - 0.5) * (at.x - 0.5));
		// Drawn from the right to the left, then drying up the same way.
		float inside = step(1.0 - opened, x) * step(x, 1.0 - closed);
		float thick = 0.075 * sqrt(max(x * (1.0 - x) * 4.0, 0.0)) * (1.0 - 0.6 * closed);
		float away = abs(at.y - line);
		if (inside > 0.5 && away < thick) {
			paint = away < thick * 0.55 ? color.rgb : edge_color.rgb;
			alpha = 1.0;
		}
	}
	ALBEDO = paint;
	ALPHA = alpha * color.a;
}
