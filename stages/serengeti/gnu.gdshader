shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Wildebeest at a gallop. The mesh faces +x with its feet at y = 0 and is one
// meter-ish long; light and haze are in the vertex colors. A far herd is one
// mesh: UV holds each animal's place in it and its beat.

uniform float stride = 0.0;
// Far herd: meters per second, and the width of the stretch it wraps around in.
uniform float speed = 0.0;
uniform float stretch = 60.0;
uniform float hip = 1.1;
uniform float swing = 0.75;

varying vec3 paint;

void vertex() {
	float beat = stride + UV.y * 6.28 + TIME * speed * 1.6;
	vec3 at = VERTEX;
	at.x -= UV.x;
	float leg = clamp((hip - at.y) / hip, 0.0, 1.0);
	float front = step(0.0, at.x);
	float side = sign(at.z) * 0.7;
	at.x += leg * swing * sin(beat + front * 2.6 + side);
	at.y += leg * 0.35 * max(cos(beat + front * 2.6 + side), 0.0);
	float pitch = 0.16 * sin(beat + 0.6);
	at.y += at.x * pitch * (1.0 - leg * 0.5) + 0.16 * abs(sin(beat * 0.5));
	at.x += speed == 0.0 ? 0.0 : mod(UV.x + TIME * speed + stretch * 0.5, stretch) - stretch * 0.5;
	VERTEX = at;
	paint = COLOR.rgb;
}

void fragment() {
	// The web renderer draws in sRGB, the others in linear light.
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint, vec3(2.2));
}
