shader_type canvas_item;
// A picture with rounded corners that fills its tile, whatever the shape of either. Where it's
// transparent, the tile's own colour (the vertex colour) shows in brush strokes. A tile can lean.

uniform vec2 box = vec2(128.0);
uniform vec2 picture_size = vec2(256.0);
// The part of the picture that should be in the middle.
uniform vec2 focus = vec2(0.5);
uniform float radius = 14.0;
uniform bool ground_only = false;
uniform float lean = 0.0;
uniform float light = 1.0;
varying vec3 tint;
varying vec2 at;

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
	at = VERTEX;
}

void fragment() {
	vec2 shown = box / (picture_size * max(box.x / picture_size.x, box.y / picture_size.y));
	vec2 uv = at / box;
	vec4 picture = ground_only ? vec4(0.0) : texture(TEXTURE, clamp(focus, shown * 0.5, 1.0 - shown * 0.5) + (uv - 0.5) * shown);
	vec2 q = vec2(uv.x * 0.8 + uv.y * 0.6, uv.y * 0.8 - uv.x * 0.6);
	float tone = floor(noise(q * vec2(1.6, 9.0) + tint.rg * 20.0) * 4.0 + noise(q * vec2(4.0, 40.0))) / 4.0;
	vec3 wall = mix(tint * tint * 0.35, tint * 0.95, clamp(tone * 0.65 + 0.42 - uv.y * 0.5, 0.0, 1.0));
	vec3 color = mix(wall, picture.rgb, picture.a) * light;
	vec2 inner = vec2(box.x - lean * box.y, box.y);
	vec2 d = abs(vec2(at.x - lean * (box.y - at.y), at.y) - inner * 0.5) - inner * 0.5 + radius;
	float outside = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - radius;
	COLOR = vec4(color, 1.0 - smoothstep(-1.0, 0.5, outside));
}
