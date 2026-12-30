shader_type spatial;
render_mode cull_back, depth_draw_never;
// The patch of ground in the field guide: broad strokes in the animal's colour that
// thin out into the background. They belong to the ground, so running shows.

uniform vec3 paint : source_color = vec3(0.5, 0.4, 0.3);
uniform vec2 middle = vec2(0.0);
uniform float reach = 4.0;

varying vec2 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float strokes = 0.62 * noise(at * vec2(0.9, 5.0) + 40.0) + 0.38 * noise(at * vec2(2.6, 17.0) + 9.0);
	float away = length((at - middle) * vec2(1.0, 1.25)) / reach;
	ALBEDO = paint * (0.55 + 0.75 * strokes);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	ALPHA = 0.92 * smoothstep(1.0, 0.45, away + (strokes - 0.5) * 0.55);
}
