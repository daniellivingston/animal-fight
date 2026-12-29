shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Snow or rain over the whole stage. Every quad starts as a point: COLOR.r is
// its size times ten, the rest is its random phase.

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fall = vec3(-0.5, -1.2, 0.0);
// The box it falls through, in meters.
uniform vec3 low = vec3(-20.0, -8.0, -10.0);
uniform vec3 high = vec3(20.0, 14.0, 5.0);
// Length of a streak relative to its width (1: a flake).
uniform float stretch = 1.0;
uniform float sway = 0.4;
uniform float opacity = 0.8;
// Which way the streaks point (0: the way they fall).
uniform vec2 heading = vec2(0.0);
// Extra sideways distance covered so far (gusts), in meters.
uniform float blown = 0.0;

void vertex() {
	vec3 at = VERTEX + fall * TIME * (0.7 + 0.6 * COLOR.g);
	at.x += sway * sin(TIME * 0.8 + COLOR.b * 40.0) + blown * (0.8 + 0.5 * COLOR.b);
	at = low + mod(at - low, high - low);
	vec4 view = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	vec2 along = normalize(heading + step(length(heading), 0.001) * fall.xy + vec2(0.0001));
	vec2 side = vec2(-along.y, along.x);
	float size = COLOR.r * 0.3;
	view.xy += side * (UV.x - 0.5) * size + along * (UV.y - 0.5) * size * stretch;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = tint;
	ALPHA = opacity * smoothstep(1.0, 0.3, r);
}
