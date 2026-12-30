// Eyelids of FighterEyes: a dome in the colours of the fur (vertex colours). UV is the place on it,
// from -1 to 1, y up.
shader_type spatial;
render_mode diffuse_lambert_wrap;

uniform float closed = 0.0;
// Where the lids meet.
const float MEET = -0.38;

void fragment() {
	float y = UV.y - 0.22 * UV.x * UV.x;
	float upper = mix(1.1, MEET, closed);
	float lower = mix(-1.3, MEET, closed);
	if (y < upper && y > lower) {
		discard;
	}
	vec3 c = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	// The edge of the lid is darker fur, not ink.
	float line = min(abs(y - upper), abs(y - lower) * 2.0);
	c *= 0.9 * mix(0.4, 1.0, smoothstep(0.02, 0.12, line));
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
