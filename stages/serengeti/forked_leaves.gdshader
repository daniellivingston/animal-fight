shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The baked leaf mesh contains all the trees. Only retarget the foreground one.
// Each platform's parameters are its center x, landing height and width.
uniform vec3 branch;
uniform vec3 perch;

varying float seam;
varying vec3 paint;

void vertex() {
	float x = VERTEX.x;
	float foreground = step(-10.0, VERTEX.z);
	float outer = smoothstep(4.35, 5.05, x);
	vec3 platform = mix(branch, perch, outer);
	float along = mix((x - 2.76) / 3.2, (x - 6.65) / 3.2, outer);
	vec3 crown = vec3(platform.x + platform.z * along,
			platform.y + (VERTEX.y - 5.3) * 0.63, VERTEX.z * 0.68);
	VERTEX = mix(VERTEX, crown, foreground);
	VERTEX.x += (1.0 - COLOR.a) * 0.12 * sin(TIME * 1.3 + x * 0.9);
	seam = mix(1.0, x - 4.7, foreground);
	paint = COLOR.rgb * mix(vec3(1.0), vec3(1.13, 1.06, 0.96), foreground * outer);
}

void fragment() {
	if (abs(seam) < 0.35) {
		discard;
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint, vec3(2.2));
}
