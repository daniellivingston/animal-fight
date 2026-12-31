shader_type spatial;
render_mode unshaded, shadows_disabled;
// One eye of the wall: a heavy tin lid over an amber iris.

// 0: asleep. 1: wide open.
uniform float open = 0.0;
// Where it looks, up to 1 long.
uniform vec2 look = vec2(0.0);
// Which way the lid slants: 1 for the left eye, -1 for the right.
uniform float slant = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	if (r > 0.98) {
		discard;
	}
	float px = fwidth(r) + 0.004;
	vec3 socket = vec3(0.12, 0.27, 0.19);
	vec3 white = mix(vec3(0.80, 0.72, 0.52), vec3(0.99, 0.95, 0.80), smoothstep(-0.8, 0.5, p.y));
	vec2 q = p - look * vec2(0.42, 0.40);
	float d = length(q * vec2(1.25, 1.0));
	vec3 iris = mix(vec3(0.98, 0.78, 0.18), vec3(0.86, 0.40, 0.08), smoothstep(0.15, 0.5, d));
	vec3 c = mix(white, vec3(0.30, 0.14, 0.05), smoothstep(px, -px, d - 0.52));
	c = mix(c, iris, smoothstep(px, -px, d - 0.46));
	c = mix(c, vec3(0.07, 0.04, 0.05), smoothstep(px, -px, d - 0.24));
	c = mix(c, vec3(1.0, 0.98, 0.9), smoothstep(px, -px, length(q - vec2(-0.13, 0.17)) - 0.09));
	// The lids meet low in the eye. The upper one frowns as it opens.
	float edge = mix(-0.50, 0.86, open) - 0.22 * p.x * p.x - slant * 0.30 * p.x * smoothstep(0.0, 0.5, open);
	float under = p.y - edge;
	vec3 lid = mix(vec3(0.24, 0.52, 0.34), vec3(0.42, 0.70, 0.44), smoothstep(-0.4, 0.9, p.y));
	lid *= 1.0 - 0.14 * smoothstep(0.05, 0.0, abs(under - 0.26));
	c *= 1.0 - 0.45 * smoothstep(-0.22, 0.0, under);
	c = mix(c, lid, smoothstep(-px, px, under));
	c = mix(c, vec3(0.09, 0.17, 0.12), smoothstep(0.075, 0.05, abs(under)));
	float low = p.y + 0.72 - 0.20 * p.x * p.x - 0.10 * open * (p.x * p.x);
	c = mix(c, lid * 0.82, smoothstep(px, -px, low));
	c = mix(c, socket, smoothstep(0.85 - px, 0.85 + px, r));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
