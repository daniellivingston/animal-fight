shader_type sky;
// A painted sky: a picture wrapped around the horizon, mirrored to go all the way round.

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
// Degrees the picture covers across, and at its bottom and top edge.
uniform float across = 70.0;
uniform float bottom = -20.0;
uniform float top = 14.0;
// Optional paint for the underside of a stage whose distant ground ends in fog.
uniform vec4 lower_haze : source_color = vec4(0.0);
// How far the clouds have drifted, in pictures per second.
uniform float drift = 0.0;
// Northern lights over the picture's upper half.
uniform float aurora = 0.0;

void sky() {
	float height = degrees(asin(clamp(EYEDIR.y, -1.0, 1.0)));
	float angle = degrees(atan(EYEDIR.x, -EYEDIR.z));
	float u = angle / across + 0.5 + TIME * drift;
	u = 1.0 - abs(1.0 - mod(u, 2.0));
	float v = clamp((top - height) / (top - bottom), 0.0, 1.0);
	COLOR = texture(picture, vec2(u, v)).rgb;
	// Portrait framing sees above and below the painted sheet. Fade to a
	// wash there instead of stretching the last row into vertical stripes.
	float outside = max(height - top, bottom - height);
	float edge_wash = smoothstep(0.0, 15.0, outside);
	if (outside > 0.0) {
		vec3 wash = (texture(picture, vec2(0.25, v)).rgb
				+ texture(picture, vec2(0.50, v)).rgb
				+ texture(picture, vec2(0.75, v)).rgb) / 3.0;
		COLOR = mix(COLOR, wash, edge_wash);
	}
	COLOR = mix(COLOR, lower_haze.rgb, lower_haze.a * smoothstep(0.9, 1.0, v));
	if (aurora > 0.0) {
		float t = TIME * 0.12;
		vec3 light = vec3(0.0);
		for (int i = 0; i < 2; i++) {
			float k = float(i);
			float base = 0.30 + 0.10 * k + 0.05 * sin(u * 5.0 + k * 2.0 + t) + 0.02 * sin(u * 13.0 - t * 2.0);
			float rays = 0.55 + 0.45 * sin(u * 70.0 + 7.0 * sin(u * 6.0 + t) + t * 3.0);
			float band = smoothstep(base - 0.26, base, v) * smoothstep(base + 0.02, base, v);
			light += band * rays * mix(vec3(0.05, 0.75, 0.42), vec3(0.06, 0.42, 0.75), k);
		}
		COLOR = 1.0 - (1.0 - COLOR) * (1.0 - light * aurora * (1.0 - edge_wash));
	}
}
