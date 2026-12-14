shader_type canvas_item;
render_mode unshaded;

uniform bool desktop = false;
uniform bool folded = false;
uniform vec2 extent = vec2(700.,900.);

float r(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(.1031,.103,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float grain(vec2 p) {
	vec2 q = floor(p);
	vec2 t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(r(q),r(q+vec2(1.,0.)),t.x),mix(r(q+vec2(0.,1.)),r(q+1.),t.x),t.y);
}

void fragment() {
	vec2 p = floor(UV*extent);
	vec2 xy = min(UV,1.-UV)*extent;
	float a = r(p)-.5;
	float spots = grain(p*.016);
	if (desktop) {
		float plank = floor(p.y/200.);
		float j = mod(p.y,200.);
		float tone = r(vec2(8.,plank));
		float wave = 20.*grain(vec2(p.x*.0018,p.y*.003)) + 2.*grain(p*.01);
		vec2 g = vec2(p.x*.005,(p.y+wave)*.23);
		float wood = .16*grain(g)+.10*grain(g*.27)+.11*grain(g*.087);
		float light = clamp(1.33-length((UV-vec2(.17,.24))*vec2(.95,.91)),.30,1.);
		float seams = (j<4.) ? .30 : ((j < 7.) ? 1.27 : 1.);
		COLOR.rgb = vec3(.78,.49,.32)*(wood+.30+.13*tone+.066*a)*seams*light;
		COLOR.rgb += .29*vec3(1.,.62,.21)*pow(max(0.,1.-distance(UV,vec2(.14,.23))/.36),2.);
	} else {
		float d = min(xy.x,xy.y);
		float edge = 1.-smoothstep(1.,70.,d+29.*(spots-.5));
		float folds = 0.;
		if (folded) {
			float crease = (UV.x-.515)*extent.x+.8*spots;
			float cross_fold = (UV.y-.455)*extent.y+1.9*spots;
			folds = .075*sign(crease)*exp(-abs(crease)*.063) + .045*sign(cross_fold)*exp(-abs(cross_fold)*.058);
		}
		float stains = .17*step(.78,grain(p*.012)+.26*edge)*edge;
		float n = .062*a + .057*(grain(p*.15)-.5) + .056*(spots-.5);
		COLOR.rgb *= vec3(1.+n+folds)-vec3(.58,.93,1.18)*(.12*edge+stains);
		if (d < 2. + 3.*r(floor(p/13.)) && r(floor(p/19.))>.90) {
			COLOR.a = 0.;
		}
	}
}
