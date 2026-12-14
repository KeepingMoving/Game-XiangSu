shader_type canvas_item;
render_mode unshaded;
uniform int kind = 0;
uniform vec2 extent = vec2(900.,980.);
uniform float strength = 1.0;

float speck(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.zyx+19.19);
	return fract((a.x+a.y)*a.z);
}
float mass(vec2 p) {
	vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(speck(i),speck(i+vec2(1,0)),f.x),mix(speck(i+vec2(0,1)),speck(i+1.),f.x),f.y);
}
void fragment(){
	vec2 px=UV*extent;
	vec2 near_edge=min(px,extent-px);
	float d=min(near_edge.x,near_edge.y);
	float bits=speck(floor(px*.82))-.5;
	float mark=mass(px*.016);
	float fuzz=mass(px*.12);
	vec3 col=COLOR.rgb;
	if(kind==0 || kind==2){
		float worn=1.-smoothstep(1.,65.,d+21.*(mark-.5));
		float crease=(px.x-extent.x*.507)-1.3*mark;
		float ridge=sign(crease)*exp(-abs(crease)*.072)*.053;
		float other=px.y-extent.y*.355+1.2*fuzz;
		ridge+=sign(other)*exp(-abs(other)*.087)*.047;
		float aging=.15*smoothstep(.66,.74,mark-.035*fuzz+.21*worn)*worn;
		float fibre=mass(px*vec2(.031,.97));
		float l=.958+.075*bits+.042*fuzz+.043*mark+.04*(fibre-.5)+ridge;
		col*=l*(1.-vec3(.58,.82,1.02)*(.13*worn+aging));
		if(kind==2){
			COLOR.a*=.87+.18*bits+.11*fibre;
			col*=1.12+.15*(1.-step(2.,near_edge.y));
			if(near_edge.x<7.*speck(floor(vec2(0.,px.y*.34)))) COLOR.a=0.;
		}else if (d<1.5+4.*fuzz && mark>.72) COLOR.a=0.;
	}else if(kind==1){
		// Pressed steel door. The glass, scratches and speaker are separate layers.
		float damp=mass(px*vec2(.004,.017));
		float corrosion=smoothstep(.72,.91,mark*.46+fuzz*.26+damp*.28+bits*.23);
		float h=mass(px*vec2(.046,.003));
		col*=.87+.12*fuzz+.19*h+.075*bits-.28*damp;
		col=mix(col,vec3(.26,.13,.062),corrosion);
		float light=length((UV-vec2(.33,.22))*vec2(1.64,1.08));
		col*=1.6-1.24*smoothstep(.0,.98,light);
		col+=vec3(.069,.047,.019)*pow(1.-smoothstep(0.,.85,light),2.);
		col*=1.-.33*smoothstep(.35,.77,length(UV-.5));
	}else if(kind==3){
		float grain=mass(vec2(px.x*.091,px.y*.0035));
		col*=.7+.28*grain+.22*mark+.12*bits;
		col*=.74+.27*smoothstep(.0,5.,d);
	}else if(kind==4){
		// Vignette only, transparent over the 3D model.
		float t=length((UV-vec2(.5,.47))*vec2(.94,1.08));
		COLOR.a*=smoothstep(.31,.75,t);
		col*=.9+.12*fuzz;
	}else{
		float p=smoothstep(.68,.87,mark*.42+fuzz*.36+bits*.23+.16);
		col*=1.04+.089*bits-.25*p;
		if(d<3.+3.*mark || p>.67) COLOR.a*=.4+.55*fuzz;
	}
	COLOR.rgb=mix(COLOR.rgb,col,strength);
}
