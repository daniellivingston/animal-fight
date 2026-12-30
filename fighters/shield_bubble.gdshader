// A soap bubble with a will of its own: painted rim and gloss, a dent and a ring where it was hit, cracks as it wears out.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 tint : source_color = vec3(0.3, 0.7, 1.0);
// 0 fresh, 1 about to break.
uniform float wear = 0.0;
uniform float presence = 1.0;
uniform float clock = 0.0;
// Where it was hit last, and how many frames ago.
uniform vec3 hit_from = vec3(1.0, 0.0, 0.0);
uniform float hit_age = 99.0;
uniform float hit_force = 0.0;
const vec3 INK = vec3(0.105, 0.08, 0.065);
const vec3 CREAM = vec3(1.0, 0.97, 0.90);
const vec3 ALERT = vec3(1.0, 0.30, 0.20);

varying vec3 n;

vec2 random2(vec2 q) {
	return fract(sin(vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3)))) * 43758.5453);
}

// Distance to the border between two cells: the cracks.
float cells(vec2 q) {
	vec2 cell = floor(q);
	vec2 f = q - cell;
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + random2(cell + g) - f);
			if (d < first) { second = first; first = d; } else if (d < second) { second = d; }
		}
	}
	return second - first;
}

void vertex() {
	n = normalize(VERTEX);
	float towards = dot(n, normalize(hit_from));
	float swing = exp(-hit_age / 7.0) * cos(hit_age * 0.75) * hit_force;
	// In where the hit came from, out at the sides.
	float dent = -0.34 * smoothstep(0.35, 1.0, towards) + 0.13 * (1.0 - abs(towards));
	float tremble = 0.018 * smoothstep(0.55, 1.0, wear) * sin(clock * 38.0 + n.y * 7.0 + n.x * 5.0);
	float breath = 0.012 * sin(clock * 2.4 + n.y * 3.0) + 0.010 * sin(clock * 3.1 + n.x * 4.0);
	VERTEX *= 1.0 + dent * swing + tremble + breath;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 color = mix(tint, ALERT, smoothstep(0.45, 0.95, wear) * (0.75 + 0.25 * sin(clock * 9.0)));
	// Three tones from the middle to the rim, with a wavering border.
	float wave = 0.03 * sin(n.y * 9.0 + clock * 1.7) + 0.025 * sin(n.x * 11.0 - clock * 1.3);
	float rim = 1.0 - facing + wave;
	vec3 c = color;
	float a = 0.24;
	float soft = fwidth(rim) + 0.01;
	a = mix(a, 0.44, smoothstep(0.26, 0.26 + soft * 2.0, rim));
	c = mix(c, mix(color, CREAM, 0.45), smoothstep(0.50, 0.50 + soft, rim));
	a = mix(a, 0.72, smoothstep(0.50, 0.50 + soft, rim));
	c = mix(c, color * 0.62, smoothstep(0.74, 0.74 + soft, rim));
	a = mix(a, 0.92, smoothstep(0.74, 0.74 + soft, rim));
	// Gloss: a window at the upper left, and a dot below it.
	vec2 q = NORMAL.xy;
	float bow = max(abs(length(q - vec2(0.05, -0.05)) - 0.70) - 0.055, abs(atan(q.y + 0.05, -q.x + 0.05) - 0.85) - 0.42);
	float dot_ = length(q - vec2(-0.66, 0.10)) - 0.05;
	float gloss = 1.0 - smoothstep(0.0, fwidth(bow) + 0.01, min(bow, dot_));
	c = mix(c, CREAM, gloss);
	a = max(a, gloss * 0.95);
	// The ring that runs away from a hit.
	float way = acos(clamp(dot(n, normalize(hit_from)), -1.0, 1.0));
	float ring = smoothstep(0.17, 0.10, abs(way - hit_age * 0.17)) * smoothstep(16.0, 6.0, hit_age) * step(0.01, hit_force);
	c = mix(c, CREAM, ring);
	a = max(a, ring * 0.9);
	// Cracks, more and longer the thinner it gets.
	if (wear > 0.3) {
		float gap = cells(vec2(atan(n.x, n.z) * 1.7, n.y * 2.6) + 3.0);
		float worn = smoothstep(0.3, 1.0, wear);
		float crack = smoothstep(0.035 + 0.06 * worn, 0.01, gap) * smoothstep(-0.2, 0.3, worn - 0.75 * random2(floor(n.xy * 2.5) + 7.0).x);
		c = mix(c, mix(CREAM, INK, 0.0), crack);
		a = max(a, crack * 0.95);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = a * presence;
}
