shader_type spatial;
render_mode unshaded, shadows_disabled;

// Red is a detail choice, green the brightness, blue the warmth of the flat.
varying vec3 apartment;

float rect(vec2 p, vec2 center, vec2 half_size) {
	vec2 edge = abs(p - center) - half_size;
	return 1.0 - smoothstep(-0.012, 0.012, max(edge.x, edge.y));
}

void vertex() {
	apartment = COLOR.rgb;
}

void fragment() {
	vec2 p = UV;
	float distance_to_light = length((p - vec2(0.58, 0.65)) * vec2(0.93, 1.0));
	float paper = 0.52 + 0.44 * (1.0 - smoothstep(0.13, 0.84, distance_to_light));
	vec3 warm = mix(vec3(0.65, 0.47, 0.50), vec3(0.93, 0.69, 0.46), apartment.b);
	vec3 c = mix(vec3(0.27, 0.23, 0.36), warm, paper * apartment.g);
	vec3 trim = vec3(0.26, 0.21, 0.32);
	if (apartment.r < 0.33) {
		// Roller blind against a kitchen light, with a little hanging seam.
		float blind = 1.0 - smoothstep(0.38, 0.40, p.y + 0.05 * p.x);
		float folds = 0.5 + 0.5 * sin(p.y * 92.0 + p.x * 1.7);
		c = mix(c, c * (0.61 + 0.10 * folds) + vec3(0.02, 0.01, 0.025), blind);
		float cord = rect(p, vec2(0.80, 0.49), vec2(0.009, 0.16));
		c = mix(c, trim, cord * 0.75);
	} else if (apartment.r < 0.67) {
		// Curtains drawn around a small plant on the sill.
		float hem = 0.20 + 0.10 * sin(p.y * 4.2);
		float curtain = 1.0 - smoothstep(hem, hem + 0.023, min(p.x, 1.0 - p.x));
		float folds = sin(p.x * 57.0 + p.y * 3.0);
		c = mix(c, c * (0.51 + 0.07 * folds) + vec3(0.10, 0.031, 0.038), curtain);
		float pot = rect(p, vec2(0.64, 0.86), vec2(0.074, 0.085));
		float stem = rect(p, vec2(0.64, 0.71), vec2(0.014, 0.093));
		float leaves = 1.0 - smoothstep(0.055, 0.073, min(length(p - vec2(0.58, 0.68)), length(p - vec2(0.68, 0.59))));
		c = mix(c, vec3(0.30, 0.30, 0.36), max(pot, max(stem, leaves)));
	} else {
		// The small desk lamp is visible through frosted glass.
		float lamp = 1.0 - smoothstep(0.07, 0.31, length((p - vec2(0.60, 0.61)) * vec2(1.0, 1.25)));
		c += vec3(0.17, 0.10, 0.044) * lamp * apartment.g;
		float shade = rect(p, vec2(0.60, 0.60), vec2(0.074 + 0.34 * (p.y - 0.60), 0.066));
		c = mix(c, c * 0.57, max(shade, rect(p, vec2(0.60, 0.77), vec2(0.012, 0.14))));
	}
	float frame = 1.0 - rect(p, vec2(0.50), vec2(0.47, 0.46));
	frame = max(frame, rect(p, vec2(0.49, 0.50), vec2(0.019, 0.50)));
	c = mix(c, trim, frame * 0.92);
	float streaks = sin(p.x * 106.0 + p.y * 18.0) * sin(p.y * 29.0 + p.x * 4.0);
	c = mix(c, vec3(0.57, 0.56, 0.68), 0.06 * smoothstep(0.36, 0.90, streaks));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
