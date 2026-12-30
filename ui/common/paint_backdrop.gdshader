shader_type canvas_item;
// Two fighters' colours in broad brush strokes, meeting at a torn edge.

uniform vec4 left_color : source_color = vec4(0.5, 0.3, 0.2, 1.0);
uniform vec4 right_color : source_color = vec4(0.2, 0.4, 0.5, 1.0);
// Where they meet, from 0 (all right) to 1 (all left).
uniform float split = 0.5;
uniform float aspect = 1.78;
// Of the left and the right side.
uniform vec2 light = vec2(1.0);
uniform vec2 flash = vec2(0.0);
// How far the edge leans to the right per unit of height, like the logo.
uniform float lean = 0.2126;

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

vec3 strokes(vec3 color, vec2 p) {
	vec2 q = vec2(p.x * 0.86 + p.y * 0.5, p.y * 0.86 - p.x * 0.5);
	q.y += noise(q * 1.7) * 0.35;
	float broad = noise(q * vec2(1.6, 11.0) + 7.0);
	float bristles = noise(q * vec2(4.0, 70.0));
	float tone = floor(broad * 5.0 + bristles * 1.1) / 5.0;
	return mix(color * color * 0.42, color * 0.98, tone);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float teeth = abs(fract(UV.y * 2.5 + 0.2) - 0.5) * 0.07 + (noise(vec2(UV.y * 22.0, 3.0)) - 0.5) * 0.022;
	float edge = UV.x - split - (0.5 - UV.y) * lean / aspect - teeth;
	vec3 color = edge < 0.0 ? strokes(left_color.rgb, p) : strokes(right_color.rgb, vec2(aspect - p.x, p.y) + 5.0);
	float lit = edge < 0.0 ? light.x : light.y;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(grey) * vec3(1.0, 0.95, 0.9), color, 0.45 + 0.55 * lit) * lit;
	// The gleam starts at the edge.
	float gleam = edge < 0.0 ? flash.x : flash.y;
	float far = (abs(edge) + (0.5 - UV.y) * 0.1 * sign(edge)) * 2.0;
	color += vec3(1.0, 0.9, 0.7) * gleam * (0.1 + 0.55 * exp(-pow((far - 1.2 * (1.0 - gleam)) / 0.16, 2.0)));
	float torn = smoothstep(0.011 + noise(vec2(UV.y * 40.0, 9.0)) * 0.008, 0.004, abs(edge)) * step(0.001, split) * step(split, 0.999);
	color = mix(color, vec3(1.0, 0.92, 0.78), torn * 0.85);
	// Darker towards the lower edge and the corners, where text stands.
	float away = length((UV - vec2(0.5, 0.42)) * vec2(1.15, 1.35));
	color *= 1.06 - 0.62 * smoothstep(0.25, 0.95, away);
	COLOR = vec4(color, COLOR.a);
}
