shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 paint;
varying vec3 rock;

void vertex() {
	paint = COLOR.rgb;
	rock = VERTEX;
}

void fragment() {
	// Fine interrupted mineral seams across the much broader painted bands.
	float bend = sin(rock.x * 3.7 + rock.z * 2.6) + 0.27 * sin(rock.x * 9.0 - rock.z * 6.0);
	float seam = sin(rock.y * 24.0 + 2.2 * bend);
	float runs = sin(rock.x * 5.3 - rock.z * 4.0 + 1.3 * bend);
	vec3 c = paint * (0.97 + 0.055 * seam * runs);
	c = mix(c, vec3(0.83, 0.80, 0.69), 0.11 * smoothstep(0.31, 0.90, seam * runs));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
