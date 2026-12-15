shader_type canvas_item;
render_mode unshaded;
// Fine moving grain and halation belong to the picture, never to the type.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float seconds;
uniform float vintage;
uniform float dusk;
uniform float watcher;
uniform bool reduced;
float grain(vec2 p) {
	return fract(52.982*(fract(dot(p,vec2(.06711056,.00583715)))+mod(floor(seconds*23.976)*.17132,1.)))-.5;
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=(uv-.5)*2.;
	float radius=dot(p*vec2(.777,.91),p*vec2(.777,.91));
	float n=grain(floor(FRAGCOORD.xy));
	vec3 rgb=texture(frame,uv).rgb;
	vec3 spill=vec3(0.);
	if(!reduced){
		vec2 d=vec2(SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y,1.)*.00336;
		vec3 blur=texture(frame,uv+vec2(d.x,.0)).rgb+texture(frame,uv-vec2(d.x,.0)).rgb+
			texture(frame,uv+vec2(.0,d.y)).rgb+texture(frame,uv-vec2(.0,d.y)).rgb;
		spill=max(blur*.25-.53,vec3(.0))*.22;
	}
	float y=dot(rgb,vec3(.23,.68,.09));
	vec3 tint=mix(vec3(.007,.016,.018),vec3(.003,.014,.024),dusk);
	rgb=mix(vec3(y),rgb,1.055-vintage*.58)+tint*pow(1.-y,2.);
	rgb+=spill*vec3(1.,.714,.57);
	rgb+=smoothstep(.43,.96,y)*vec3(.037,.008,-.026);
	rgb*=1.-smoothstep(.38,1.54,radius)*(.36+vintage*.22);
	rgb=mix(rgb,rgb*vec3(.66,.76,.89)*(1.-smoothstep(.13,1.11,radius)*.65),watcher);
	rgb+=n*(.018+vintage*.042)*(.56+.6*y);
	if(vintage>.0){
		rgb+=vintage*(.013*step(.972,grain(vec2(floor(FRAGCOORD.y),0.))+.5)+.012*sin(FRAGCOORD.y*1.83));
	}
	COLOR=vec4(clamp(rgb,.0,1.),1.);
}
