shader_type canvas_item;
uniform int channel=1;
uniform float seconds=0.;
uniform bool ads=false;
uniform bool busy=false;
uniform bool colour_bars=false;
uniform float intrusion:hint_range(0.,1.)=0.;
float grain(vec2 p){
	vec3 a=fract(floor(p).xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.zyx+19.19);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 q=UV-.5;
	vec2 uv=.5+q*(1.+.18*dot(q,q));
	float edge=max(abs(uv.x),abs(uv.y));
	float noise=grain(uv*vec2(378.,228.)+vec2(floor(seconds*23.)));
	vec3 c=mix(vec3(.034,.147,.233),vec3(.186,.424,.533),1.-uv.y);
	if(channel==1){
		if(ads){
			c=vec3(.59,.049,.027)+.088*step(.0,sin(24.*atan(q.y,q.x)));
		}else{
			float stripe=smoothstep(.41,.44,uv.y+.184*uv.x);
			c+=stripe*.074;
			float radius=length(vec2(.2,.25)-uv);
			c+=vec3(.001,.039,.05)*(1.-step(.24,radius));
			c+=.031*(step(.89,fract(radius*48.+seconds*.22))*(1.-step(.31,radius)));
		}
	}
	if(channel==2){
		c=mix(vec3(.173,.106,.202),vec3(.588,.297,.234),1.-uv.y);
		c+=vec3(.95,.69,.43)*(1.-smoothstep(.073,.079,length((uv-vec2(.68,.32))*vec2(1.6,1.))));
	}
	if(channel==4 && colour_bars){
		// Fourth channel's test transmission, before the snow starts.
		float band=floor(clamp(uv.x,0.,.999)*7.);
		c=.068+.71*vec3(1.-mod(floor(band*.5),2.),1.-step(4.,band),1.-mod(band,2.));
		if(uv.y>.74)c=vec3(.065+.098*band);
		c+=.056*noise;
	}else if(channel==4){
		c=vec3(.24+.603*noise);
		// The silhouette coheres only while the viewer keeps looking.
		float signal=smoothstep(.16,.92,intrusion);
		vec2 dotgrid=vec2(128.,96.);
		vec2 point=(floor(uv*dotgrid)/dotgrid-vec2(.506,.385))/(.68+.54*signal);
		point.x+=.044*point.y+(grain(vec2(floor(seconds*17.),floor(uv.y*41.)))-.5)*.028;
		point.x=abs(point.x);
		float hair=length(vec2(point.x*1.41,min(.0,point.y)))-(.124+point.y*.033);
		float shoulders=point.x-.064-.29*smoothstep(.11,.245,point.y);
		float shadow=1.-smoothstep(-.01,.02,min(hair,max(.128-point.y,shoulders)));
		float face=1.-smoothstep(.081,.096,length((point-vec2(0.,.033))*vec2(1.63,.89)));
		float eye=1.-smoothstep(.005,.011,length((point-vec2(.029,.024))*vec2(.9,1.4)));
		float wash=.08+.17*noise+.45*face-.53*eye;
		c=mix(c,vec3(wash*.94,wash*.97,wash),shadow*signal*.87);
		if(busy && fract(seconds*1.18)<.16){c*=.21+1.13*step(.78,fract(uv.y*12.));}
	}else{
		float far=grain(vec2(uv.x*29.,3.));
		float near=grain(vec2(uv.x*15.,8.));
		if(uv.y>.81-far*.316)c*=.58;
		if(uv.y>.92-near*.303)c*=.37;
		if(uv.y>.82-far*.307 && fract(uv.y*41.)>.43 && fract(uv.x*83.)>.36 && grain(floor(uv*vec2(83.,41.)))>.87)c+=vec3(.29,.23,.139);
		c+=noise*.041;
	}
	if(channel==3)c=vec3(.011,.045,.034)+.027*noise;
	if(channel==0)c=vec3(.065,.078,.076)+noise*.023;
	c*=.926+.074*sin(uv.y*671.);
	c+=vec3(.32,.39,.43)*(.59*(1.-smoothstep(.0,.08,abs(uv.y+uv.x*.63-.18))));
	c*=1.-.813*smoothstep(.032,.55,dot(q,q));
	c*=1.-smoothstep(.489,.508,max(abs(uv.x-.5),abs(uv.y-.5)));
	COLOR=vec4(c,1.);
}
