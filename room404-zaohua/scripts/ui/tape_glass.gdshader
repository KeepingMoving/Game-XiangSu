shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float splice;
uniform float amount = 1.0;
float grit(vec2 p) {
	vec3 q=fract(p.xyx*.11369);
	q+=dot(q,q.yzx+19.1);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec2 uv=UV;
	float w=length((uv-.5)*vec2(.96,1.2));
	float vignette=smoothstep(.38,.79,w);
	float track=1.-smoothstep(.0,.021,abs(uv.y-fract(seconds*.21)));
	float band=.024*step(.49,fract(FRAGCOORD.y/3.));
	float n=grit(floor(uv*vec2(400.,327.))+floor(seconds*8.));
	float dust=(n-.5)*.078;
	float head=smoothstep(.98,1.,uv.y)*(n*.39+.11);
	float pulse=track*.077+head+splice*(.089+.35*grit(vec2(floor(uv.y*127.),floor(seconds*12.))));
	COLOR=vec4(mix(vec3(.073,.06,.035),vec3(.97,.93,.77),step(.075,pulse)),amount*clamp(.54*vignette+band+dust+pulse,.0,.88));
}
