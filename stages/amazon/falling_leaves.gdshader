shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Leaves shaken loose by the boa. Every quad starts as a point in a unit box
// (x and z -1..1, y 0..1); COLOR.a is its random phase.

// Seconds since the warning started.
uniform float age = 0.0;
// The boa's zone in meters: center x, top y, half width, half depth.
uniform vec4 zone = vec4(7.0, 5.4, 0.85, 1.0);

varying vec3 paint;

void vertex() {
	float seed = COLOR.a * 6.2832;
	float t = age - VERTEX.y * 1.35;
	float speed = 2.3 + 1.1 * fract(COLOR.a * 7.0);
	vec3 at = vec3(zone.x + VERTEX.x * zone.z, zone.y - speed * t, VERTEX.z * zone.w - 0.2);
	at.x += 0.22 * sin(t * 4.0 + seed);
	float size = 0.2 * step(0.0, t) * step(0.05, at.y);
	float roll = seed + t * (3.0 + 2.0 * fract(COLOR.a * 13.0));
	vec2 corner = (UV - 0.5) * vec2(1.0, 0.55) * size;
	vec3 right = vec3(cos(roll), sin(roll) * 0.8, 0.0);
	vec3 up = normalize(vec3(-sin(roll), cos(roll), sin(t * 5.0 + seed)));
	VERTEX = at + (right * corner.x + up * corner.y) * 2.0;
	paint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	// A pointed leaf: two arcs.
	vec2 p = abs(UV - 0.5) * 2.0;
	if (p.y > 1.0 - p.x * p.x) {
		discard;
	}
	vec3 c = paint * (0.85 + 0.3 * step(0.5, UV.y));
	// The web renderer draws in sRGB, the others in linear light.
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
