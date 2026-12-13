shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
uniform vec3 view_origin;
varying float level;
void vertex() {
	level = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	// In overview only. Keep the top section in the shadow pass.
	if (level > 1.08 && distance(view_origin, INV_VIEW_MATRIX[3].xyz) < 0.1) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
