shader_type canvas_item;
uniform float barrel_power = .36;
uniform float frost_amount = 0.;
uniform float openness = 1.;
uniform float rupture = 0.;
uniform bool taped = false;
float dust(vec2 p) {
	vec3 c=fract(floor(p).xyx*vec3(.1031,.103,.0973));
	c+=dot(c,c.yzx+33.33);
	return fract((c.x+c.y)*c.z);
}
float band(float r,float p,float w,float t){
	return 1.-smoothstep(w,w+t,abs(r-p));
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float grain=dust(UV*637.)-.5;
	vec2 uv=.5+.5*p*(1.+barrel_power*r*r)*.64;
	float surge=sin(rupture*3.14159265);
	uv.x+=surge*.046*(dust(vec2(floor(UV.y*37.),floor(rupture*16.)))-.5);
	vec3 scene=texture(TEXTURE,uv).rgb;
	float edge=smoothstep(.53,.89,r);
	vec2 shift=p*edge*.004+vec2(.013*surge,0.);
	scene.r=texture(TEXTURE,uv+shift).r;
	scene.b=texture(TEXTURE,uv-shift).b;
	vec3 brass=mix(vec3(.16,.081,.051),vec3(.72,.49,.23), .48+.35*cos(a*2.+2.05)+.12*grain+.15*sin(116.*r));
	brass*=.9-.57*band(r,.927,.012,.008)-.25*band(r,.971,.002,.003);
	brass+=vec3(.69,.53,.31)*(.91*band(r,.958,.002,.003)+.74*band(r,.981,.001,.003)+.53*band(r,.937,.001,.003));
	brass*=1.-.63*smoothstep(.964,.992,r);
	float brass_wear=dust(vec2(floor(r*410.),floor(a*181.)));
	brass=mix(brass,vec3(.1,.225,.16),smoothstep(.95,1.,brass_wear)*.55);
	brass*=smoothstep(.883,.911,r);
	vec3 lens=scene*(1.-.58*edge)+.018*grain;
	lens+=vec3(.125,.16,.18)*pow(max(0.,cos(a-3.67)),13.)*band(r,.792,.011,.113);
	lens+=vec3(.28,.30,.32)*pow(max(0.,cos(a-3.84)),53.)*band(r,.804,.015,.06);
	lens+=vec3(.53,.65,.71)*band(r,.883,.0006,.007)*(.15+.2*cos(a*4.));
	lens+=.14*edge*band(p.x+.356*p.y,-.761,.0008,.002);
	lens+=.17*edge*band(p.y+.194*p.x,-.491,.0008,.002);
	float ice=frost_amount*smoothstep(.93-frost_amount*.79,.93,r+grain*.056+.057*sin(17.*a)+.086*dust(UV*52.));
	lens=mix(lens,vec3(.72,.86,.92)+.08*grain,ice);
	if (taped){
		vec2 tape=vec2(.95*p.x+.35*p.y,-.35*p.x+.95*p.y);
		float seams=fract(tape.y*2.2+.01*grain);
		lens=vec3(.057,.055,.052)+grain*.017+.042*step(.94,seams)+.053*max(0.,sin(tape.x*11.+floor(tape.y*2.2)*3.))+.017*dust(vec2(5.,tape.y*120.));
	}
	lens=mix(lens,vec3(dot(lens,vec3(.29,.58,.13)))*vec3(1.5,.62,.55)+grain*.22,surge*.83);
	vec3 result=mix(lens,brass,smoothstep(.887,.895,r));
	COLOR=vec4(result*(.42+.58*openness),1.-smoothstep(.991,.994,r));
}
