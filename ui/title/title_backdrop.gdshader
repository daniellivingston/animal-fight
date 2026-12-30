shader_type canvas_item;
// Near black, with a warm glow in broad brush strokes behind the tiger, a cold one
// behind the eagle and a little red under the 2.

uniform vec2 size = vec2(1280.0, 720.0);
uniform float left = 1.0;
uniform float right = 1.0;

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

float glow(vec2 p, vec2 at, vec2 reach) {
	vec2 q = (p - at) / reach;
	return exp(-dot(q, q));
}

void fragment() {
	// From the middle of the screen, in canvas units.
	vec2 p = (UV - 0.5) * size;
	vec2 q = vec2(p.x * 0.86 + p.y * 0.5, p.y * 0.86 - p.x * 0.5) / 720.0;
	q.y += noise(q * 1.7 + 3.0) * 0.35;
	float strokes = 0.45 + 0.75 * noise(q * vec2(1.6, 11.0) + 7.0) + 0.2 * noise(q * vec2(4.0, 70.0));
	vec3 color = vec3(0.30, 0.105, 0.022) * glow(p, vec2(-400.0, -130.0), vec2(400.0, 330.0)) * left;
	color += vec3(0.055, 0.118, 0.19) * glow(p, vec2(440.0, -170.0), vec2(390.0, 290.0)) * right;
	color += vec3(0.14, 0.022, 0.006) * glow(p, vec2(230.0, 190.0), vec2(330.0, 150.0)) * min(left, right);
	color *= strokes;
	// Dithered, because dark gradients show their steps.
	color += (hash(UV * size * 2.0) - 0.5) / 160.0;
	COLOR = vec4(max(color, 0.0) + vec3(0.008, 0.008, 0.011), 1.0);
}
