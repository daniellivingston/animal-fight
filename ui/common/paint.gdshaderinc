// The brush that all painted backdrops share.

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

vec3 strokes(vec3 color, vec2 p) {
	vec2 q = vec2(p.x * 0.86 + p.y * 0.5, p.y * 0.86 - p.x * 0.5);
	q.y += noise(q * 1.7) * 0.35;
	float broad = noise(q * vec2(1.6, 11.0) + 7.0);
	float bristles = noise(q * vec2(4.0, 70.0));
	float tone = floor(broad * 5.0 + bristles * 1.1) / 5.0;
	return mix(color * color * 0.42, color * 0.98, tone);
}

// Beams that fan out from the origin of d, 0 or 1 with brushed edges. turned is in beams.
float beams(vec2 d, float count, float turned) {
	float around = atan(d.y, d.x) / 6.2831853 * count + turned + (noise(d * 9.0) - 0.5) * 0.16;
	return smoothstep(0.44, 0.54, abs(fract(around) - 0.5) * 2.0);
}
