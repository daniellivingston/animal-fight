shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Water cut open, on an upright quad below the edge of a sheet of water: a
// bright line along the surface, darker and thicker with depth. What is in the
// water shows through.

uniform vec3 near_color : source_color = vec3(0.12, 0.5, 0.55);
uniform vec3 deep_color : source_color = vec3(0.02, 0.15, 0.2);
uniform vec3 glint : source_color = vec3(1.0);
// Height of the surface, and how far below it the water is at its darkest, in meters.
uniform float surface = 0.0;
uniform float reach = 5.0;
uniform float line = 0.05;
uniform float opacity = 0.5;
uniform float deep_opacity = 0.7;
uniform float speed = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float under = surface - world.y;
	float depth = clamp(under / reach, 0.0, 1.0);
	float t = TIME * speed;
	float drift = sin(world.x * 0.5 + 1.2 * sin(under * 1.6 + t * 0.6) + t * 0.4) * sin(under * 2.3 - 0.7 * sin(world.x * 0.8 - t * 0.5));
	vec3 c = mix(near_color, deep_color, sqrt(depth)) * (1.0 + 0.08 * drift);
	float edge = 1.0 - smoothstep(line * 0.4, line, under + line * 0.25 * sin(world.x * 3.0 + t * 1.5));
	ALBEDO = mix(c, glint, edge * 0.5);
	ALPHA = mix(mix(opacity, deep_opacity, depth), 0.85, edge);
}
