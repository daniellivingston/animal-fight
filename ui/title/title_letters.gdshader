shader_type canvas_item;
// A part of the logo: it flashes when it hits, light sweeps across it, and the 2 is
// painted along its stroke.

// How far along the stroke each point is. White for parts that aren't painted.
uniform sampler2D stroke : hint_default_white;
uniform float painted = 2.0;
uniform float flash = 0.0;
// The part's place in the logo, and the light's, in canvas units.
uniform vec2 offset = vec2(0.0);
uniform float sheen = -1000.0;

varying vec2 place;

void vertex() {
	place = VERTEX + offset;
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	float at = texture(stroke, UV).r;
	color.a *= smoothstep(at, at + 0.03, painted);
	// Wet at the tip of the brush.
	color.rgb = mix(color.rgb, vec3(1.0, 0.95, 0.75), smoothstep(0.16, 0.02, painted - at) * step(painted, 1.2) * 0.8);
	// As slanted as the letters. The outline stays black.
	float band = (place.x + place.y * 0.32 - sheen) / 42.0;
	float bright = dot(color.rgb, vec3(0.35, 0.5, 0.15));
	color.rgb += vec3(1.0, 0.95, 0.85) * exp(-band * band) * smoothstep(0.03, 0.5, bright) * 0.55;
	color.rgb = mix(color.rgb, vec3(1.0, 0.97, 0.9), flash * smoothstep(0.0, 0.12, bright));
	COLOR = color;
}
