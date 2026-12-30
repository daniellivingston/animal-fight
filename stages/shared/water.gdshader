shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A wide sheet of water: broad color washes underneath broken, horizontal
// strokes of reflected light. The small marks dissolve into the far color.

uniform vec3 near_color : source_color = vec3(0.12, 0.5, 0.55);
uniform vec3 far_color : source_color = vec3(0.4, 0.7, 0.7);
uniform vec4 horizon : source_color = vec4(0.0);
uniform vec3 glint : source_color = vec3(1.0);
uniform float glints = 0.5;
uniform float speed = 1.0;
// Distance over which near turns to far, in meters.
uniform float reach = 60.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float depth_fraction = (6.0 - world.z) / reach;
	float away = clamp(depth_fraction, 0.0, 1.0);
	float t = TIME * speed;
	vec2 p = world.xz;
	float wash = sin(p.y * 0.95 + 0.9 * sin(p.x * 0.19 + t * 0.27) - t * 0.55);
	float light = sin(p.x * 0.29 + p.y * 0.42 + 0.7 * wash + t * 0.31);
	float grain_phase = p.y * 5.9 + 0.65 * wash + 0.45 * sin(p.x * 0.42) - t * 0.72;
	float grain = sin(grain_phase);
	// Fade the fine strokes before they become narrower than a screen pixel.
	float detail = 1.0 - smoothstep(0.23, 1.25, fwidth(grain_phase));
	float break_up = sin(p.x * 1.2 - p.y * 0.73 + t * 0.52);
	float strokes = smoothstep(0.66, 0.97, grain) * smoothstep(-0.04, 0.84, break_up);
	float clarity = 1.0 - away;
	float wash_gain = 1.0 + (0.055 * wash + 0.035 * light) * clarity;
	vec3 c = mix(near_color, far_color, sqrt(away)) * wash_gain;
	float reflection = 0.16 + 0.37 * smoothstep(-0.3, 1.0, light);
	c = mix(c, horizon.rgb, horizon.a * smoothstep(1.0, 4.0, depth_fraction));
	// The source_color uniforms already match the renderer's working color space.
	ALBEDO = mix(c, glint, glints * strokes * detail * reflection * clarity);
}
