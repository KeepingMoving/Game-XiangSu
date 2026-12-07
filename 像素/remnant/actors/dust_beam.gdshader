shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
uniform float spans[15];
varying float depth_m;
varying float side;
varying float along;

void vertex() {
	int sector = int(floor(UV.x * 14.0 + 0.5));
	float ray_length = spans[sector];
	side = UV.x * 2.0 - 1.0;
	along = UV.y;
	depth_m = along * ray_length;
	float breadth = (0.046 + depth_m * 0.30);
	VERTEX = vec3(side * breadth, 0.012 + 0.09 * (1.0 - side*side) * along, -depth_m);
}

void fragment() {
	float trans = clamp(1.0 - abs(side), 0.0, 1.0);
	float penumbra = smoothstep(0.0, 0.92, trans);
	float falloff = exp(-depth_m*0.31) * smoothstep(0.0, 0.14, depth_m);
	float capped = 1.0-smoothstep(0.70, 1.0, along);
	float center = exp(-side*side*7.0);
	ALBEDO = mix(vec3(0.76,0.62,0.43), vec3(1.0,0.86,0.64),center);
	ALPHA = penumbra * capped * falloff * (0.15 + center*0.44);
}
