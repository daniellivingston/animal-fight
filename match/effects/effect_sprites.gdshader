// The bits of effect_atlas.webp. Grey ones take the colour of the sprite: dark stays ink, light becomes white.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
const vec3 INK = vec3(0.105, 0.08, 0.065);

void vertex() {
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}

void fragment() {
	vec4 c = texture(atlas, UV);
	vec3 tint = COLOR.rgb;
	if (min(tint.r, min(tint.g, tint.b)) < 0.99) {
		c.rgb = c.r < 0.5 ? mix(INK, tint, c.r * 2.0) : mix(tint, vec3(1.0), c.r * 2.0 - 1.0);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c.rgb : pow(c.rgb, vec3(2.2));
	ALPHA = c.a * COLOR.a;
}
