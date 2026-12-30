shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Three painted Zs that rise and swell from a sleeper's head, the oldest one fading at the top.
// Runs in a circle: progress 1 looks like progress 0.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color : source_color = vec4(0.97, 0.96, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.27, 0.27, 0.52, 1.0);

float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

void fragment() {
	vec3 paint = vec3(0.0);
	float alpha = 0.0;
	for (float i = 0.0; i < 3.0; i++) {
		float age = fract(progress + i / 3.0);
		float size = mix(0.07, 0.17, age);
		// Up and away from the head, swaying a little.
		vec2 at = vec2(0.14 + 0.62 * age + 0.05 * sin(age * 9.0), 0.10 + 0.72 * age);
		vec2 p = (vec2(UV.x, 1.0 - UV.y) - at) * vec2(0.78, 1.0) / size;
		float lean = 0.24 * sin(age * 7.0 + i);
		p = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * p;
		float d = min(stroke(p, vec2(-0.6, 0.62), vec2(0.6, 0.66)), min(stroke(p, vec2(0.6, 0.66), vec2(-0.6, -0.62)), stroke(p, vec2(-0.6, -0.62), vec2(0.64, -0.66))));
		float soft = fwidth(d) + 0.001;
		float inside = 1.0 - smoothstep(0.17 - soft, 0.17 + soft, d);
		float shape = (1.0 - smoothstep(0.36 - soft, 0.36 + soft, d)) * smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.78, 1.0, age));
		paint = mix(paint, mix(edge_color.rgb, color.rgb, inside), shape);
		alpha = max(alpha, shape);
	}
	if (alpha < 0.01) {
		discard;
	}
	ALBEDO = paint;
	ALPHA = alpha;
}
