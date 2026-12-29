shader_type sky;
// Dawn over the canopy: a painted gradient and the sun behind the haze.

uniform vec3 top : source_color = vec3(0.31, 0.60, 0.55);
uniform vec3 upper : source_color = vec3(0.66, 0.79, 0.56);
uniform vec3 glow : source_color = vec3(1.0, 0.88, 0.60);
uniform vec3 lower : source_color = vec3(0.90, 0.81, 0.56);
uniform vec3 bottom : source_color = vec3(0.60, 0.73, 0.55);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.77);
uniform vec3 sun_direction = vec3(-0.17, 0.09, -0.98);

void sky() {
	float h = degrees(asin(clamp(EYEDIR.y, -1.0, 1.0)));
	vec3 c = mix(bottom, lower, smoothstep(-20.0, -12.0, h));
	c = mix(c, glow, smoothstep(-12.0, -4.0, h));
	c = mix(c, upper, smoothstep(-3.0, 5.0, h));
	c = mix(c, top, smoothstep(4.0, 13.0, h));
	float a = max(dot(EYEDIR, normalize(sun_direction)), 0.0);
	c = mix(c, sun_color, 0.85 * pow(a, 90.0) + 0.35 * pow(a, 14.0));
	COLOR = c;
}
