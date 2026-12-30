// Dust thrown up along the ground, running out from the middle to both sides (or, one_sided, from the left).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(0.95, 0.88, 0.72, 1.0);
uniform vec4 color_two : source_color = vec4(0.60, 0.46, 0.32, 1.0);
uniform float progress = 0.0;
// Puffs on each side.
uniform float lumps = 13.0;
// Width of the crest as a share of the way.
uniform float crest = 0.16;
uniform float one_sided = 0.0;
// Length of one side of the quad over its height.
uniform float aspect = 3.0;

float random(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	float x = mix((UV.x - 0.5) * 2.0, UV.x, one_sided);
	vec2 at = vec2(abs(x) * aspect, 1.0 - UV.y);
	float front = pow(progress, 0.6) * 1.05;
	float side = x < 0.0 ? 57.0 : 0.0;
	float alpha = 0.0;
	vec3 paint = color.rgb;
	// Two rows of round puffs: each is thrown up as the front passes, swells and sinks away.
	for (int row = 0; row < 2; row++) {
		float near = floor(at.x / aspect * lumps + 0.5 * float(row));
		for (int i = -2; i <= 2; i++) {
			float cell = near + float(i);
			float seed = cell + side + 131.0 * float(row);
			float place = (cell + 0.5 - 0.5 * float(row) + 0.7 * (random(seed) - 0.5)) / lumps;
			float age = (front - place) / (crest * 2.2);
			if (place < 0.0 || place > 0.97 || age <= 0.0 || age >= 1.0) {
				continue;
			}
			float big = (0.13 + 0.17 * random(seed + 3.0)) * mix(1.15, 0.75, place);
			float r = big * smoothstep(0.0, 0.25, age) * smoothstep(1.0, 0.45, age);
			vec2 middle = vec2(place * aspect, (0.06 + 0.62 * random(seed + 7.0) * (1.0 - 0.45 * place)) * 4.0 * age * (1.0 - age));
			vec2 d = at - middle;
			float wobble = 1.0 + 0.10 * sin(atan(d.y, d.x) * 5.0 + seed) + 0.05 * sin(atan(d.y, d.x) * 11.0 - seed);
			float reach = length(d) / max(r * wobble, 0.0001);
			if (reach < 1.0) {
				// Lit from above: a light cap, the body, and a dark foot.
				float light = (d.y - 0.35 * d.x) / r + 0.25 * (random(seed + 5.0) - 0.5);
				vec3 tone = mix(color_two.rgb, mix(color.rgb, color_two.rgb, 0.45), smoothstep(-0.50, -0.36, light));
				paint = mix(tone, color.rgb, smoothstep(0.02, 0.16, light));
				alpha = 1.0;
			}
		}
	}
	ALBEDO = paint;
	ALPHA = color.a * alpha * smoothstep(0.0, 0.03, UV.y);
}
