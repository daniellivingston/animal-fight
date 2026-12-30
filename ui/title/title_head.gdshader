shader_type canvas_item;
// An animal that comes out of the dark. Its eye glows before the rest is lit.

// The eye's place and size in the picture.
uniform vec2 eye = vec2(0.5);
uniform float eye_size = 0.021;
uniform float light = 1.0;
uniform float glow = 1.0;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 away = (UV - eye) / eye_size;
	float iris = exp(-pow(dot(away, away), 2.0));
	vec3 lit = color.rgb * light;
	vec3 shining = color.rgb * max(light, glow) * 1.25;
	COLOR = vec4(mix(lit, shining, iris), color.a);
}
