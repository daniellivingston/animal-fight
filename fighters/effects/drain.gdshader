// The world loses its colour, and leans in to look.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float progress = 0.0;
uniform float opening = 0.12;
uniform float closing = 0.25;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float w = smoothstep(0.0, opening, progress) * smoothstep(1.0, 1.0 - closing, progress);
	float grey = smoothstep(0.02, 0.92, dot(c, vec3(0.30, 0.59, 0.11)));
	vec2 p = (SCREEN_UV - 0.5) * 2.0;
	grey *= 1.0 - 0.45 * smoothstep(0.55, 1.35, length(p));
	COLOR = vec4(mix(c, vec3(grey), w), 1.0);
}
