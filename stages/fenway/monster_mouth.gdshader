shader_type spatial;
render_mode unshaded, shadows_disabled;
// The dark behind the scoreboard, with a tongue in it.

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	vec3 c = mix(vec3(0.24, 0.07, 0.10), vec3(0.09, 0.03, 0.07), smoothstep(1.0, 0.1, abs(p.x)));
	float tongue = length((p - vec2(0.0, -0.95)) * vec2(1.7, 0.9));
	vec3 pink = mix(vec3(0.93, 0.45, 0.45), vec3(0.72, 0.22, 0.30), smoothstep(0.3, 0.95, tongue));
	pink *= 1.0 - 0.3 * smoothstep(0.035, 0.0, abs(p.x));
	c = mix(c, pink, smoothstep(0.92, 0.88, tongue));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
