shader_type spatial;
render_mode specular_disabled;

// Cull individual branch blocks between the follow camera and the traveller.
// Ground cover and tree trunks keep their original collision and placement.
uniform vec3 focus;
uniform vec3 eye;
void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 arm = focus - eye;
	float t = dot(center-eye, arm) / max(dot(arm,arm), 0.01);
	vec3 offset = center - (eye + arm * clamp(t, 0.0, 1.0));
	if (center.y > 2.3 && t < 1.07 && dot(offset,offset) < 8.4) {
		VERTEX = vec3(0.0);
	}
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.96;
}
