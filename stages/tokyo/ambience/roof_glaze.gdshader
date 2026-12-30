shader_type spatial;
render_mode unshaded, shadows_disabled;

// The glazes sit just above the sculpted roofs. Puddle edges and sign colour
// are painted in world metres, independent of the camera and hazard state.
varying vec2 roof;

float pool(vec2 p, vec2 at, vec2 size, float seed) {
	vec2 q = (p - at) / size;
	return length(q) + 0.10 * sin(q.x * 5.0 + q.y * 3.0 + seed) + 0.09 * sin(q.y * 6.0 - q.x * 3.0);
}

void vertex() {
	roof = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float d = 2.0;
	if (roof.x > 8.0) {
		d = min(pool(roof, vec2(10.63, 0.23), vec2(1.30, 1.28), 1.4),
				pool(roof, vec2(11.78, -1.02), vec2(0.52, 0.47), 0.6));
	} else if (roof.x < -8.0) {
		d = min(pool(roof, vec2(-10.12, 0.44), vec2(1.19, 1.02), 0.0),
				pool(roof, vec2(-11.64, 0.79), vec2(0.66, 0.56), 2.1));
	} else {
		d = min(pool(roof, vec2(-3.77, -0.1), vec2(1.27, 1.35), 2.2),
				pool(roof, vec2(3.10, -0.22), vec2(1.67, 1.23), 0.0));
		d = min(d, pool(roof, vec2(-0.57, 0.88), vec2(1.21, 0.61), 1.2));
	}
	float coverage = 1.0 - smoothstep(0.84, 1.03, d);
	float edge = smoothstep(0.68, 0.93, d) * coverage;
	float drift = sin(roof.y * 24.0 - roof.x * 3.6 + sin(roof.y * 10.0) - TIME * 0.48);
	float broken = smoothstep(-0.20, 1.0, sin(roof.x * 5.8 - roof.y * 5.0 + TIME * 0.18));
	float sheen = smoothstep(0.02, 0.96, drift) * broken;
	float reflected = pow(0.5 + 0.5 * cos(roof.x * 4.9 + sin(roof.y * 4.0) * 0.38), 2.0);
	float pink = smoothstep(-2.7, 8.0, roof.x);
	vec3 tint = mix(vec3(0.42, 0.52, 0.69), vec3(0.68, 0.40, 0.58), pink);
	vec3 c = mix(vec3(0.23, 0.23, 0.41), tint, 0.24 + sheen * 0.46 + edge * 0.15);
	c = mix(c, mix(vec3(0.59, 0.68, 0.80), vec3(0.79, 0.53, 0.67), pink), reflected * sheen * 0.56);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = coverage * (0.45 + 0.20 * sheen) + edge * 0.14;
}
