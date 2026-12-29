// A star of rays opening behind someone.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 color_two : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform float progress = 0.0;
uniform float rays = 14.0;
uniform float hole = 0.0;
// Share of the time it takes to open, and to close at the end.
uniform float opening = 0.25;
uniform float closing = 0.25;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU * rays + progress * 1.5;
	float open = smoothstep(0.0, opening, progress);
	float edge = open * mix(0.52, 1.0, smoothstep(0.62, 0.0, abs(fract(a) - 0.5) * 2.0));
	float inner = smoothstep(edge * 0.55, edge * 0.5, r);
	ALBEDO = mix(color.rgb, color_two.rgb, inner);
	ALPHA = color.a * smoothstep(edge, edge - 0.02, r) * smoothstep(hole - 0.02, hole, r) * smoothstep(1.0, 1.0 - closing, progress);
}
