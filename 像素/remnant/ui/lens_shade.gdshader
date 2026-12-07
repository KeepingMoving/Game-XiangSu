shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 radial = (UV - vec2(0.5, 0.48)) * vec2(0.96, 1.12);
	float falloff = smoothstep(0.27, 0.73, length(radial));
	COLOR = vec4(0.016, 0.030, 0.034, falloff * 0.32);
}
