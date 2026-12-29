// Speed lines trailing behind (to the left of) whoever dashes to the right.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0, 0.86, 0.45, 1.0);
uniform vec4 color_two : source_color = vec4(0.36, 0.20, 0.10, 1.0);
uniform float progress = 0.0;

void fragment() {
	float row = UV.y * 9.0;
	float id = floor(row);
	float jitter = fract(sin(id * 12.9898) * 43758.5453);
	float tail = 0.15 + 0.55 * jitter * (1.0 - progress);
	float line = smoothstep(0.5, 0.18, abs(fract(row) - 0.5) / max(UV.x, 0.05)) * smoothstep(tail, tail + 0.35, UV.x) * smoothstep(1.0, 0.9, UV.x);
	ALBEDO = mix(color_two.rgb, color.rgb, step(0.5, fract(id * 0.5)));
	ALPHA = color.a * line * smoothstep(0.0, 0.5, 0.5 - abs(UV.y - 0.5)) * smoothstep(1.0, 0.7, progress);
}
