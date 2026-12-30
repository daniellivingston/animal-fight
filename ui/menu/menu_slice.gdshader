shader_type canvas_item;
// One entry of the main menu: a slanted cut of a stage with animals in front. It
// does everything in one pass, so overlapping slices cost phones little.

// Everything is in canvas units, measured from the corner of the control.
uniform vec2 size = vec2(400.0, 720.0);
// How much further right the top of an edge is than its foot.
uniform float slant = 153.0;
uniform bool portrait = false;
uniform vec4 scenery_at = vec4(0.0, 0.0, 1280.0, 720.0);
uniform sampler2D scenery : filter_linear_mipmap, repeat_disable;
// Position and size of the animals. A negative width mirrors one.
uniform vec4 front_at = vec4(0.0);
uniform sampler2D front : filter_linear_mipmap, repeat_disable;
uniform vec4 back_at = vec4(0.0);
uniform sampler2D back : filter_linear_mipmap, repeat_disable;
uniform float has_back = 0.0;
uniform float animals = 1.0;

uniform vec3 tint = vec3(1.0, 0.5, 0.15);
uniform vec3 edge_color = vec3(1.0, 0.77, 0.23);
// 0: one of the others, 1: the chosen one.
uniform float lit = 0.0;
uniform float flash = 0.0;
// Gap between two slices, and the width of the bright edge.
uniform float gap = 5.0;
uniform float edge = 7.0;
// How dark the foot of the picture is, for the words on it.
uniform float foot = 1.0;

vec4 animal(sampler2D picture, vec4 at, vec2 p) {
	vec2 uv = (p - at.xy) / vec2(abs(at.z), at.w);
	if (at.z < 0.0) {
		uv.x = 1.0 - uv.x;
	}
	// Read before the test: a texture's level of detail needs its neighbours.
	vec4 color = texture(picture, clamp(uv, 0.0, 1.0));
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	color.a *= inside.x * inside.y;
	return color;
}

float shadow(vec4 at, vec2 p) {
	vec2 q = (p - vec2(at.x + abs(at.z) * 0.5, at.y + at.w * 0.975)) / vec2(abs(at.z) * 0.46, abs(at.z) * 0.07);
	return 0.55 * exp(-dot(q, q) * 1.6);
}

void fragment() {
	float fade = COLOR.a;
	vec2 p = UV * size;
	// Only the mask changes direction. The paintings stay upright.
	float along = portrait ? p.y : p.x;
	float across = portrait ? UV.x : UV.y;
	float span = portrait ? size.y : size.x;
	float left = along - slant * (1.0 - across);
	float right = span - slant * across - along;
	vec3 color = texture(scenery, (p - scenery_at.xy) / scenery_at.zw).rgb;
	if (has_back > 0.5) {
		color *= 1.0 - shadow(back_at, p) * animals;
		vec4 other = animal(back, back_at, p);
		color = mix(color, other.rgb, other.a * animals);
	}
	color *= 1.0 - shadow(front_at, p) * animals;
	vec4 first = animal(front, front_at, p);
	color = mix(color, first.rgb, first.a * animals);

	// The others stand in the dark, each in its own colour.
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	vec3 dim = mix(vec3(grey), color, 0.76) * 0.52;
	dim = mix(dim, dim * (0.55 + tint * 1.1) + tint * 0.045, 0.75);
	color = mix(dim, color, lit);
	float down = portrait ? 1.0 - smoothstep(0.0, 0.7, UV.x) : smoothstep(0.5, 1.0, UV.y);
	color = mix(color, vec3(0.04, 0.025, 0.02), down * mix(0.86, 0.9, lit) * foot);
	color += vec3(1.0, 0.93, 0.8) * flash * (0.35 + 0.65 * exp(-pow((left - span * 0.5 * (1.3 - flash)) / 90.0, 2.0)));

	float near = min(left, right);
	color = mix(color, edge_color, lit * (1.0 - smoothstep(edge - 0.75, edge + 0.75, near)));
	color *= smoothstep(gap * (1.0 - lit) - 0.75, gap * (1.0 - lit) + 0.75, near + 0.75);
	COLOR = vec4(color, fade * smoothstep(-0.75, 0.75, near));
}
