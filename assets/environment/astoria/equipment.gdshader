shader_type canvas_item;

// The lower atlas row uses a white matte around the equipment.
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float white = min(pixel.r, min(pixel.g, pixel.b));
	COLOR.a *= 1.0 - smoothstep(0.94, 0.99, white);
}
