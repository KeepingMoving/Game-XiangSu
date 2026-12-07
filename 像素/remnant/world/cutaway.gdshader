shader_type spatial;
render_mode cull_disabled;
uniform vec3 subject = vec3(0.0, 0.0, 35.0);
uniform float cut_radius = 4.2;
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 toward_camera = normalize(CAMERA_POSITION_WORLD - subject);
	vec3 relative = world_position - subject;
	float along_ray = dot(relative, toward_camera);
	float axis_distance = length(relative - toward_camera * along_ray);
	if (along_ray > 0.05 && axis_distance < cut_radius) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.86;
}
