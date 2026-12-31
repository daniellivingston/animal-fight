shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The stands: everybody fidgets, and now and then the wave goes round. Light and
// haze are painted into the vertices, in sRGB.

// 0: watching. 1: on their feet, because somebody hit the ball.
uniform float cheer = 0.0;
// Meters between two seats: everybody in one keeps their own time.
uniform float seat = 1.04;

varying vec3 paint;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float who = floor((world.x + 0.33) / seat) + 7.0 * floor(world.z / 1.25);
	float own = fract(sin(who * 12.9898) * 43758.5453);
	float fidget = 0.05 * sin(TIME * (1.5 + own) + own * 40.0);
	float jump = abs(sin(TIME * (6.0 + own * 2.0) + own * 20.0)) * 0.55 * cheer;
	float round = fract(TIME / 14.0) * 90.0 - 40.0;
	float wave = 0.95 * smoothstep(3.6, 0.0, abs(world.x - round));
	VERTEX.y += fidget + max(jump, wave);
	paint = COLOR.rgb;
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint, vec3(2.2));
}
