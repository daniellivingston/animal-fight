shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A lightning bolt from the sign's corner of the quad along the scaffold. A new
// shape every few frames, by [step_now].

uniform vec3 tint : source_color = vec3(1.0, 0.45, 0.85);
uniform float step_now = 0.0;

float hash(float n) {
	return fract(sin(n * 91.7 + step_now * 7.31) * 43758.5453);
}

float jag(float x, float cells, float seed) {
	float i = floor(x * cells);
	float f = fract(x * cells);
	return mix(hash(i + seed), hash(i + 1.0 + seed), f) - 0.5;
}

void fragment() {
	float light = 0.0;
	for (int k = 0; k < 3; k++) {
		float seed = float(k) * 17.0;
		// Down from the sign (right edge), then along the boards.
		float path = mix(0.80, 0.14, smoothstep(0.0, 0.32, 1.0 - UV.x));
		float y = path + 0.20 * jag(UV.x, 9.0, seed) + 0.09 * jag(UV.x, 27.0, seed + 5.0);
		float d = abs(1.0 - UV.y - y);
		light += 0.010 / (d + 0.006) * (k == 0 ? 1.0 : 0.45);
	}
	float ends = smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.97, UV.x) * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	ALBEDO = tint * light + vec3(max(light - 0.9, 0.0));
	ALPHA = clamp(light, 0.0, 1.0) * ends;
}
