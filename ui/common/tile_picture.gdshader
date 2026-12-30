shader_type canvas_item;
// A picture with rounded corners. Where it's transparent, the tile's own colour
// (the vertex colour) shows in brush strokes.

uniform vec2 box = vec2(128.0);
uniform float radius = 14.0;
uniform float light = 1.0;
varying vec3 tint;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	tint = COLOR.rgb;
}

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	vec2 q = vec2(UV.x * 0.8 + UV.y * 0.6, UV.y * 0.8 - UV.x * 0.6);
	float tone = floor(noise(q * vec2(1.6, 9.0) + tint.rg * 20.0) * 4.0 + noise(q * vec2(4.0, 40.0))) / 4.0;
	vec3 wall = mix(tint * tint * 0.35, tint * 0.95, clamp(tone * 0.65 + 0.42 - UV.y * 0.5, 0.0, 1.0));
	vec3 color = mix(wall, picture.rgb, picture.a) * light;
	vec2 d = abs((UV - 0.5) * box) - box * 0.5 + radius;
	float outside = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - radius;
	COLOR = vec4(color, 1.0 - smoothstep(-1.0, 0.5, outside));
}
