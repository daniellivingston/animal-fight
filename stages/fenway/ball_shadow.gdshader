shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// Where the ball comes down.

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.05, 0.03, 0.04);
	ALPHA = 0.55 * smoothstep(1.0, 0.65, r);
}
