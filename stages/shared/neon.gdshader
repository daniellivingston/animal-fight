shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A neon sign: the picture's bright parts are the tubes, [glow] is the current.

uniform sampler2D picture : source_color;
uniform float glow = 1.0;

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	float tube = max(c.r, max(c.g, c.b));
	ALBEDO = mix(c * 0.25, c * glow + vec3(0.35) * smoothstep(0.9, 1.0, tube) * glow, smoothstep(0.12, 0.2, tube));
}
