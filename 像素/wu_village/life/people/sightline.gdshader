shader_type spatial;
render_mode diffuse_lambert;
uniform float amount : hint_range(0.,1.) = 0.;
varying float camera_pass;

void vertex() {
	camera_pass = float(distance(INV_VIEW_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) < 0.01);
}

void fragment() {
	// 镜头和操作物之间保留整个人形，不截断头部或投影。
	vec2 p = floor(FRAGCOORD.xy);
	if (camera_pass > .5 && amount > fract(52.982 * fract(0.06711*p.x + 0.00584*p.y))) { discard; }
	ALBEDO = COLOR.rgb*vec3(.88,.87,.855);
	ROUGHNESS = .91;
}
