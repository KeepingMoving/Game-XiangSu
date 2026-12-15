shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
uniform float seconds;
uniform float lightning;
varying vec3 ray;
void vertex(){
	ray = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz - CAMERA_POSITION_WORLD;
}
void fragment(){
	vec3 rd = normalize(ray);
	vec2 p = rd.xz / (.21+max(.0,rd.y));
	vec2 wind = vec2(seconds*.007,seconds*.002);
	float haze = texture(wash_map,p*.11+wind).b;
	haze += .48*texture(wash_map,p*.25+2.2*wind).a;
	haze += .18*texture(wash_map,p*.73+3.6*wind).r;
	float sky = clamp(1.5*rd.y+.12,.0,1.);
	vec3 color = mix(vec3(.25,.355,.39),vec3(.039,.088,.14),sky);
	float moon = length(rd - normalize(vec3(-.45,.60,-1.)));
	color += vec3(.64,.78,.75)*(.42*exp(-4.85*moon)+.66*(1.-smoothstep(.059,.064,moon)));
	color *= .32+.94*smoothstep(-.09,.97,haze);
	color += vec3(.46,.66,.84)*lightning*exp(-.87*length(rd-vec3(.16,.21,-.84)))*haze;
	ALBEDO = color;
}
