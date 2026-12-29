// Something spinning too fast to see: tapered streaks chasing each other around the middle.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.30, 1.0);
uniform vec4 color_two : source_color = vec4(0.20, 0.19, 0.26, 1.0);
uniform float progress = 0.0;
uniform float turns = 9.0;
uniform float streaks = 3.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU + progress * turns;
	float alpha = 0.0;
	vec3 paint = color.rgb;
	for (int i = 0; i < 3; i++) {
		float at = 0.94 - 0.17 * float(i);
		float t = fract(a * (1.0 + 0.0 * float(i)) * streaks + float(i) * 0.37);
		float one = smoothstep(0.045 * t, 0.045 * t - 0.02, abs(r - at)) * smoothstep(0.0, 0.35, t) * step(t, 0.97);
		if (one > alpha) {
			alpha = one;
			paint = i == 1 ? color_two.rgb : color.rgb;
		}
	}
	ALBEDO = paint;
	ALPHA = alpha * 0.9 * smoothstep(0.0, 0.12, progress) * smoothstep(1.0, 0.86, progress);
}
