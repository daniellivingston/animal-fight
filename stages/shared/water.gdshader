shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A wide sheet of water: its color fades into the haze with distance, with
// glints drifting over it.

uniform vec3 near_color : source_color = vec3(0.12, 0.5, 0.55);
uniform vec3 far_color : source_color = vec3(0.4, 0.7, 0.7);
uniform vec3 glint : source_color = vec3(1.0);
uniform float glints = 0.5;
uniform float speed = 1.0;
// Distance over which near turns to far, in meters.
uniform float reach = 60.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wave(vec2 p, float t) {
	return sin(p.x * 0.9 + 1.3 * sin(p.y * 1.7 + t) + t * 0.6) * sin(p.y * 3.1 + 0.8 * sin(p.x * 0.7 - t * 0.7));
}

void fragment() {
	float away = clamp((6.0 - world.z) / reach, 0.0, 1.0);
	float t = TIME * speed;
	vec2 p = world.xz * vec2(0.5, 1.0) / (1.0 + away * 3.0);
	float w = wave(p, t) + 0.5 * wave(p * 2.3 + 4.0, t * 1.4);
	vec3 c = mix(near_color, far_color, sqrt(away)) * (1.0 + 0.10 * w);
	c = mix(c, glint, glints * smoothstep(0.95, 1.3, w) * (1.0 - away * 0.6));
	ALBEDO = c;
}
