// Ink lines that all point at one spot, as in a comic: something hit very hard there.
shader_type canvas_item;

uniform vec2 center = vec2(0.5);
uniform float aspect = 1.78;
uniform float strength = 0.0;
uniform float seed = 0.0;

float random(float n) {
	return fract(sin(n * 12.9898 + seed) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - center) * vec2(aspect, 1.0);
	float r = length(p);
	float turn = atan(p.y, p.x) / TAU * 64.0;
	float k = floor(turn);
	// Each line starts at its own distance and gets wider toward the edge.
	float from = 0.34 + 0.34 * random(k);
	float wide = 0.42 * random(k + 70.0) * smoothstep(from, from + 0.7, r);
	float line = smoothstep(wide, wide - fwidth(turn) - 0.02, abs(fract(turn) - 0.5)) * step(from, r);
	vec3 c = random(k + 30.0) > 0.35 ? vec3(0.105, 0.08, 0.065) : vec3(1.0, 0.945, 0.847);
	COLOR = vec4(c, line * strength * 0.72);
}
