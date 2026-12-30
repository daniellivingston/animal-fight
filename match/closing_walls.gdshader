shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Slanted brush strokes in a warning red, solid at the edge.

const vec3 EDGE = vec3(1.0, 0.85, 0.6);
const vec3 BRIGHT = vec3(0.95, 0.25, 0.12);
const vec3 DEEP = vec3(0.45, 0.05, 0.06);

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	float wobble = 0.12 * sin(UV.x * 2.3 + TIME * 3.0) + 0.08 * sin(UV.x * 5.1 - TIME * 4.0);
	float away = UV.y + wobble;
	float strip = (UV.x + UV.y * 0.7) * 0.8 - TIME * 0.6;
	float bristle = hash(floor(strip * 14.0)) * 0.25;
	vec3 color = mix(DEEP, BRIGHT, smoothstep(0.42, 0.58, fract(strip) * 0.75 + bristle));
	color = mix(EDGE, color, smoothstep(0.12, 0.2, away));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	ALPHA = smoothstep(-0.02, 0.04, away) * mix(0.9, 0.62, smoothstep(0.1, 1.2, away));
}
