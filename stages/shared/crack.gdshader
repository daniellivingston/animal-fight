shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Cracks spreading over the ice, on a quad lying just above it.

uniform float open = 0.0;
uniform vec3 color : source_color = vec3(0.05, 0.16, 0.42);

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * vec2(5.0, 5.0);
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 q = cell + vec2(float(x), float(y));
			float d = length(q + hash2(q) - p);
			if (d < first) {
				second = first;
				first = d;
			} else if (d < second) {
				second = d;
			}
		}
	}
	float away = length((UV - 0.5) * vec2(2.0, 1.2));
	float spread = smoothstep(open * 1.3, open * 1.3 - 0.25, away);
	float line = 1.0 - smoothstep(0.02 + 0.05 * open, 0.06 + 0.09 * open, second - first);
	ALBEDO = color;
	ALPHA = line * spread * 0.9;
}
