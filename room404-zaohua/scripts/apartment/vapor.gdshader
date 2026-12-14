shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float elapsed=0.;
uniform float mist=.0;
uniform int condition=0;
uniform bool pane=false;
float hash(vec2 p) {
	vec3 c=fract(floor(p).xyx*vec3(.1031,.103,.0973));
	c+=dot(c,c.yzx+33.33);
	return fract((c.x+c.y)*c.z);
}
float field(vec2 p){
	vec2 b=floor(p);vec2 f=smoothstep(vec2(.0),vec2(1.),fract(p));
	return mix(mix(hash(b),hash(b+vec2(1,0)),f.x),mix(hash(b+vec2(0,1)),hash(b+vec2(1,1)),f.x),f.y);
}
float spray(vec2 p,float t){
	p=vec2(p.x+p.y*.105,p.y);
	float a=hash(vec2(p.x,0.));
	p.y-=t*(2.8+a*2.1);
	vec2 xy=fract(p);
	float depth=hash(floor(p));
	float top=1.-smoothstep(.03,.17,abs(xy.x-(.22+.55*depth)));
	return top*(1.-smoothstep(0.,.85,abs(xy.y-.76)*1.35))*step(.48,depth);
}
void fragment(){
	vec2 p=UV-.5;
	float alpha=0.;
	vec3 c=vec3(.748,.836,.841);
	if(pane){
		float streak=abs(p.y+.78*p.x+.07);
		float haze=.12*(1.-smoothstep(.016,.21,streak));
		alpha=.023+haze+.018*field(UV*11.);
		if(condition==1){
			alpha+=.51*spray(UV*vec2(44.,11.),elapsed)+.25*spray(UV*vec2(69.,18.),elapsed*.74+.723);
			alpha+=smoothstep(.75,.97,field(UV*vec2(71.,7.)-vec2(0.,elapsed*.35)))*.36;
		}
		if(condition==2){
			float gust=.007+sin(elapsed*3.6+sin(elapsed*1.71)*1.54)*.09;
			vec2 q=vec2(p.x+gust*(.52-p.y),p.y);
			float stem=1.-smoothstep(.013,.025,abs(q.x+.214+q.y*.26));
			float leaves=smoothstep(.34,.68,field(q*32.)+field(q*9.)*.86-length((q+vec2(.27,.11))*vec2(1.73,1.24)));
			float shadow=max(stem,leaves);
			c=mix(c,vec3(.02,.045,.058),shadow);
			alpha+=.76*shadow;
		}
	}else{
		vec2 q=vec2(p.x*3.8,p.y*3.8+elapsed*.57);
		float err=.64*field(q)+.26*field(q*2.43)+.1*field(q*9.);
		float plume=1.-smoothstep(.05,.43,length(p*vec2(.71,1.33))+.122*err);
		alpha=mist*(.4+.48*err)*plume;
	}
	ALBEDO=c;
	ALPHA=min(.89,alpha);
}
