shader_type canvas_item;
// The picture of the field guide's animal, faded out at its left and right edge.

const float SOFT = 0.12;

void fragment() {
	COLOR.a *= smoothstep(0.0, SOFT, UV.x) * smoothstep(0.0, SOFT, 1.0 - UV.x);
}
