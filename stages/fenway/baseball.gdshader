shader_type spatial;
render_mode diffuse_lambert_wrap;
// Scuffed leather and one long red seam, drawn on a plain sphere.

varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	// The seam is where x² - y² = 0.45 z on the ball.
	float f = at.x * at.x - at.y * at.y - 0.45 * at.z;
	vec3 slope = vec3(2.0 * at.x, -2.0 * at.y, -0.45);
	slope -= at * dot(slope, at);
	float away = f / max(length(slope), 0.05);
	float along = atan(at.y, at.x) * 13.0;
	float stitch = smoothstep(0.35, 0.15, abs(fract(along + abs(away) * 5.0) - 0.5)) * smoothstep(0.125, 0.105, abs(away));
	float scuff = sin(at.x * 9.0 + 2.0 * sin(at.y * 7.0)) * sin(at.z * 8.0 + at.y * 5.0);
	vec3 c = vec3(0.84, 0.80, 0.72) * (1.0 - 0.07 * smoothstep(0.2, 0.9, scuff));
	c = mix(c, vec3(0.62, 0.55, 0.48), smoothstep(0.022, 0.010, abs(away)));
	c = mix(c, vec3(0.84, 0.13, 0.12), stitch);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
}
