shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform vec3 horizon : source_color = vec3(1.,.72,.49);
uniform vec3 north : source_color = vec3(.17,.47,.60);
uniform vec2 sun = vec2(-.22,.16);
uniform float seconds = .0;
uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
varying vec3 ray;

void vertex() {
	ray = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 view = normalize(ray);
	vec2 plane = view.xy / max(.15, abs(view.z));
	float level = smoothstep(-.15,.64,plane.y);
	vec3 sky = mix(horizon,north,level);
	vec2 curl = plane*vec2(.53,2.82)+vec2(seconds*.003,.19);
	float mist = texture(wash_map,curl).b*.67+texture(wash_map,curl*.36).b*.33;
	float cloud = smoothstep(.46,.64,mist)*smoothstep(-.01,.23,plane.y);
	sky = mix(sky,horizon,cloud*.43);
	float d = length(plane-sun);
	sky += vec3(.59,.285,.099)*exp(-5.5*d);
	sky += vec3(.37,.33,.26)*exp(-23.*d);
	sky += vec3(.7,.8,.8)*(1.-smoothstep(.054,.056,d));
	ALBEDO = sky;
}
