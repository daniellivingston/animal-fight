shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Rushing water on an upright quad: a geyser's jet or a flood in a gorge.
// It fills the quad from below up to [level].

uniform vec3 deep : source_color = vec3(0.1, 0.5, 0.55);
uniform vec3 light : source_color = vec3(0.6, 0.9, 0.9);
uniform vec3 foam : source_color = vec3(1.0);
uniform float level = 0.5;
uniform float speed = 2.0;
// Streaks across the quad.
uniform float streaks = 5.0;
// 1: soft, ragged sides (a jet). 0: fills the quad to its sides.
uniform float jet = 0.0;
uniform float opacity = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * speed;
	float n = noise(vec2(UV.x * streaks * 2.0, y * 3.0 - t)) * 0.6 + noise(vec2(UV.x * streaks * 5.0, y * 7.0 - t * 1.7)) * 0.4;
	float crest = level - 0.05 * noise(vec2(UV.x * 7.0 + t * 0.8, t)) - 0.02;
	if (y > crest) {
		discard;
	}
	float side = 1.0;
	if (jet > 0.0) {
		float spread = mix(0.55, 1.0, smoothstep(0.0, 1.0, y / max(level, 0.01)));
		float edge = abs(UV.x - 0.5) * 2.0 / spread;
		side = 1.0 - smoothstep(0.55, 1.0, edge + (n - 0.5) * 0.5);
	}
	vec3 c = mix(deep, light, smoothstep(0.3, 0.75, n));
	c = mix(c, foam, smoothstep(0.62, 0.8, n) * 0.8);
	c = mix(c, foam, smoothstep(0.10, 0.0, crest - y));
	ALBEDO = c;
	ALPHA = opacity * side;
}
