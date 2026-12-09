shader_type spatial;
render_mode cull_disabled;

uniform vec4 shoal : source_color = vec4(0.44, 0.58, 0.49, 1.0);
uniform vec4 channel : source_color = vec4(0.26, 0.47, 0.50, 1.0);
uniform vec4 sky_reflection : source_color = vec4(0.57, 0.72, 0.72, 1.0);
uniform vec4 glint : source_color = vec4(0.78, 0.82, 0.72, 1.0);
uniform sampler2D bank_profile : source_color, filter_linear, repeat_disable;

varying vec2 river_xz;
varying vec3 eye_local;

void vertex() {
	river_xz = VERTEX.xz;
	eye_local = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float opposite_bank(float x) {
	float bend = smoothstep(15.0, 83.0, abs(x));
	return -43.56 + bend * (8.7*sin(x*0.055)-5.0) - 6.6*sin(x*0.073+0.22) - 3.3*sin(x*0.162);
}

void fragment() {
	// Long ripples travel downstream. Smooth distant detail before it falls below a pixel.
	vec2 p = river_xz;
	float clock = TIME * 0.50;
	float ripple = sin(p.y * 9.0 + sin(p.x * 0.92 - clock) * 2.4 - clock);
	float secondary = sin(p.y * 5.1 + p.x * 0.51 - clock * 0.63);
	float mask = sin(p.x * 1.3 - clock + sin(p.y * 0.69)) * 0.5 + 0.5;
	float detail = 1.0 - smoothstep(0.30, 1.4, fwidth(p.y) * 6.0);
	float light_streak = smoothstep(0.77, 0.94, ripple * 0.68 + secondary * 0.32)
		* smoothstep(0.40, 0.74, mask) * detail;
	float near_depth = smoothstep(0.0, 0.16, UV.y);
	float distance_tint = smoothstep(0.08, 0.92, UV.y);
	vec3 base = mix(shoal.rgb, channel.rgb, near_depth);
	base = mix(base, sky_reflection.rgb, distance_tint * 0.62);
	float reflected_bank = smoothstep(0.83, 0.99, UV.y + 0.012 * secondary);
	base *= 1.0 - reflected_bank * (0.13 + 0.14 * sin(p.x * 0.57 + ripple * 0.28));
	vec3 reflected = reflect(normalize(vec3(p.x, 0.105, p.y) - eye_local), vec3(0.0, 1.0, 0.0));
	if (reflected.z < -0.05) {
		// Sample the silhouette at the height and distance where the reflected ray
		// reaches the opposite shore. Ripples shear each reflection horizontally.
		float distance_to_bank = (opposite_bank(p.x) - p.y - 4.0) / reflected.z;
		float bank_x = p.x + reflected.x * distance_to_bank;
		distance_to_bank = (opposite_bank(bank_x) - p.y - 4.0) / reflected.z;
		bank_x = p.x + reflected.x * distance_to_bank;
		float shift = (ripple * 0.85 + secondary * 0.42) * max(0.16, 1.0 - UV.y);
		vec2 sample_at = vec2((bank_x + shift + 112.0) / 224.0,
			(0.105 + reflected.y * distance_to_bank + shift * 0.47) / 16.0);
		vec4 bank_color = texture(bank_profile, sample_at);
		base = mix(base, bank_color.rgb, 0.40 * bank_color.a * (0.70 + 0.30 * UV.y));
	}
	base *= 0.98 + 0.04 * sin(p.y * 0.84 + sin(p.x * 0.26 - clock * 0.33));
	ALBEDO = mix(base, glint.rgb, light_streak * 0.46);
	ROUGHNESS = 0.53;
	SPECULAR = 0.20;
}
