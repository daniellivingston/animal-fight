shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Dust, splashes, ice chips and sparks for [Spray]. Every quad is one particle
// thrown over and over while the spray runs: VERTEX is its start in a unit box
// (-1..1), COLOR its random numbers.

// Seconds since it started, and when it stopped throwing new ones.
uniform float age = 1000.0;
uniform float stop = 0.0;
uniform float life = 1.0;
uniform vec3 box = vec3(1.0, 0.1, 0.6);
uniform vec3 throw = vec3(0.0, 4.0, 0.0);
uniform vec3 spread = vec3(1.5, 1.5, 0.5);
uniform float gravity = 9.0;
uniform float size = 0.25;
// Size at the end of its life, relative to the start.
uniform float growth = 1.0;
uniform vec3 color_a : source_color = vec3(1.0);
uniform vec3 color_b : source_color = vec3(0.8);
uniform float opacity = 1.0;
// 1: a soft puff. 0: a hard chip.
uniform float softness = 1.0;

varying float fade;
varying vec3 paint;

void vertex() {
	float cycle = life * (0.7 + 0.6 * COLOR.g);
	float since = age - COLOR.r * cycle;
	float born = floor(since / cycle) * cycle + COLOR.r * cycle;
	float t = age - born;
	float alive = step(0.0, since) * step(born, stop);
	vec3 speed = throw * (0.6 + 0.8 * COLOR.b) + spread * (vec3(COLOR.a, COLOR.g, COLOR.b) * 2.0 - 1.0);
	vec3 at = VERTEX * box + speed * t;
	at.y -= 0.5 * gravity * t * t;
	float k = t / cycle;
	float s = size * (0.5 + COLOR.a) * mix(1.0, growth, k) * alive;
	float roll = 6.28 * COLOR.b + t * (COLOR.g - 0.5) * 8.0 * (1.0 - softness * 0.8);
	vec2 corner = (UV - 0.5) * s;
	corner = vec2(corner.x * cos(roll) - corner.y * sin(roll), corner.x * sin(roll) + corner.y * cos(roll));
	vec4 view = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	view.xy += corner;
	POSITION = PROJECTION_MATRIX * view;
	fade = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.55, 1.0, k));
	paint = mix(color_a, color_b, COLOR.g);
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float puff = pow(max(1.0 - length(p), 0.0), 0.8);
	float chip = step(p.x + p.y * 0.8, 0.9);
	ALBEDO = paint * (0.9 + 0.2 * (1.0 - UV.y));
	ALPHA = opacity * mix(chip * step(0.05, fade), puff * fade, softness);
}
