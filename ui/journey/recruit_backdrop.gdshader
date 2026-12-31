shader_type canvas_item;
// A dark room with something bright in a crate. When it bursts, a colour with beams of light tears through the dark.

uniform vec4 bright : source_color = vec4(0.5, 0.5, 0.6, 1.0);
uniform vec4 dark : source_color = vec4(0.36, 0.27, 0.22, 1.0);
uniform vec2 at = vec2(0.5, 0.5);
uniform float aspect = 1.78;
// Radius of the tear, in heights of the screen.
uniform float reach = 0.0;
// How much light gets out of the crate.
uniform float glow = 0.0;
uniform float turn = 0.0;
// Goes up and down with the beat.
uniform float pulse = 0.0;

#include "res://ui/common/paint.gdshaderinc"

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	vec2 d = p - vec2(at.x * aspect, at.y);
	float far = length(d);
	vec2 way = d / max(far, 0.0001);
	float teeth = (noise(way * 7.0 + 3.0) - 0.5) * 0.30 + (noise(way * 31.0) - 0.5) * 0.07;
	float edge = far - reach * (1.0 + teeth);
	vec3 paint;
	if (edge < 0.0) {
		paint = strokes(bright.rgb, p);
		float beam = beams(d, 14.0, turn);
		paint *= 1.0 + (beam * 0.75 - 0.2) * (1.0 - 0.5 * smoothstep(0.2, 1.1, far)) * (1.0 + pulse * 0.35);
		// Whatever the colour, the light in it is warm.
		paint = mix(paint, paint * vec3(1.32, 1.05, 0.62) + vec3(0.10, 0.055, 0.0), beam * 0.75);
		paint += bright.rgb * vec3(1.0, 0.94, 0.8) * 0.28 * exp(-far * far * 7.0) * (1.0 + pulse * 0.5);
	} else {
		paint = strokes(dark.rgb, p) * (0.55 + 0.45 * exp(-far * far * 5.0));
		float beam = beams(d, 9.0, turn * 1.7) * exp(-far * 2.6);
		paint += vec3(1.0, 0.66, 0.26) * glow * (0.55 * exp(-far * far * 7.0) + 0.42 * beam);
	}
	float torn = smoothstep(0.020 + noise(way * 40.0) * 0.010, 0.010, abs(edge)) * step(0.001, reach);
	paint = mix(paint, vec3(1.0, 0.92, 0.78), torn * 0.9);
	float away = length((UV - vec2(0.5, 0.42)) * vec2(1.15, 1.35));
	paint *= 1.06 - 0.62 * smoothstep(0.25, 0.95, away);
	COLOR = vec4(paint, COLOR.a);
}
