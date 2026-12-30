// A small cloud of painted puffs that churn about: dust on its way, or a smell that stays.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(0.95, 0.88, 0.72, 1.0);
uniform vec4 color_two : source_color = vec4(0.60, 0.46, 0.32, 1.0);
uniform float progress = 0.0;
// How often the puffs go round in a lifetime (negative: the other way).
uniform float turns = 2.0;
uniform float puffs = 9.0;
// Share of the lifetime it takes to billow up and to thin out.
uniform float opening = 0.10;
uniform float closing = 0.25;
// Height over width.
uniform float squash = 1.0;

float random(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 at = (vec2(UV.x, 1.0 - UV.y) - 0.5) * 2.0;
	at.y /= squash;
	float size = smoothstep(0.0, opening, progress) * smoothstep(1.0, 1.0 - closing, progress);
	float alpha = 0.0;
	vec3 paint = color.rgb;
	for (float i = 0.0; i < puffs; i += 1.0) {
		float seed = i * 7.0 + 3.0;
		float angle = TAU * (i / puffs + turns * progress * (0.6 + 0.8 * random(seed)));
		float away = 0.30 + 0.28 * random(seed + 1.0) + 0.06 * sin(angle * 2.0 + seed);
		float r = (0.24 + 0.14 * random(seed + 2.0)) * size * (1.0 + 0.12 * sin(angle * 3.0 + seed));
		if (i < 0.5) {
			// One in the middle, behind the others.
			away = 0.04;
			r *= 1.6;
		}
		vec2 d = at - vec2(cos(angle), sin(angle)) * away * mix(0.5, 1.0, size);
		float wobble = 1.0 + 0.09 * sin(atan(d.y, d.x) * 5.0 + seed) + 0.05 * sin(atan(d.y, d.x) * 11.0 - seed);
		if (length(d) < r * wobble) {
			// Lit from the upper left: round patches of light on round puffs, darker toward the foot of the cloud.
			float shade = length(d / max(r, 0.001) - vec2(-0.30, 0.42)) - 0.22 * at.y + 0.10 * sin(atan(d.y, d.x) * 4.0 + seed);
			vec3 middle = mix(color.rgb, color_two.rgb, 0.40);
			paint = mix(color.rgb, middle, smoothstep(0.62, 0.78, shade));
			paint = mix(paint, color_two.rgb, smoothstep(1.12, 1.30, shade));
			alpha = 1.0;
		}
	}
	ALBEDO = paint;
	ALPHA = color.a * alpha;
}
