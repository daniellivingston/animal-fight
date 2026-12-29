// A propeller that used to be a tail.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(0.93, 0.62, 0.60, 1.0);
uniform float progress = 0.0;
uniform float turns = 11.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = fract(atan(p.y, p.x) / TAU * 2.0 + progress * turns);
	float blur = 0.22 + 0.55 * smoothstep(0.35, 1.0, a);
	ALBEDO = color.rgb * (0.85 + 0.3 * a);
	ALPHA = color.a * blur * smoothstep(1.0, 0.96, r) * smoothstep(0.04, 0.30, r) * smoothstep(0.0, 0.08, progress) * smoothstep(1.0, 0.90, progress);
}
