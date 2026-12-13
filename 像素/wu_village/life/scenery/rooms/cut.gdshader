shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
uniform vec3 view_origin;
varying float level;
void vertex() {
	level = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	// Overview opens the occupied room. Outside, clip nearby trim in the camera pass only.
	if (level > 1.08 && distance(view_origin, INV_VIEW_MATRIX[3].xyz) < 0.1) {
		if (PROJECTION_MATRIX[3][3] > .5 || dot(VERTEX,VERTEX) < 1.32*1.32) { discard; }
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
