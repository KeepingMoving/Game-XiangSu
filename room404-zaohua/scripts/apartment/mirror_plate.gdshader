shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D room_image : source_color, filter_linear, repeat_disable;
uniform sampler2D silver : filter_linear, repeat_enable;
uniform float glow = 1.0;
uniform float age = .33;
void fragment(){
	vec2 uv=UV;
	vec4 patina=texture(silver,uv*vec2(.76,1.137)+vec2(.19,.381));
	vec2 st=min(uv,1.-uv)*vec2(.896,1.334);
	float border=min(st.x,st.y);
	float peel=1.-smoothstep(.001,.047,border);
	float stain=smoothstep(.796,.86,patina.a+peel*.23);
	vec2 sample_at=vec2(1.-uv.x,uv.y)+(patina.rg-.5)*.002;
	vec3 image=texture(room_image,sample_at).rgb;
	float fade=.78+.16*smoothstep(0.,.146,border);
	float glare=1.-smoothstep(.018,.156,abs(.77-uv.x-.91*uv.y));
	vec3 fog=vec3(.315,.398,.407)*(.17+.83*glow);
	image*=vec3(.81,.907,.92)*fade;
	image=mix(image,fog,.134+.20*patina.b);
	image+=vec3(.055,.073,.074)*(.22+glare)*glow;
	ALBEDO=mix(image,vec3(.239,.178,.109)*(.24+.61*glow),clamp(age*stain+peel*.18,0.,.89));
}
