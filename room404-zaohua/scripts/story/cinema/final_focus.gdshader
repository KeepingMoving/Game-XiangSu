shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// Compatibility uses OpenGL NDC, so the inverse projection coefficient for
// raw depth includes the 2z-1 conversion. Work in dioptres to avoid dividing
// by zero beyond the far layer. Near and far bokeh have the same angular size.
uniform sampler2D picture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_image : hint_depth_texture, filter_nearest, repeat_disable;
uniform float mark = 1.;
uniform float aperture = 1.;

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 middle = texture(picture,uv).rgb;
	float z = texture(depth_image,uv).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z = z*2. - 1.;
	#endif
	float dioptre = z*INV_PROJECTION_MATRIX[2].w + INV_PROJECTION_MATRIX[3].w;
	float blur = smoothstep(.065,.69,abs(1. - mark*dioptre)) * aperture;
	vec3 result = middle;
	if (blur > .013) {
		vec2 size = vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.04)*.0074*blur;
		// A five-blade iris sampled in concentric rings. Brighter points
		// carry a little more energy than the surrounding dark timber.
		vec3 total = middle*.45;
		float mass = .45;
		vec2 blade = vec2(.254,.046);
		for (int i = 0; i < 15; i++) {
			vec3 sample_color = texture(picture,uv+size*blade).rgb;
			float weight = .52+dot(sample_color,sample_color);
			total += sample_color*weight;
			mass += weight;
			blade = mat2(vec2(-.7374,.6755),vec2(-.6755,-.7374))*blade;
			blade *= 1.+.5/float(i+1);
		}
		result = total/mass;
	}
	ALBEDO = result;
	ALPHA = 1.;
}
