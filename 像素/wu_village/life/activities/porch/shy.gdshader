shader_type spatial;
// Compatibility 路径采用固定像素抖动，不改共用材质，也不让透明排序吃掉茶杯。
render_mode cull_disabled, diffuse_lambert;
uniform float seen : hint_range(0.,1.) = 1.;
void fragment() {
	vec2 p = floor(FRAGCOORD.xy*0.5);
	float threshold = fract(52.982 * fract(0.06711*p.x + 0.00584*p.y));
	if (threshold >= seen) { discard; }
	ALBEDO = COLOR.rgb;
	EMISSION = vec3(0.06,0.13,0.115) * (1.0-seen);
	ROUGHNESS = 0.68;
}
