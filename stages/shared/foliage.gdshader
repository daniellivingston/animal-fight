shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Foliage and scenery whose light and haze are painted into the vertices.
// Vertex colors are sRGB; alpha is how firmly a vertex holds on (1: not moving).

uniform float sway = 1.0;
uniform float speed = 1.0;
// Darkens the paint by one more gamma step (the Amazon is painted for it).
uniform bool deepen = false;

varying vec3 paint;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * speed;
	float gust = 0.6 + 0.4 * sin(t * 0.37 + world.x * 0.11);
	float loose = (1.0 - COLOR.a) * sway;
	VERTEX += loose * gust * vec3(
			sin(t * 1.3 + world.x * 0.9 + world.y * 0.7),
			0.5 * sin(t * 1.7 + world.x * 1.3 + world.z * 0.8),
			0.4 * cos(t * 1.1 + world.y * 1.1));
	paint = deepen ? to_linear(COLOR.rgb) : COLOR.rgb;
}

void fragment() {
	// The web renderer draws in sRGB, the others in linear light.
	ALBEDO = OUTPUT_IS_SRGB ? paint : to_linear(paint);
}
