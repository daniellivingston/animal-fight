shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

uniform int side = 1;
uniform float phase = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool locked = false;

void fragment() {
	float x = side > 0 ? UV.x : 1.0 - UV.x;
	float y = UV.y;
	// Hoarfrost on the lip and a frosted diamond above the outermost metre.
	float edge = smoothstep(0.03, 0.12, x) * (1.0 - smoothstep(0.91, 0.99, x));
	float tooth = abs(fract(x * 10.0 + 0.17) - 0.5);
	float crack = 0.80 + tooth * (0.10 + 0.07 * sin(x * 9.0)) + 0.026 * sin(x * 35.0);
	float fracture = (1.0 - smoothstep(0.01, 0.044, abs(y - crack))) * edge;
	float frost = (1.0 - smoothstep(0.01, 0.15, abs(y - crack))) * edge;
	vec2 tip = (vec2(x, y) - vec2(0.78, 0.46)) / vec2(0.085, 0.24);
	float diamond = abs(tip.x) + abs(tip.y);
	float silhouette = 1.0 - smoothstep(0.96, 1.06, diamond);
	float inside = 1.0 - smoothstep(0.70, 0.82, diamond);
	float filled = smoothstep(0.80 - 1.60 * progress, 0.86 - 1.60 * progress, tip.y);
	float pulse = 0.82 + 0.18 * sin(8.0 * phase);
	vec3 light = locked ? vec3(1.0, 0.72, 0.30) : vec3(0.58, 0.94, 1.0);
	vec3 ink = vec3(0.13, 0.24, 0.42);
	vec3 frost_color = mix(ink, light, fracture);
	vec3 marker = mix(light, ink, inside * (1.0 - max(filled, float(locked)) * 0.78));
	vec3 color = mix(frost_color, marker, silhouette);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	ALPHA = max(frost * pulse, silhouette * max(pulse, float(locked)));
}
