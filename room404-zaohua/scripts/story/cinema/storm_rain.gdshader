shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
// MultiMesh. Each seed keeps its trajectory in metres, including at a seek
// or pause. Light catches the droplets as they travel past individual lamps.
uniform float seconds;
uniform float lightning;
varying float shine;
varying vec3 pos;
void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float phase = mod(seed.b * 27. + seconds * (8.8+3.9*seed.r),27.);
	vec3 c = vec3(seed.x*32.-16.,26.65-phase,seed.y*19.-2.);
	c.x+=.128*phase+.16*sin(seed.x*44.+seconds*2.);
	c.z+=.025*phase;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 stretch=vec3(-.145,1.,-.025);
	VERTEX=c+VERTEX.x*right*mix(.006,.013,seed.a)+VERTEX.y*stretch*mix(.064,.31,seed.a);
	pos=c;
	vec3 eye = (MODEL_MATRIX*vec4(c,1.)).xyz - CAMERA_POSITION_WORLD;
	shine=(.14+.188*seed.r)*smoothstep(.18,2.,length(eye))*(1.-smoothstep(14.,29.,length(eye)));
}
void fragment(){
	float s=1.-abs(UV.y*2.-1.);
	float lamp = 1.-smoothstep(.0,3.8,distance(pos,vec3(-3.25,3.1,4.26)));
	ALBEDO=mix(vec3(.54,.78,.9),vec3(1.,.76,.36),lamp);
	ALPHA=s*shine*(.67+.94*lightning+1.18*lamp);
}
