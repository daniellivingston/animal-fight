shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Pollen in the light. Every quad starts as a point: COLOR.r is its size times
// ten, the rest is its random phase.

uniform vec3 tint : source_color = vec3(1.0, 0.93, 0.68);

varying float shine;

void vertex() {
	float t = TIME;
	vec3 at = VERTEX;
	at.x += 0.9 * sin(t * 0.11 + COLOR.g * 40.0) + 0.2 * sin(t * 0.7 + COLOR.b * 30.0);
	at.y += 0.6 * sin(t * 0.17 + COLOR.b * 50.0) + 0.12 * cos(t * 0.9 + COLOR.g * 20.0);
	shine = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * 0.8 + COLOR.a * 60.0), 2.0);
	vec4 view = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	view.xy += (UV - 0.5) * COLOR.r * 0.3;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = tint;
	ALPHA = shine * 0.8 * pow(max(1.0 - r, 0.0), 1.6);
}
