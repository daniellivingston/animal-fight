// A vine between a fixed anchor and the hand that holds it (the origin of the node),
// with its loose end below. The mesh hangs straight down from y = 0; it's bent here.
// Vertex colours are sRGB; their alpha is 0 on leaves and 1 on the stem.
shader_type spatial;
render_mode diffuse_toon, cull_disabled, shadows_disabled, skip_vertex_transform;

const float MESH_LENGTH = 12.0;

// In the world, in meters.
uniform vec3 anchor = vec3(0.0, 8.0, 0.0);
uniform float rope_length = 9.0;
uniform vec2 trail = vec2(0.0);
uniform float clearance = 0.0;
// Leans more at the hand than at the top: 1 is a straight line.
uniform float bow = 1.7;

varying float stem;

vec3 bent(float s, vec3 grip) {
	vec3 span = grip - anchor;
	float reach = max(length(span), 0.01);
	vec3 pull = normalize(vec3(span.x * bow, span.y, span.z));
	if (s < reach) {
		float t = s / reach;
		vec3 from = normalize(vec3(span.x * (2.0 - bow), span.y, span.z)) * reach;
		vec3 to = pull * reach;
		float t2 = t * t;
		float t3 = t2 * t;
		return anchor + (t3 - 2.0 * t2 + t) * from + (3.0 * t2 - 2.0 * t3) * span + (t3 - t2) * to;
	}
	float loose = s - reach;
	// Straight on out of the fist, then wherever gravity and the ride take it.
	float stiff = 0.45 * (1.0 - exp(-loose / 0.45));
	vec3 hang = normalize(vec3(trail.x, min(trail.y, 0.4) - 1.0, 0.0));
	vec3 at = grip + pull * stiff + hang * (loose - stiff);
	at.z += clearance * smoothstep(0.0, 0.7, loose);
	at.x += 0.07 * sin(loose * 3.0) * smoothstep(0.2, 1.2, loose);
	return at;
}

void vertex() {
	vec3 grip = MODEL_MATRIX[3].xyz;
	float s = -VERTEX.y - (MESH_LENGTH - rope_length);
	float size = smoothstep(0.0, 0.3, s);
	s = max(s, 0.0);
	vec3 middle = bent(s, grip);
	vec3 along = normalize(bent(s + 0.03, grip) - middle);
	vec3 side = normalize(cross(vec3(0.0, 0.0, 1.0), along));
	vec3 front = cross(side, -along);
	vec3 world = middle + (side * VERTEX.x + front * VERTEX.z) * size;
	stem = COLOR.a;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(side * NORMAL.x - along * NORMAL.y + front * NORMAL.z, 0.0)).xyz);
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	// Leaves glow a little against the light.
	BACKLIGHT = ALBEDO * 0.35 * (1.0 - stem);
}
